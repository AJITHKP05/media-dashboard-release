import '../../../ads/domain/entities/ad_entity.dart';
import '../../../ads/domain/repositories/ads_repository.dart';

class AdminAdsState {
  final bool isLoading;
  final bool isSaving;

  /// The full catalogue, newest expiry first — unshuffled, unlike the viewer.
  final List<AdEntity> ads;
  final AdsSource source;
  final DateTime? lastSyncedAt;

  /// Blocking failure (nothing could be loaded).
  final String? error;

  /// Non-blocking notice, e.g. a write that only reached the local cache.
  final String? notice;

  final AdType? typeFilter;
  final AdStatus? statusFilter;
  final String query;

  const AdminAdsState({
    this.isLoading = false,
    this.isSaving = false,
    this.ads = const [],
    this.source = AdsSource.cache,
    this.lastSyncedAt,
    this.error,
    this.notice,
    this.typeFilter,
    this.statusFilter,
    this.query = '',
  });

  List<AdEntity> get filteredAds {
    final needle = query.trim().toLowerCase();
    return ads.where((ad) {
      if (typeFilter != null && ad.type != typeFilter) return false;
      if (statusFilter != null && ad.status != statusFilter) return false;
      if (needle.isEmpty) return true;
      return ad.displayName.toLowerCase().contains(needle) ||
          ad.url.toLowerCase().contains(needle) ||
          ad.location.toLowerCase().contains(needle);
    }).toList();
  }

  /// Ads inside the expiry window, soonest first — the "handle these now" list.
  List<AdEntity> get expiringSoon {
    final list = ads.where((ad) => ad.status == AdStatus.expiringSoon).toList()
      ..sort((a, b) => a.expiry!.compareTo(b.expiry!));
    return list;
  }

  List<AdEntity> get expired =>
      ads.where((ad) => ad.status == AdStatus.expired).toList();

  List<AdEntity> get active =>
      ads.where((ad) => ad.status == AdStatus.active).toList();

  int countOfType(AdType type) => ads.where((ad) => ad.type == type).length;

  bool get hasFilters =>
      typeFilter != null || statusFilter != null || query.trim().isNotEmpty;

  AdminAdsState copyWith({
    bool? isLoading,
    bool? isSaving,
    List<AdEntity>? ads,
    AdsSource? source,
    DateTime? lastSyncedAt,
    String? error,
    String? notice,
    AdType? typeFilter,
    AdStatus? statusFilter,
    String? query,
    bool clearError = false,
    bool clearNotice = false,
    bool clearTypeFilter = false,
    bool clearStatusFilter = false,
  }) {
    return AdminAdsState(
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      ads: ads ?? this.ads,
      source: source ?? this.source,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      error: clearError ? null : (error ?? this.error),
      notice: clearNotice ? null : (notice ?? this.notice),
      typeFilter: clearTypeFilter ? null : (typeFilter ?? this.typeFilter),
      statusFilter: clearStatusFilter
          ? null
          : (statusFilter ?? this.statusFilter),
      query: query ?? this.query,
    );
  }
}
