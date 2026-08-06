import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/utils/firebase_availability.dart';
import '../models/ad_model.dart';

abstract class AdsRemoteSource {
  bool get isAvailable;

  /// Reads the whole `ads` collection. Called at most once a day.
  Future<List<AdModel>> fetchAds();

  /// Creates the document when [ad.id] is empty, otherwise overwrites it.
  /// Returns the document id.
  Future<String> upsertAd(AdModel ad);

  Future<void> deleteAd(String id);
}

class AdsRemoteSourceImpl implements AdsRemoteSource {
  static const String collectionName = 'ads';

  /// Injection seam for tests; production reads [FirebaseFirestore.instance].
  final FirebaseFirestore? firestoreOverride;

  AdsRemoteSourceImpl({this.firestoreOverride});

  FirebaseFirestore get firestore =>
      firestoreOverride ?? FirebaseFirestore.instance;

  @override
  bool get isAvailable => firestoreOverride != null || isFirebaseAvailable;

  CollectionReference<Map<String, dynamic>> get _collection =>
      firestore.collection(collectionName);

  @override
  Future<List<AdModel>> fetchAds() async {
    if (!isAvailable) {
      throw Exception('Firebase is not configured on this device.');
    }
    final snapshot = await _collection.get();
    return snapshot.docs
        .map((doc) => AdModel.fromFirestore(doc.id, doc.data()))
        .toList();
  }

  @override
  Future<String> upsertAd(AdModel ad) async {
    if (!isAvailable) {
      throw Exception('Firebase is not configured on this device.');
    }
    if (ad.id.isEmpty) {
      final doc = await _collection.add(ad.toFirestore());
      return doc.id;
    }
    await _collection.doc(ad.id).set(ad.toFirestore());
    return ad.id;
  }

  @override
  Future<void> deleteAd(String id) async {
    if (!isAvailable) {
      throw Exception('Firebase is not configured on this device.');
    }
    await _collection.doc(id).delete();
  }
}
