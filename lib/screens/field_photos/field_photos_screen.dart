import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../../routes.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/common/mission_widgets.dart';

part 'models/field_photo.dart';
part 'widgets/photo_category.dart';

class FieldPhotosScreen extends StatefulWidget {
  const FieldPhotosScreen({
    super.key,
    this.pickImage,
    this.missionId,
    this.apiClient,
  });

  final Future<XFile?> Function(ImageSource source)? pickImage;
  final String? missionId;
  final ApiClient? apiClient;

  @override
  State<FieldPhotosScreen> createState() => _FieldPhotosScreenState();
}

class _FieldPhotosScreenState extends State<FieldPhotosScreen> {
  static const _categories = [
    (
      id: 'before',
      title: 'AVANT INTERVENTION',
      description: 'Photographiez le véhicule avant le nettoyage.',
      icon: Icons.directions_car_outlined,
    ),
    (
      id: 'inspection',
      title: 'INSPECTION',
      description: 'Documentez les dommages ou anomalies constatés.',
      icon: Icons.search,
    ),
    (
      id: 'after',
      title: 'APRÈS INTERVENTION',
      description: 'Photographiez le résultat final.',
      icon: Icons.cleaning_services_outlined,
    ),
  ];

  final _picker = ImagePicker();
  final _photos = <_FieldPhoto>[];
  final _notesController = TextEditingController();
  bool _loadingRemote = false;
  int _uploadingCount = 0;

  ApiClient get _api => widget.apiClient ?? ApiClient.instance;
  bool get _isRemote =>
      widget.missionId != null && widget.missionId!.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (_isRemote) {
      _loadRemotePhotos();
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadRemotePhotos() async {
    setState(() => _loadingRemote = true);
    try {
      final response = await _api.getJson(
        '/api/v1/technician/missions/${Uri.encodeComponent(widget.missionId!)}/photos/',
      );
      if (!mounted) return;
      final list = response is List ? response : const <Object?>[];
      final loaded = <_FieldPhoto>[];
      for (final item in list) {
        if (item is Map<String, dynamic>) {
          final rawType =
              (item['photoType'] ?? item['photo_type'] ?? 'BEFORE')
                  .toString()
                  .toLowerCase();
          final category = (rawType == 'inspection' || rawType == 'after')
              ? rawType
              : 'before';
          loaded.add(
            _FieldPhoto(
              category: category,
              id: item['id']?.toString(),
              imageUrl: (item['imagePath'] ?? item['image_path'])?.toString(),
              label: item['label']?.toString(),
            ),
          );
        }
      }
      setState(() {
        _photos
          ..clear()
          ..addAll(loaded);
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text('Impossible de charger les photos : ${error.message}'),
        ),
      );
    } finally {
      if (mounted) setState(() => _loadingRemote = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final categoryCards = <Widget>[
      for (final category in _categories)
        _PhotoCategory(
          title: category.title,
          description: category.description,
          icon: category.icon,
          photos: _photos
              .asMap()
              .entries
              .where((entry) => entry.value.category == category.id)
              .toList(),
          onTakeCamera: () => _addPhoto(category.id, ImageSource.camera),
          onPickGallery: () => _addPhoto(category.id, ImageSource.gallery),
          onRemovePhoto: _removePhoto,
          onPreviewPhoto: (photo) => _showPhotoPreview(context, photo),
        ),
      Card(
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Observations (optionnel)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _notesController,
                minLines: 3,
                maxLines: 5,
                decoration: const InputDecoration(
                  hintText:
                      'Ex. : légère éraflure sur le pare-chocs arrière droit.',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Photos ajoutées : ${_photos.length}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    ];

    final canContinue = _photos.isNotEmpty && _uploadingCount == 0;

    return AppShell(
      activeSection: NavSection.missions,
      showBottomNav: false,
      bottomFooter: MissionActionFooter(
        label: _uploadingCount > 0
            ? 'Téléversement en cours ($_uploadingCount)...'
            : 'Continuer vers le contrôle qualité',
        helperText: _photos.isEmpty
            ? 'Ajoutez au moins une photo avant de continuer'
            : null,
        onPressed: canContinue
            ? () => Navigator.pushNamed(
                  context,
                  AppRoutes.qualityControl,
                  arguments: widget.missionId,
                )
            : null,
      ),
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.all(wide ? 32 : 20),
        children: [
          MissionScreenHeading(
            title: 'Photos terrain',
            subtitle:
                '${widget.missionId ?? 'Aperçu local'} · ${_photos.length} photo(s)',
          ),
          const SizedBox(height: 14),
          // Bannière d'état de synchronisation placée en haut pour une visibilité immédiate
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  leading: Icon(
                    _isRemote
                        ? Icons.cloud_done_outlined
                        : Icons.cloud_upload_outlined,
                    color: _isRemote ? AppColors.success : AppColors.aquaInk,
                  ),
                  title: Text(
                    _uploadingCount > 0
                        ? 'Envoi de $_uploadingCount photo(s)...'
                        : (_isRemote
                            ? 'Synchronisation serveur active'
                            : 'Aperçu local des photos'),
                  ),
                  subtitle: Text(
                    _isRemote
                        ? 'Chaque photo est enregistrée automatiquement sur le stockage ELT Lave-Auto.'
                        : 'Ouvrez cette page depuis une mission assignée pour synchroniser vos photos.',
                  ),
                ),
              ),
            ),
          ),
          if (_loadingRemote || _uploadingCount > 0) ...[
            const SizedBox(height: 10),
            const LinearProgressIndicator(color: AppColors.aquaAccent),
          ],
          const SizedBox(height: 16),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              categoryCards[0],
                              const SizedBox(height: 16),
                              categoryCards[2],
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            children: [
                              categoryCards[1],
                              const SizedBox(height: 16),
                              categoryCards[3],
                            ],
                          ),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        for (var i = 0; i < categoryCards.length; i++) ...[
                          categoryCards[i],
                          if (i < categoryCards.length - 1)
                            const SizedBox(height: 16),
                        ],
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addPhoto(String category, ImageSource source) async {
    var incremented = false;
    try {
      final photo = await (widget.pickImage?.call(source) ??
          _picker.pickImage(source: source, imageQuality: 85));
      if (photo == null) return;

      final bytes = await photo.readAsBytes();
      if (!mounted) return;

      if (!_isRemote) {
        setState(
          () => _photos.add(_FieldPhoto(category: category, bytes: bytes)),
        );
        return;
      }

      setState(() {
        _uploadingCount++;
        incremented = true;
      });

      final apiType = category.toUpperCase();
      final filename = photo.name.isNotEmpty
          ? photo.name
          : '${category}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final response = await _api.postMultipart(
        '/api/v1/technician/missions/${Uri.encodeComponent(widget.missionId!)}/photos/',
        fields: {
          'photoType': apiType,
          'label': _notesController.text.trim().isNotEmpty
              ? _notesController.text.trim()
              : filename,
        },
        files: [
          http.MultipartFile.fromBytes('file', bytes, filename: filename),
        ],
      );
      if (!mounted) return;

      Map<String, dynamic>? created;
      if (response is List &&
          response.isNotEmpty &&
          response.first is Map<String, dynamic>) {
        created = response.first as Map<String, dynamic>;
      } else if (response is Map<String, dynamic>) {
        created = response;
      }

      setState(() {
        _photos.add(
          _FieldPhoto(
            category: category,
            bytes: bytes,
            id: created?['id']?.toString(),
            imageUrl:
                (created?['imagePath'] ?? created?['image_path'])?.toString(),
            label: created?['label']?.toString() ?? filename,
          ),
        );
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Photo téléversée avec succès.')),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Échec du téléversement : ${error.message}')),
      );
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible d’ajouter la photo : $error')),
      );
    } finally {
      if (incremented && mounted) {
        setState(() => _uploadingCount = (_uploadingCount - 1).clamp(0, 99));
      }
    }
  }

