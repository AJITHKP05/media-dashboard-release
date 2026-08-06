import '../entities/ad_entity.dart';
import '../repositories/ads_repository.dart';

/// Admin-side create / update / delete for the `ads` collection.
class ManageAdsUseCase {
  final AdsRepository repository;

  ManageAdsUseCase({required this.repository});

  Future<void> save(AdEntity ad) {
    if (ad.url.trim().isEmpty) {
      return Future.error(
        ad.type == AdType.text
            ? 'Enter the announcement text.'
            : 'Enter the media URL.',
      );
    }
    if (ad.type != AdType.text && !_looksLikeUrl(ad.url)) {
      return Future.error('“${ad.url}” is not a valid http(s) URL.');
    }
    if (ad.location.trim().isEmpty) {
      return Future.error('Enter a location for this ad.');
    }
    return repository.saveAd(ad);
  }

  Future<void> delete(String id) {
    if (id.isEmpty) return Future.error('This ad has no id to delete.');
    return repository.deleteAd(id);
  }

  bool _looksLikeUrl(String value) {
    final uri = Uri.tryParse(value.trim());
    return uri != null &&
        uri.hasScheme &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }
}
