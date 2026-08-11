import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/observability/telemetry.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/login_usecase.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final LoginUseCase loginUseCase;
  final AuthRepository authRepository;

  AuthCubit({required this.loginUseCase, required this.authRepository})
    : super(const AuthInitial());

  UserEntity? get currentUser {
    final state = this.state;
    return state is AuthAuthenticated ? state.user : null;
  }

  Future<void> login(String username, String password) async {
    emit(const AuthLoading());
    try {
      final user = await loginUseCase.execute(username, password);
      telemetry.setUser(id: user.id, role: user.type);
      telemetry.logEvent('login', {'role': user.type});
      emit(AuthAuthenticated(user));
    } catch (e, stack) {
      telemetry.recordError(e, stack, reason: 'login-failed');
      telemetry.logEvent('login_failed');
      emit(AuthError(_message(e)));
    }
  }

  Future<void> checkCurrentUser() async {
    try {
      final user = await authRepository.getCurrentUser();
      if (user != null) {
        emit(AuthAuthenticated(user));
      } else {
        emit(const AuthInitial());
      }
    } catch (_) {
      emit(const AuthInitial());
    }
  }

  Future<void> logout() async {
    emit(const AuthLoading());
    await authRepository.logout();
    telemetry.logEvent('logout');
    telemetry.clearUser();
    emit(const AuthInitial());
  }

  /// Keeps the session in step when an admin edits their own account.
  void refreshSession(UserEntity user) {
    if (currentUser?.id == user.id) emit(AuthAuthenticated(user));
  }

  String _message(Object error) =>
      error.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
}
