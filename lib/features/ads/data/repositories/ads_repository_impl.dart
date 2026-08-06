import '../../../../core/local/hive_service.dart';
import '../../../../core/observability/telemetry.dart';
import '../../../../core/utils/firebase_availability.dart';
import '../../domain/entities/ad_entity.dart';
import '../../domain/repositories/ads_repository.dart';
import '../datasources/ads_local_source.dart';
import '../datasources/ads_remote_source.dart';
import '../models/ad_model.dart';

class AdsRepositoryImpl implements AdsRepository {
  /// Firestore is read at most once inside this window; everything else is
  /// served straight from Hive to keep document reads down.
  static const Duration syncInterval = Duration(days: 1);

  final AdsRemoteSource remoteSource;
  final AdsLocalSource localSource;
  final HiveService hive;

  AdsRepositoryImpl({
    required this.remoteSource,
    required this.localSource,
    required this.hive,
  });

  @override
  Future<AdsResult> getAds({bool forceRefresh = false}) async {
    final now = DateTime.now();
    final lastSync = hive.adsLastSyncAt;
    final isStale =
        lastSync == null || now.difference(lastSync) >= syncInterval;

    String? syncError;

    // Deliberately not conditioned on an empty cache: an ads collection that is
    // legitimately empty must not trigger a Firestore read on every load.
    if (forceRefresh || isStale) {
      try {
        final remoteAds = await remoteSource.fetchAds();
        // An empty collection is a valid answer — an admin who deleted every ad
        // must not see the demo catalogue reappear.
        await localSource.replaceAll(remoteAds);
        await hive.setAdsLastSyncAt(now);
        return AdsResult(
          ads: remoteAds,
          source: AdsSource.remote,
          lastSyncedAt: now,
        );
      } catch (e, stack) {
        // Offline / unconfigured Firebase: fall through to whatever Hive holds.
        // Reported as a non-fatal because the UI only shows a quiet banner.
        syncError = e.toString();
        telemetry.recordError(e, stack, reason: 'ads-sync-failed');
      }
    }

    // Nothing cached and Firestore has never answered: bootstrap the demo
    // catalogue so an unconfigured device still renders a dashboard.
    if (localSource.isEmpty && lastSync == null) {
      await localSource.seedIfEmpty();
      return AdsResult(
        ads: localSource.getAds(),
        source: AdsSource.seed,
        syncError: syncError,
      );
    }

    return AdsResult(
      ads: localSource.getAds(),
      source: AdsSource.cache,
      lastSyncedAt: lastSync,
      syncError: syncError,
    );
  }

  @override
  Future<void> saveAd(AdEntity ad) async {
    final model = AdModel.fromEntity(ad);
    try {
      final id = await remoteSource.upsertAd(model);
      await localSource.putAd(AdModel.fromEntity(ad.copyWith(id: id)));
    } catch (e) {
      // Keep the admin's edit rather than dropping it, but say it is local-only.
      final localId = ad.id.isEmpty
          ? 'local-${DateTime.now().microsecondsSinceEpoch}'
          : ad.id;
      await localSource.putAd(AdModel.fromEntity(ad.copyWith(id: localId)));
      throw LocalOnlyWriteException(
        'Saved on this device only — Firestore is unreachable ($e).',
      );
    }
  }

  @override
  Future<void> deleteAd(String id) async {
    try {
      await remoteSource.deleteAd(id);
      await localSource.deleteAd(id);
    } catch (e) {
      await localSource.deleteAd(id);
      throw LocalOnlyWriteException(
        'Removed on this device only — Firestore is unreachable ($e).',
      );
    }
  }
}
