import '../entities/ad_entity.dart';
import '../repositories/ad_media_repository.dart';

/// Picks a file for an image/video ad and uploads it to Firebase Storage,
/// returning the download URL to store in the ad's `url` field.
class UploadAdMediaUseCase {
  final AdMediaRepository repository;

  UploadAdMediaUseCase({required this.repository});

  bool get isAvailable => repository.isUploadAvailable;

  Future<PickedMedia?> pick(AdType type) => repository.pickMedia(type);

  Future<String> upload(
    PickedMedia media, {
    required AdType type,
    void Function(double progress)? onProgress,
  }) {
    return repository.upload(media, type: type, onProgress: onProgress);
  }

  /// Pick-then-upload in one call. Returns null when the admin cancelled.
  Future<String?> pickAndUpload(
    AdType type, {
    void Function(double progress)? onProgress,
  }) async {
    final media = await pick(type);
    if (media == null) return null;
    return upload(media, type: type, onProgress: onProgress);
  }
}
