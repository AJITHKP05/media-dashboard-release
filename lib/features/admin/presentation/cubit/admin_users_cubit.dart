import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/firebase_availability.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../auth/domain/usecases/manage_users_usecase.dart';
import 'admin_users_state.dart';

class AdminUsersCubit extends Cubit<AdminUsersState> {
  final ManageUsersUseCase manageUsersUseCase;

  AdminUsersCubit({required this.manageUsersUseCase})
    : super(const AdminUsersState());

  Future<void> load({bool forceRefresh = false}) async {
    emit(state.copyWith(isLoading: true, clearError: true, clearNotice: true));
    try {
      final users = await manageUsersUseCase.load(forceRefresh: forceRefresh);
      emit(state.copyWith(isLoading: false, users: _sorted(users)));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: _message(e)));
    }
  }

  Future<bool> saveUser(UserEntity user) async {
    emit(state.copyWith(isSaving: true, clearError: true, clearNotice: true));
    try {
      await manageUsersUseCase.save(user, existing: state.users);
      await _reload();
      return true;
    } on LocalOnlyWriteException catch (e) {
      await _reload(notice: e.message);
      return true;
    } catch (e) {
      emit(state.copyWith(isSaving: false, error: _message(e)));
      return false;
    }
  }

  Future<bool> deleteUser(String id) async {
    emit(state.copyWith(isSaving: true, clearError: true, clearNotice: true));
    try {
      await manageUsersUseCase.delete(id, existing: state.users);
      await _reload();
      return true;
    } on LocalOnlyWriteException catch (e) {
      await _reload(notice: e.message);
      return true;
    } catch (e) {
      emit(state.copyWith(isSaving: false, error: _message(e)));
      return false;
    }
  }

  void setQuery(String query) => emit(state.copyWith(query: query));

  void dismissNotice() => emit(state.copyWith(clearNotice: true));

  Future<void> _reload({String? notice}) async {
    final users = await manageUsersUseCase.load();
    emit(
      state.copyWith(
        isSaving: false,
        users: _sorted(users),
        notice: notice,
        clearError: true,
      ),
    );
  }

  /// Admins first, then alphabetical.
  List<UserEntity> _sorted(List<UserEntity> users) {
    final sorted = List<UserEntity>.of(users);
    sorted.sort((a, b) {
      if (a.isAdmin != b.isAdmin) return a.isAdmin ? -1 : 1;
      return a.username.toLowerCase().compareTo(b.username.toLowerCase());
    });
    return sorted;
  }

  String _message(Object error) =>
      error.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
}
