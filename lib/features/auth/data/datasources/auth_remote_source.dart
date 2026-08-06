import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/utils/firebase_availability.dart';
import '../models/user_model.dart';

abstract class AuthRemoteSource {
  bool get isAvailable;

  /// Looks up a single account by its `username` field.
  Future<UserModel?> findByUsername(String username);

  /// Whole `users` collection, for the admin user-management screen.
  Future<List<UserModel>> fetchUsers();

  /// Creates the document when [user.id] is empty, otherwise overwrites it.
  /// Returns the document id.
  Future<String> upsertUser(UserModel user);

  Future<void> deleteUser(String id);
}

class AuthRemoteSourceImpl implements AuthRemoteSource {
  static const String collectionName = 'users';

  /// Injection seam for tests; production reads [FirebaseFirestore.instance].
  final FirebaseFirestore? firestoreOverride;

  AuthRemoteSourceImpl({this.firestoreOverride});

  FirebaseFirestore get firestore =>
      firestoreOverride ?? FirebaseFirestore.instance;

  @override
  bool get isAvailable => firestoreOverride != null || isFirebaseAvailable;

  CollectionReference<Map<String, dynamic>> get _collection =>
      firestore.collection(collectionName);

  void _assertAvailable() {
    if (!isAvailable) {
      throw Exception('Firebase is not configured on this device.');
    }
  }

  @override
  Future<UserModel?> findByUsername(String username) async {
    _assertAvailable();
    final snapshot = await _collection
        .where('username', isEqualTo: username)
        .limit(1)
        .get();
    if (snapshot.docs.isEmpty) return null;
    final doc = snapshot.docs.first;
    return UserModel.fromFirestore(doc.id, doc.data());
  }

  @override
  Future<List<UserModel>> fetchUsers() async {
    _assertAvailable();
    final snapshot = await _collection.get();
    return snapshot.docs
        .map((doc) => UserModel.fromFirestore(doc.id, doc.data()))
        .toList();
  }

  @override
  Future<String> upsertUser(UserModel user) async {
    _assertAvailable();
    if (user.id.isEmpty) {
      final doc = await _collection.add(user.toFirestore());
      return doc.id;
    }
    await _collection.doc(user.id).set(user.toFirestore());
    return user.id;
  }

  @override
  Future<void> deleteUser(String id) async {
    _assertAvailable();
    await _collection.doc(id).delete();
  }
}