  Future<void> _removePhoto(int index) async {
    if (index < 0 || index >= _photos.length) return;
    final photo = _photos[index];
    if (_isRemote && photo.id != null && photo.id!.isNotEmpty) {
      try {
        await _api.deleteJson(
          '/api/v1/technician/missions/${Uri.encodeComponent(widget.missionId!)}/photos/${Uri.encodeComponent(photo.id!)}/',
        );
      } on ApiException catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Suppression impossible : ${error.message}'),
          ),
        );
        return;
      }
    }
    if (!mounted) return;
    setState(() => _photos.removeAt(index));
  }

  void _showPhotoPreview(BuildContext context, _FieldPhoto photo) {
    Widget fallbackPlaceholder(String label) => Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.broken_image_outlined,
                size: 48,
                color: AppColors.aquaAccent,
              ),
              const SizedBox(height: 12),
              Text(
                label,
                style: const TextStyle(color: AppColors.onPrimaryNavy),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        );

    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: AppColors.primaryNavy,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            InteractiveViewer(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                child: photo.bytes != null
                    ? Image.memory(
                        photo.bytes!,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => fallbackPlaceholder(
                          'Aperçu de la photo indisponible',
                        ),
                      )
                    : (photo.imageUrl != null && photo.imageUrl!.isNotEmpty)
                        ? Image.network(
                            photo.imageUrl!,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => fallbackPlaceholder(
                              photo.label ?? 'Photo enregistrée sur le serveur',
                            ),
                          )
                        : const SizedBox(height: 200, width: 200),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                tooltip: 'Fermer',
                style: IconButton.styleFrom(
                  backgroundColor:
                      AppColors.primaryNavy.withValues(alpha: 0.72),
                  foregroundColor: AppColors.onPrimaryNavy,
                ),
                onPressed: () => Navigator.pop(dialogContext),
                icon: const Icon(Icons.close),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
