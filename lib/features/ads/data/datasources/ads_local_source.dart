import '../../../../core/local/hive_service.dart';
import '../models/ad_model.dart';

abstract class AdsLocalSource {
  List<AdModel> getAds();
  bool get isEmpty;

  /// Replaces the cached collection with a freshly fetched snapshot.
  Future<void> replaceAll(List<AdModel> ads);

  Future<void> putAd(AdModel ad);
  Future<void> deleteAd(String id);

  /// Writes the demo catalogue so a device with no Firebase config still has a
  /// dashboard to render.
  Future<void> seedIfEmpty();
}

class AdsLocalSourceImpl implements AdsLocalSource {
  final HiveService hive;

  AdsLocalSourceImpl({required this.hive});

  @override
  bool get isEmpty => hive.adsBox.isEmpty;

  @override
  List<AdModel> getAds() {
    return hive.adsBox.values
        .map((raw) => AdModel.fromMap(raw))
        .where((ad) => ad.id.isNotEmpty)
        .toList();
  }

  @override
  Future<void> replaceAll(List<AdModel> ads) async {
    await hive.adsBox.clear();
    await hive.adsBox.putAll({for (final ad in ads) ad.id: ad.toMap()});
  }

  @override
  Future<void> putAd(AdModel ad) => hive.adsBox.put(ad.id, ad.toMap());

  @override
  Future<void> deleteAd(String id) => hive.adsBox.delete(id);

  @override
  Future<void> seedIfEmpty() async {
    if (hive.adsBox.isNotEmpty) return;
    // await hive.adsBox.putAll({for (final ad in _demoAds) ad.id: ad.toMap()});
  }

  // static List<AdModel> get _demoAds {
  //   final now = DateTime.now();
  //   DateTime inDays(int days) => DateTime(now.year, now.month, now.day + days);

  //   return [
  //     AdModel(
  //       name:"demo-video-1" ,
  //       id: 'demo-video-1',
  //       type: AdType.video,
  //       url: 'https://www.youtube.com/watch?v=ScMzIvxBSi4',
  //       expiry: inDays(45),
  //       location: 'Kochi, Kerala',
  //     ),
  //     AdModel(
  //       name: 'demo-video-2',
  //       id: 'demo-video-2',
  //       type: AdType.video,
  //       url:
  //           'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
  //       expiry: inDays(5),
  //       location: 'Bengaluru, Karnataka',
  //     ),
  //     AdModel(
  //       name: 'demo-image-1',
  //       id: 'demo-image-1',
  //       type: AdType.image,
  //       url:
  //           'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=1200&q=80',
  //       expiry: inDays(30),
  //       location: 'Kochi, Kerala',
  //     ),
  //     AdModel(
  //       name: 'demo-image-2',
  //       id: 'demo-image-2',
  //       type: AdType.image,
  //       url:
  //           'https://images.unsplash.com/photo-1470071459604-3b5ec3a7fe05?auto=format&fit=crop&w=1200&q=80',
  //       expiry: inDays(12),
  //       location: 'Munnar, Kerala',
  //     ),
  //     AdModel(
  //       id: 'demo-image-3',
  //       id: 'demo-image-3',
  //       type: AdType.image,
  //       url:
  //           'https://images.unsplash.com/photo-1447752875215-b2761acb3c5d?auto=format&fit=crop&w=1200&q=80',
  //       expiry: inDays(3),
  //       location: 'Wayanad, Kerala',
  //     ),
  //     AdModel(
  //       id: 'demo-image-4',
  //       type: AdType.image,
  //       url:
  //           'https://images.unsplash.com/photo-1469474968028-56623f02e42e?auto=format&fit=crop&w=1200&q=80',
  //       expiry: null,
  //       location: 'All locations',
  //     ),
  //     AdModel(
  //       id: 'demo-text-1',
  //       type: AdType.text,
  //       url:
  //           '🚀 SPECIAL PROMOTION: Get 20% off on all Premium Subscriptions this week. Use code TVPREMIUM20.',
  //       expiry: inDays(9),
  //       location: 'All locations',
  //     ),
  //     AdModel(
  //       id: 'demo-text-2',
  //       type: AdType.text,
  //       url:
  //           '🌍 ENVIRONMENT DIRECTIVE: Learn more about our carbon offset initiatives and join the green revolution.',
  //       expiry: inDays(2),
  //       location: 'Kochi, Kerala',
  //     ),
  //     AdModel(
  //       id: 'demo-text-3',
  //       type: AdType.text,
  //       url:
  //           '📈 MARKET BULLETIN: Platform upgrades are scheduled for Sunday between 02:00 and 04:00 UTC.',
  //       expiry: inDays(21),
  //       location: 'All locations',
  //     ),
  //   ];
  // }
}
