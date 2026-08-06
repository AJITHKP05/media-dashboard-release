import '../../domain/entities/user_entity.dart';

class UserModel extends UserEntity {
  const UserModel({
    required super.id,
    required super.username,
    required super.password,
    required super.type,
  });

  factory UserModel.fromEntity(UserEntity user) => UserModel(
    id: user.id,
    username: user.username,
    password: user.password,
    type: user.type,
  );

  factory UserModel.fromFirestore(String id, Map<String, dynamic> data) {
    return UserModel(
      id: id,
      username: (data['username'] ?? '').toString(),
      password: (data['password'] ?? '').toString(),
      type: (data['type'] ?? UserEntity.viewerType).toString(),
    );
  }

  factory UserModel.fromMap(Map<dynamic, dynamic> map) {
    return UserModel(
      id: (map['id'] ?? '').toString(),
      username: (map['username'] ?? '').toString(),
      password: (map['password'] ?? '').toString(),
      type: (map['type'] ?? UserEntity.viewerType).toString(),
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'username': username,
    'password': password,
    'type': type,
  };

  Map<String, dynamic> toFirestore() => {
    'username': username,
    'password': password,
    'type': type,
  };
}
