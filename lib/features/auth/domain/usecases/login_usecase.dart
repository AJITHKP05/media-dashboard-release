import '../entities/user_entity.dart';
import '../repositories/auth_repository.dart';

class LoginUseCase {
  final AuthRepository repository;

  LoginUseCase({required this.repository});

  Future<UserEntity> execute(String username, String password) {
    if (username.trim().isEmpty) {
      return Future.error('Enter your username');
    }
    if (password.isEmpty) {
      return Future.error('Enter your password');
    }
    return repository.login(username.trim(), password);
  }
}
