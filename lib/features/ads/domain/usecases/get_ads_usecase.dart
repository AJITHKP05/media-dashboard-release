import '../repositories/ads_repository.dart';

class GetAdsUseCase {
  final AdsRepository repository;

  GetAdsUseCase({required this.repository});

  Future<AdsResult> execute({bool forceRefresh = false}) =>
      repository.getAds(forceRefresh: forceRefresh);
}
