import 'dart:async';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/api_client.dart';
import '../services/realtime_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_shell.dart';

class DocumentsScreen extends StatefulWidget {
  DocumentsScreen({
    super.key,
    ApiClient? apiClient,
    RealtimeService? realtimeService,
    this.pickImage,
  })  : apiClient = apiClient ?? ApiClient.instance,
        realtimeService = realtimeService ?? RealtimeService.instance;

  final ApiClient apiClient;
  final RealtimeService realtimeService;
  final Future<XFile?> Function(ImageSource source)? pickImage;

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  static const _documentTypes = <(String code, String label)>[
    ('ID_CARD', 'Pièce d’identité'),
    ('DRIVER_LICENSE', 'Permis de conduire'),
    ('INSURANCE', 'Assurance'),
    ('BACKGROUND_CHECK', 'Vérification d’antécédents'),
    ('CONTRACT', 'Contrat'),
    ('PROFILE_PHOTO', 'Photo de profil'),
    ('CV', 'Curriculum vitae (CV)'),
    ('OTHER', 'Autre document'),
  ];

  final _picker = ImagePicker();
  List<Map<String, dynamic>> _documents = const [];
  bool _loading = true;
  bool _uploading = false;
  String? _errorMessage;
  StreamSubscription<Map<String, dynamic>>? _realtimeSubscription;

