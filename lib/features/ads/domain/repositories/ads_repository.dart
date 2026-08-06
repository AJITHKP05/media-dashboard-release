import '../entities/ad_entity.dart';

/// Where a list of ads actually came from, so the UI can be honest about it.
enum AdsSource { remote, cache, seed }

class AdsResult {
  final List<AdEntity> ads;
  final AdsSource source;
  final DateTime? lastSyncedAt;

  /// Set when a Firestore refresh was attempted and failed, and the cache was
  /// used instead.
  final String? syncError;

  const AdsResult({
    required this.ads,
    required this.source,
    this.lastSyncedAt,
    this.syncError,
  });
}

abstract class AdsRepository {
  /// Returns the ad catalogue, reading Firestore only when the cache is older
  /// than a day (or when [forceRefresh] is set).
  Future<AdsResult> getAds({bool forceRefresh = false});

  Future<void> saveAd(AdEntity ad);
  Future<void> deleteAd(String id);
}
