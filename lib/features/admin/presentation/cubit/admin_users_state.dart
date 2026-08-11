import '../../../auth/domain/entities/user_entity.dart';

class AdminUsersState {
  final bool isLoading;
  final bool isSaving;
  final List<UserEntity> users;
  final String? error;
  final String? notice;
  final String query;

  const AdminUsersState({
    this.isLoading = false,
    this.isSaving = false,
    this.users = const [],
    this.error,
    this.notice,
    this.query = '',
  });

  List<UserEntity> get filteredUsers {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return users;
    return users
        .where(
          (u) =>
              u.username.toLowerCase().contains(needle) ||
              u.type.toLowerCase().contains(needle),
        )
        .toList();
  }

  int get adminCount => users.where((u) => u.isAdmin).length;
  int get viewerCount => users.length - adminCount;

  AdminUsersState copyWith({
    bool? isLoading,
    bool? isSaving,
    List<UserEntity>? users,
    String? error,
    String? notice,
    String? query,
    bool clearError = false,
    bool clearNotice = false,
  }) {
    return AdminUsersState(
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      users: users ?? this.users,
      error: clearError ? null : (error ?? this.error),
      notice: clearNotice ? null : (notice ?? this.notice),
      query: query ?? this.query,
    );
  }
}