  @override
  void initState() {
    super.initState();
    _loadDocuments();
    _realtimeSubscription = widget.realtimeService.events.listen((event) {
      if (event['type'] == 'notification' && mounted) {
        _loadDocuments(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _realtimeSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadDocuments({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _errorMessage = null;
      });
    }
    try {
      final response =
          await widget.apiClient.getJson('/api/v1/technician/documents/');
      final rawList = response is List
          ? response
          : (response is Map<String, dynamic> && response['results'] is List)
              ? response['results'] as List
              : const <Object?>[];
      final parsed = rawList
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      if (!mounted) return;
      setState(() {
        _documents = parsed;
        _errorMessage = null;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } finally {
      if (mounted && !silent) setState(() => _loading = false);
    }
  }

  Future<void> _openAddDocumentSheet() async {
    String selectedType = 'DRIVER_LICENSE';
    DateTime? selectedExpiry;
    final linkController = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final bottomInset = MediaQuery.of(context).viewInsets.bottom;
            final expiryLabel = selectedExpiry == null
                ? 'Aucune date d’expiration (optionnel)'
                : 'Expire le ${_formatIsoDate(selectedExpiry!)}';

            return Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Ajouter un document',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(sheetContext),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedType,
                      decoration: const InputDecoration(
                        labelText: 'Type de document',
                      ),
                      items: [
                        for (final entry in _documentTypes)
                          DropdownMenuItem(
                            value: entry.$1,
                            child: Text(entry.$2),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setModalState(() => selectedType = value);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final now = DateTime.now();
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: selectedExpiry ??
                              now.add(const Duration(days: 365)),
                          firstDate: now,
                          lastDate: DateTime(now.year + 15),
                        );
                        if (picked != null) {
                          setModalState(() => selectedExpiry = picked);
                        }
                      },
                      icon: const Icon(Icons.calendar_today_outlined, size: 18),
                      label: Text(expiryLabel),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Téléverser un fichier',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.pop(sheetContext);
                              _uploadImageDocument(
                                documentType: selectedType,
                                expiresAt: selectedExpiry,
                                source: ImageSource.camera,
                              );
                            },
                            icon: const Icon(
                              Icons.photo_camera_outlined,
                              size: 18,
                              color: AppColors.aquaAccent,
                            ),
                            label: const Text('Caméra'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.pop(sheetContext);
                              _uploadImageDocument(
                                documentType: selectedType,
                                expiresAt: selectedExpiry,
                                source: ImageSource.gallery,
                              );
                            },
                            icon: const Icon(Icons.photo_library_outlined,
                                size: 18),
                            label: const Text('Galerie'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Divider(height: 1),
                    const SizedBox(height: 14),
                    Text(
                      'Ou renseigner un lien Google Drive (PDF, document)',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: linkController,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                        hintText: 'https://drive.google.com/file/d/...',
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () {
                        final url = linkController.text.trim();
                        if (url.isEmpty) {
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            const SnackBar(
                              content:
                                  Text('Veuillez coller un lien Google Drive.'),
                            ),
                          );
                          return;
                        }
                        Navigator.pop(sheetContext);
                        _uploadLinkDocument(
                          documentType: selectedType,
                          expiresAt: selectedExpiry,
                          filePath: url,
                        );
                      },
                      icon: const Icon(Icons.link_rounded, size: 18),
                      label: const Text('Enregistrer le lien'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    linkController.dispose();
  }

  Future<void> _uploadImageDocument({
    required String documentType,
    required DateTime? expiresAt,
    required ImageSource source,
  }) async {
    try {
      final picked = await (widget.pickImage?.call(source) ??
          _picker.pickImage(source: source, imageQuality: 85));
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      if (!mounted) return;

      setState(() => _uploading = true);
      final filename = picked.name.isNotEmpty
          ? picked.name
          : '${documentType.toLowerCase()}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final fields = <String, String>{
        'documentType': documentType,
        if (expiresAt != null) 'expiresAt': _formatIsoDate(expiresAt),
      };

      await widget.apiClient.postMultipart(
        '/api/v1/technician/documents/',
        fields: fields,
        files: [
          http.MultipartFile.fromBytes('file', bytes, filename: filename),
        ],
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Document envoyé. Il est en attente de validation.'),
        ),
      );
      await _loadDocuments();
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Échec de l’envoi : ${error.message}')),
      );
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Impossible de sélectionner le fichier : $error')),
      );
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _uploadLinkDocument({
    required String documentType,
    required DateTime? expiresAt,
    required String filePath,
  }) async {
    setState(() => _uploading = true);
    try {
      await widget.apiClient.postJson(
        '/api/v1/technician/documents/',
        body: {
          'documentType': documentType,
          'filePath': filePath,
          if (expiresAt != null) 'expiresAt': _formatIsoDate(expiresAt),
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Lien document enregistré et en attente de validation.'),
        ),
      );
      await _loadDocuments();
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Échec de l’enregistrement : ${error.message}')),
      );
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _deleteDocument(String docId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer ce document ?'),
        content: const Text(
          'Le document sera supprimé de votre dossier et du stockage serveur.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await widget.apiClient.deleteJson(
        '/api/v1/technician/documents/${Uri.encodeComponent(docId)}/',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Document supprimé.')),
      );
      await _loadDocuments();
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Suppression impossible : ${error.message}')),
      );
    }
  }

  Future<void> _openDocumentUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Impossible d’ouvrir le lien du document.')),
      );
    }
  }

