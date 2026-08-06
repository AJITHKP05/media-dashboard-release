import '../entities/user_entity.dart';

abstract class AuthRepository {
  /// Matches [username] / [password] against the `users` collection, falling
  /// back to the Hive cache when Firestore is unreachable.
  Future<UserEntity> login(String username, String password);

  /// The persisted session, if the app was closed while signed in.
  Future<UserEntity?> getCurrentUser();

  Future<void> logout();

  // ==========================================
  // Admin user management
  // ==========================================
  /// Reads Firestore at most once a day, same policy as the ads catalogue.
  Future<List<UserEntity>> getUsers({bool forceRefresh = false});

  Future<void> saveUser(UserEntity user);

  Future<void> deleteUser(String id);
}
