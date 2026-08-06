import '../../../../core/local/hive_service.dart';
import '../../domain/entities/user_entity.dart';
import '../models/user_model.dart';

abstract class AuthLocalSource {
  List<UserModel> getUsers();
  UserModel? findByUsername(String username);
  bool get isEmpty;

  Future<void> replaceAll(List<UserModel> users);
  Future<void> putUser(UserModel user);
  Future<void> deleteUser(String id);

  /// Bootstraps a default admin so a device with no Firebase config can still
  /// be signed into.
  Future<void> seedIfEmpty();

  UserModel? get sessionUser;
  Future<void> saveSession(UserModel user);
  Future<void> clearSession();
}

class AuthLocalSourceImpl implements AuthLocalSource {
  /// Credentials created by [seedIfEmpty].
  static const String seedAdminUsername = 'admin';
  static const String seedAdminPassword = 'admin123';
  static const String seedViewerUsername = 'viewer';
  static const String seedViewerPassword = 'viewer123';

  final HiveService hive;

  AuthLocalSourceImpl({required this.hive});

  @override
  bool get isEmpty => hive.usersBox.isEmpty;

  @override
  List<UserModel> getUsers() {
    return hive.usersBox.values
        .map((raw) => UserModel.fromMap(raw))
        .where((user) => user.id.isNotEmpty)
        .toList();
  }

  @override
  UserModel? findByUsername(String username) {
    final target = username.trim().toLowerCase();
    for (final user in getUsers()) {
      if (user.username.trim().toLowerCase() == target) return user;
    }
    return null;
  }

  @override
  Future<void> replaceAll(List<UserModel> users) async {
    await hive.usersBox.clear();
    await hive.usersBox.putAll({for (final u in users) u.id: u.toMap()});
  }

  @override
  Future<void> putUser(UserModel user) =>
      hive.usersBox.put(user.id, user.toMap());

  @override
  Future<void> deleteUser(String id) => hive.usersBox.delete(id);

  @override
  Future<void> seedIfEmpty() async {
    if (hive.usersBox.isNotEmpty) return;
    const seeded = [
      UserModel(
        id: 'seed-admin',
        username: seedAdminUsername,
        password: seedAdminPassword,
        type: UserEntity.adminType,
      ),
      UserModel(
        id: 'seed-viewer',
        username: seedViewerUsername,
        password: seedViewerPassword,
        type: UserEntity.viewerType,
      ),
    ];
    await hive.usersBox.putAll({for (final u in seeded) u.id: u.toMap()});
  }

  @override
  UserModel? get sessionUser {
    final raw = hive.sessionUser;
    if (raw == null) return null;
    final user = UserModel.fromMap(raw);
    return user.username.isEmpty ? null : user;
  }

  @override
  Future<void> saveSession(UserModel user) =>
      hive.saveSessionUser(user.toMap());

  @override
  Future<void> clearSession() => hive.clearSessionUser();
}
