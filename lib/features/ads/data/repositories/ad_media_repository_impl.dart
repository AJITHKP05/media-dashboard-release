import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/observability/telemetry.dart';
import '../../../../core/utils/firebase_availability.dart';
import '../../domain/entities/ad_entity.dart';
import '../../domain/repositories/ad_media_repository.dart';

class AdMediaRepositoryImpl implements AdMediaRepository {
  /// Root folder inside the Storage bucket.
  static const String storageFolder = 'ads';

  /// Per-type ceilings, so a mistaken 2 GB pick fails fast and clearly instead
  /// of stalling the upload for minutes.
  static const int maxImageBytes = 10 * 1024 * 1024; // 10 MB
  static const int maxVideoBytes = 200 * 1024 * 1024; // 200 MB

  final ImagePicker picker;
  final FirebaseStorage? storageOverride;

  AdMediaRepositoryImpl({ImagePicker? picker, this.storageOverride})
    : picker = picker ?? ImagePicker();

  FirebaseStorage get storage => storageOverride ?? FirebaseStorage.instance;

  @override
  bool get isUploadAvailable => storageOverride != null || isFirebaseAvailable;

  @override
  Future<PickedMedia?> pickMedia(AdType type) async {
    if (type == AdType.text) {
      throw const AdMediaException('Text ads have no file to upload.');
    }

    final XFile? file;
    try {
      file = type == AdType.video
          ? await picker.pickVideo(source: ImageSource.gallery)
          : await picker.pickImage(source: ImageSource.gallery);
    } catch (e) {
      throw AdMediaException('Could not open the file picker ($e).');
    }
    if (file == null) return null; // Cancelled.

    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      throw const AdMediaException('That file is empty.');
    }

    final limit = type == AdType.video ? maxVideoBytes : maxImageBytes;
    if (bytes.length > limit) {
      final limitMb = (limit / (1024 * 1024)).round();
      throw AdMediaException(
        'That ${type.label.toLowerCase()} is too large — the limit is $limitMb MB.',
      );
    }

    return PickedMedia(
      bytes: bytes,
      fileName: file.name,
      contentType: file.mimeType ?? _contentTypeFor(file.name, type),
    );
  }

  @override
  Future<String> upload(
    PickedMedia media, {
    required AdType type,
    void Function(double progress)? onProgress,
  }) async {
    if (!isUploadAvailable) {
      throw const AdMediaException(
        'Firebase is not configured on this build, so uploads are unavailable. '
        'Paste a URL instead.',
      );
    }

    // Timestamp prefix keeps same-named files from overwriting each other.
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final safeName = _sanitise(media.fileName);
    final ref = storage.ref().child(
      '$storageFolder/${type.value}/${stamp}_$safeName',
    );

    try {
      final task = ref.putData(
        media.bytes,
        SettableMetadata(contentType: media.contentType),
      );

      if (onProgress != null) {
        task.snapshotEvents.listen(
          (snapshot) {
            final total = snapshot.totalBytes;
            if (total > 0) {
              onProgress(snapshot.bytesTransferred / total);
            }
          },
          // Failures surface from `await task` below; this listener must not
          // raise an unhandled async error of its own.
          onError: (_) {},
        );
      }

      await task;
      return await ref.getDownloadURL();
    } on FirebaseException catch (e, stack) {
      telemetry.recordError(e, stack, reason: 'ad-upload-failed');
      throw AdMediaException(_messageFor(e));
    } catch (e, stack) {
      telemetry.recordError(e, stack, reason: 'ad-upload-failed');
      throw AdMediaException('Upload failed ($e).');
    }
  }

  /// Turns Storage error codes into something an admin can act on.
  String _messageFor(FirebaseException e) {
    return switch (e.code) {
      'unauthorized' || 'storage/unauthorized' =>
        'Upload denied by Storage security rules. Allow writes to '
            '"$storageFolder/" for this user.',
      'canceled' || 'storage/canceled' => 'Upload cancelled.',
      'retry-limit-exceeded' || 'storage/retry-limit-exceeded' =>
        'Upload timed out. Check the connection and try again.',
      'quota-exceeded' ||
      'storage/quota-exceeded' => 'The Storage bucket is out of quota.',
      'object-not-found' || 'storage/object-not-found' =>
        'Storage path not found — is the bucket set up?',
      'unknown' || 'storage/unknown' =>
        'Storage rejected the upload (${e.message ?? 'unknown error'}).',
      _ => 'Upload failed: ${e.message ?? e.code}',
    };
  }

  String _sanitise(String fileName) {
    final cleaned = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return cleaned.isEmpty ? 'upload' : cleaned;
  }

  String _contentTypeFor(String fileName, AdType type) {
    final ext = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : '';
    return switch (ext) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'gif' => 'image/gif',
      'webp' => 'image/webp',
      'mp4' => 'video/mp4',
      'mov' => 'video/quicktime',
      'webm' => 'video/webm',
      'm4v' => 'video/x-m4v',
      _ => type == AdType.video ? 'video/mp4' : 'image/jpeg',
    };
  }
}
