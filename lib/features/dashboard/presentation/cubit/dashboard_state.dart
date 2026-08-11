import '../../../ads/domain/entities/ad_entity.dart';
import '../../../ads/domain/repositories/ads_repository.dart';

abstract class DashboardState {
  const DashboardState();
}

class DashboardInitial extends DashboardState {
  const DashboardInitial();
}

class DashboardLoading extends DashboardState {
  const DashboardLoading();
}

class DashboardLoaded extends DashboardState {
  /// Every playable ad, already shuffled for this session.
  final List<AdEntity> ads;
  final String locationText;
  final AdsSource source;
  final DateTime? lastSyncedAt;

  /// Non-null when the daily Firestore refresh failed and the Hive cache was
  /// used instead.
  final String? syncWarning;

  const DashboardLoaded({
    required this.ads,
    required this.locationText,
    required this.source,
    this.lastSyncedAt,
    this.syncWarning,
  });

  List<AdEntity> get videoAds => _ofType(AdType.video);
  List<AdEntity> get imageAds => _ofType(AdType.image);
  List<AdEntity> get textAds => _ofType(AdType.text);

  bool get isEmpty => ads.isEmpty;

  List<AdEntity> _ofType(AdType type) =>
      ads.where((ad) => ad.type == type).toList();
}

class DashboardError extends DashboardState {
  final String message;
  const DashboardError(this.message);
}
