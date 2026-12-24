part of '../field_photos_screen.dart';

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