  String _formatIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _formatShortDate(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw;
    final d = parsed.day.toString().padLeft(2, '0');
    final m = parsed.month.toString().padLeft(2, '0');
    return '$d/$m/${parsed.year}';
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return AppShell(
      activeSection: NavSection.profile,
      showBottomNav: false,
      child: RefreshIndicator(
        onRefresh: _loadDocuments,
        child: ListView(
          padding: EdgeInsets.symmetric(
            horizontal: width >= 960 ? 32 : AppSpacing.pageMargin,
            vertical: 24,
          ),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.maybePop(context),
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.surfaceCard,
                            side: const BorderSide(
                              color: AppColors.outlineSubtle,
                            ),
                          ),
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: AppColors.primaryNavy,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Mes documents',
                                style:
                                    Theme.of(context).textTheme.headlineMedium,
                              ),
                              Text(
                                'Permis, assurances et pièces justificatives',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 44),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                          ),
                          onPressed: _uploading ? null : _openAddDocumentSheet,
                          icon: const Icon(
                            Icons.upload_file_rounded,
                            size: 18,
                            color: AppColors.aquaAccent,
                          ),
                          label: const Text('Ajouter'),
                        ),
                      ],
                    ),
                    if (_uploading) ...[
                      const SizedBox(height: 12),
                      const LinearProgressIndicator(
                        color: AppColors.aquaAccent,
                      ),
                    ],
                    const SizedBox(height: 20),
                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_errorMessage != null)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                color: AppColors.error,
                                size: 32,
                              ),
                              const SizedBox(height: 12),
                              Text(_errorMessage!, textAlign: TextAlign.center),
                              const SizedBox(height: 16),
                              OutlinedButton.icon(
                                onPressed: _loadDocuments,
                                icon: const Icon(Icons.refresh_rounded),
                                label: const Text('Réessayer'),
                              ),
                            ],
                          ),
                        ),
                      )
                    else if (_documents.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.folder_open_rounded,
                                size: 42,
                                color: AppColors.aquaInk,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Aucun document déposé',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Ajoutez votre permis de conduire, votre assurance ou votre pièce d’identité pour validation par l’équipe RL Auto.',
                                style: Theme.of(context).textTheme.bodySmall,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                onPressed: _openAddDocumentSheet,
                                icon: const Icon(
                                  Icons.add_rounded,
                                  color: AppColors.aquaAccent,
                                ),
                                label:
                                    const Text('Déposer mon premier document'),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      for (final doc in _documents) ...[
                        _buildDocumentCard(context, doc),
                        const SizedBox(height: 12),
                      ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDocumentCard(BuildContext context, Map<String, dynamic> doc) {
    final id = doc['id']?.toString() ?? '';
    final typeLabel = doc['documentTypeLabel']?.toString() ??
        doc['documentType']?.toString() ??
        'Document';
    final status = (doc['status']?.toString() ?? 'PENDING').toUpperCase();
    final statusLabel =
        doc['statusLabel']?.toString() ?? _fallbackStatus(status);
    final filename = doc['originalFilename']?.toString() ?? '';
    final filePath = doc['filePath']?.toString() ?? '';
    final uploadedAt = _formatShortDate(doc['uploadedAt']?.toString());
    final expiresAt = _formatShortDate(doc['expiresAt']?.toString());
    final rejectionReason = doc['rejectionReason']?.toString() ?? '';

    final (Color bg, Color fg) = switch (status) {
      'APPROVED' => (AppColors.successLight, AppColors.onSuccess),
      'REJECTED' || 'EXPIRED' => (AppColors.errorLight, AppColors.error),
      _ => (AppColors.warningLight, AppColors.warning),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.aquaLight,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: const Icon(
                    Icons.description_outlined,
                    color: AppColors.aquaInk,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        typeLabel,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (filename.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          filename,
                          style: Theme.of(context).textTheme.bodySmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Text(
                    statusLabel,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: fg,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                if (uploadedAt.isNotEmpty)
                  Text(
                    'Déposé le $uploadedAt',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                if (expiresAt.isNotEmpty)
                  Text(
                    'Expire le $expiresAt',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
            if (status == 'REJECTED' && rejectionReason.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.errorLight,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Text(
                  'Motif du refus : $rejectionReason',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: AppColors.error),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              runSpacing: 4,
              children: [
                if (filePath.isNotEmpty)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    onPressed: () => _openDocumentUrl(filePath),
                    icon: const Icon(Icons.open_in_new_rounded, size: 16),
                    label: const Text('Ouvrir'),
                  ),
                if (status != 'APPROVED' && id.isNotEmpty)
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: () => _deleteDocument(id),
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: AppColors.error,
                    ),
                    label: const Text(
                      'Supprimer',
                      style: TextStyle(color: AppColors.error),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _fallbackStatus(String status) {
    return switch (status) {
      'APPROVED' => 'Validé',
      'REJECTED' => 'Refusé',
      'EXPIRED' => 'Expiré',
      _ => 'En attente',
    };
  }
}
