import '../../../../core/local/hive_service.dart';
import '../../../../core/utils/firebase_availability.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_source.dart';
import '../datasources/auth_remote_source.dart';
import '../models/user_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  static const Duration syncInterval = Duration(days: 1);

  final AuthRemoteSource remoteSource;
  final AuthLocalSource localSource;
  final HiveService hive;

  AuthRepositoryImpl({
    required this.remoteSource,
    required this.localSource,
    required this.hive,
  });

  @override
  Future<UserEntity> login(String username, String password) async {
    final name = username.trim();
    var reachedFirestore = false;

    // Try Firestore first so a password changed elsewhere takes effect, then
    // mirror the account locally for the next offline start.
    try {
      final remoteUser = await remoteSource.findByUsername(name);
      reachedFirestore = true;
      if (remoteUser != null) {
        await localSource.putUser(remoteUser);
        if (remoteUser.password != password) {
          throw const _InvalidCredentials();
        }
        await localSource.saveSession(remoteUser);
        return remoteUser;
      }
      // Username genuinely absent from Firestore — do not silently accept a
      // stale cached copy of a deleted account.
      await _removeStaleCachedUser(name);
      throw const _InvalidCredentials();
    } on _InvalidCredentials {
      rethrow;
    } catch (_) {
      // Firestore unreachable / not configured: authenticate against Hive.
    }

    await localSource.seedIfEmpty();
    final cached = localSource.findByUsername(name);
    if (cached == null || cached.password != password) {
      // Say which account store was actually consulted — otherwise a failure
      // caused by missing Firebase config is indistinguishable from a typo.
      throw Exception(
        reachedFirestore
            ? 'Invalid username or password.'
            : 'Invalid username or password. Firestore is unreachable, so only '
                  'the accounts stored on this device were checked '
                  '(${AuthLocalSourceImpl.seedAdminUsername} / '
                  '${AuthLocalSourceImpl.seedAdminPassword}).',
      );
    }
    await localSource.saveSession(cached);
    return cached;
  }

  @override
  Future<UserEntity?> getCurrentUser() async => localSource.sessionUser;

  @override
  Future<void> logout() => localSource.clearSession();

  @override
  Future<List<UserEntity>> getUsers({bool forceRefresh = false}) async {
    final now = DateTime.now();
    final lastSync = hive.usersLastSyncAt;
    final isStale =
        lastSync == null || now.difference(lastSync) >= syncInterval;

    if (forceRefresh || isStale) {
      try {
        final remoteUsers = await remoteSource.fetchUsers();
        await localSource.replaceAll(remoteUsers);
        await hive.setUsersLastSyncAt(now);
        if (remoteUsers.isNotEmpty) return remoteUsers;
        // An empty `users` collection would lock everyone out, so fall through
        // and re-seed the bundled accounts.
      } catch (_) {
        // Offline / unconfigured Firebase: serve the cache.
      }
    }

    await localSource.seedIfEmpty();
    return localSource.getUsers();
  }

  @override
  Future<void> saveUser(UserEntity user) async {
    final model = UserModel.fromEntity(user);
    try {
      final id = await remoteSource.upsertUser(model);
      await localSource.putUser(UserModel.fromEntity(user.copyWith(id: id)));
    } catch (e) {
      final localId = user.id.isEmpty
          ? 'local-${DateTime.now().microsecondsSinceEpoch}'
          : user.id;
      await localSource.putUser(
        UserModel.fromEntity(user.copyWith(id: localId)),
      );
      throw LocalOnlyWriteException(
        'Saved on this device only — Firestore is unreachable ($e).',
      );
    }
  }

  @override
  Future<void> deleteUser(String id) async {
    try {
      await remoteSource.deleteUser(id);
      await localSource.deleteUser(id);
    } catch (e) {
      await localSource.deleteUser(id);
      throw LocalOnlyWriteException(
        'Removed on this device only — Firestore is unreachable ($e).',
      );
    }
  }

  Future<void> _removeStaleCachedUser(String username) async {
    final cached = localSource.findByUsername(username);
    if (cached != null) await localSource.deleteUser(cached.id);
  }
}

/// Distinguishes "wrong credentials" from "Firestore unreachable" so a bad
/// password does not silently fall through to the offline cache.
class _InvalidCredentials implements Exception {
  const _InvalidCredentials();

  @override
  String toString() => 'Invalid username or password.';
}
