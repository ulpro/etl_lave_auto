import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../../routes.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/common/mission_widgets.dart';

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

class _FieldPhoto {
  const _FieldPhoto({
    required this.category,
    this.bytes,
    this.id,
    this.imageUrl,
    this.label,
  });

  final String category;
  final Uint8List? bytes;
  final String? id;
  final String? imageUrl;
  final String? label;
}

class _PhotoCategory extends StatelessWidget {
  const _PhotoCategory({
    required this.title,
    required this.description,
    required this.icon,
    required this.photos,
    required this.onTakeCamera,
    required this.onPickGallery,
    required this.onRemovePhoto,
    required this.onPreviewPhoto,
  });

  final String title;
  final String description;
  final IconData icon;
  final List<MapEntry<int, _FieldPhoto>> photos;
  final VoidCallback onTakeCamera;
  final VoidCallback onPickGallery;
  final ValueChanged<int> onRemovePhoto;
  final ValueChanged<_FieldPhoto> onPreviewPhoto;

  @override
  Widget build(BuildContext context) {
    final count = photos.length;
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        side: BorderSide(
          color: count > 0 ? AppColors.aquaAccent : AppColors.outlineSubtle,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.aquaLight,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Icon(icon, size: 18, color: AppColors.aquaInk),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.aquaInk,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: count > 0
                        ? AppColors.successLight
                        : AppColors.surfaceBg,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                    border: Border.all(
                      color: count > 0
                          ? AppColors.success.withValues(alpha: 0.3)
                          : AppColors.outlineSubtle,
                    ),
                  ),
                  child: Text(
                    '$count ${count == 1 ? 'photo' : 'photos'}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: count > 0
                              ? AppColors.onSuccess
                              : AppColors.textSecondary,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(description, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 12),
            if (photos.isEmpty)
              InkWell(
                onTap: onTakeCamera,
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.aquaLight.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: AppColors.aquaAccent.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.add_a_photo_outlined,
                        size: 20,
                        color: AppColors.aquaInk,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Appuyez pour prendre une photo',
                          style:
                              Theme.of(context).textTheme.labelMedium?.copyWith(
                                    color: AppColors.primaryNavy,
                                  ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final entry in photos)
                    Stack(
                      children: [
                        InkWell(
                          onTap: () => onPreviewPhoto(entry.value),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          child: Container(
                            width: 84,
                            height: 84,
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              color: AppColors.aquaLight,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              border:
                                  Border.all(color: AppColors.outlineSubtle),
                            ),
                            child: entry.value.bytes != null
                                ? Image.memory(
                                    entry.value.bytes!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return const Icon(
                                        Icons.broken_image_outlined,
                                        color: AppColors.aquaInk,
                                      );
                                    },
                                  )
                                : (entry.value.imageUrl != null &&
                                        entry.value.imageUrl!.isNotEmpty)
                                    ? Image.network(
                                        entry.value.imageUrl!,
                                        fit: BoxFit.cover,
                                        errorBuilder:
                                            (context, error, stackTrace) {
                                          return const Icon(
                                            Icons.cloud_done_outlined,
                                            color: AppColors.aquaInk,
                                          );
                                        },
                                      )
                                    : const Icon(
                                        Icons.photo_outlined,
                                        color: AppColors.aquaInk,
                                      ),
                          ),
                        ),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: InkWell(
                            onTap: () => onRemovePhoto(entry.key),
                            borderRadius: BorderRadius.circular(AppRadius.full),
                            child: Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: AppColors.primaryNavy
                                    .withValues(alpha: 0.72),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close,
                                size: 14,
                                color: AppColors.onPrimaryNavy,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final stacked = constraints.maxWidth < 240;
                final cameraButton = ElevatedButton.icon(
                  onPressed: onTakeCamera,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  icon: const Icon(
                    Icons.photo_camera_outlined,
                    size: 18,
                    color: AppColors.aquaAccent,
                  ),
                  label: const Text('Caméra'),
                );
                final galleryButton = OutlinedButton.icon(
                  onPressed: onPickGallery,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  icon: const Icon(Icons.photo_library_outlined, size: 18),
                  label: const Text('Galerie'),
                );
                if (stacked) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      cameraButton,
                      const SizedBox(height: 8),
                      galleryButton,
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: cameraButton),
                    const SizedBox(width: 10),
                    Expanded(child: galleryButton),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
