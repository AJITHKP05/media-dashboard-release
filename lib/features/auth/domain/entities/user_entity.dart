/// A document of the Firestore `users` collection.
///
/// NOTE: the schema keeps the password as a plain field, so it is compared (and
/// cached for offline login) as-is. Move to hashed credentials before this goes
/// anywhere near production.
class UserEntity {
  static const String adminType = 'admin';
  static const String viewerType = 'viewer';

  final String id;
  final String username;
  final String password;
  final String type;

  const UserEntity({
    required this.id,
    required this.username,
    required this.password,
    required this.type,
  });

  bool get isAdmin => type.trim().toLowerCase() == adminType;

  String get displayName => username;

  String get roleLabel => isAdmin ? 'Administrator' : 'Viewer';

  UserEntity copyWith({
    String? id,
    String? username,
    String? password,
    String? type,
  }) {
    return UserEntity(
      id: id ?? this.id,
      username: username ?? this.username,
      password: password ?? this.password,
      type: type ?? this.type,
    );
  }
}
