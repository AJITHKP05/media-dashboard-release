import '../entities/user_entity.dart';
import '../repositories/auth_repository.dart';

/// Admin-side create / update / delete for the `users` collection.
class ManageUsersUseCase {
  final AuthRepository repository;

  ManageUsersUseCase({required this.repository});

  Future<List<UserEntity>> load({bool forceRefresh = false}) =>
      repository.getUsers(forceRefresh: forceRefresh);

  Future<void> save(UserEntity user, {required List<UserEntity> existing}) {
    final username = user.username.trim();
    if (username.isEmpty) {
      return Future.error('Enter a username.');
    }
    if (user.password.length < 6) {
      return Future.error('Password must be at least 6 characters long.');
    }
    final duplicate = existing.any(
      (u) =>
          u.id != user.id &&
          u.username.trim().toLowerCase() == username.toLowerCase(),
    );
    if (duplicate) {
      return Future.error('The username “$username” is already taken.');
    }
    return repository.saveUser(user.copyWith(username: username));
  }

  /// Refuses to remove the last admin, which would lock everyone out of the
  /// management screens.
  Future<void> delete(String id, {required List<UserEntity> existing}) {
    if (id.isEmpty) return Future.error('This user has no id to delete.');
    final matches = existing.where((u) => u.id == id).toList();
    final isTargetAdmin = matches.isNotEmpty && matches.first.isAdmin;
    if (isTargetAdmin) {
      final otherAdmins = existing.where((u) => u.isAdmin && u.id != id).length;
      if (otherAdmins == 0) {
        return Future.error('Cannot delete the only admin account.');
      }
    }
    return repository.deleteUser(id);
  }
}
