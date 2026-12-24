part of '../field_photos_screen.dart';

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
