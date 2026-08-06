import 'dart:typed_data';

import '../entities/ad_entity.dart';

/// A file the admin chose from the device, held in memory so the same bytes
/// upload identically on web and mobile.
class PickedMedia {
  final Uint8List bytes;
  final String fileName;
  final String contentType;

  const PickedMedia({
    required this.bytes,
    required this.fileName,
    required this.contentType,
  });

  int get sizeInBytes => bytes.length;

  String get readableSize {
    const units = ['B', 'KB', 'MB', 'GB'];
    var size = sizeInBytes.toDouble();
    var unit = 0;
    while (size >= 1024 && unit < units.length - 1) {
      size /= 1024;
      unit++;
    }
    return '${size.toStringAsFixed(size < 10 && unit > 0 ? 1 : 0)} ${units[unit]}';
  }
}

/// Raised for every user-facing upload failure, already carrying a message
/// that is safe to put straight into a toast.
class AdMediaException implements Exception {
  final String message;
  const AdMediaException(this.message);

  @override
  String toString() => message;
}

abstract class AdMediaRepository {
  /// Whether uploading is possible at all (Firebase configured on this build).
  bool get isUploadAvailable;

  /// Opens the picker for the given [type]. Returns null when the admin
  /// cancelled — that is not an error.
  Future<PickedMedia?> pickMedia(AdType type);

  /// Uploads to Firebase Storage and returns the public download URL.
  /// [onProgress] receives 0.0–1.0.
  Future<String> upload(
    PickedMedia media, {
    required AdType type,
    void Function(double progress)? onProgress,
  });
}
