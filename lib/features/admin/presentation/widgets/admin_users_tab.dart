import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../common/app_colors.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../cubit/admin_users_cubit.dart';
import '../cubit/admin_users_state.dart';
import 'user_form_dialog.dart';

/// Full CRUD list over the `users` collection.
class AdminUsersTab extends StatefulWidget {
  const AdminUsersTab({super.key});

  @override
  State<AdminUsersTab> createState() => _AdminUsersTabState();
}

class _AdminUsersTabState extends State<AdminUsersTab> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext buildContext) {
    return BlocBuilder<AdminUsersCubit, AdminUsersState>(
      builder: (context, state) {
        final users = state.filteredUsers;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _toolbar(context, state),
            const Divider(height: 1, color: AppColors.glassBorder),
            Expanded(
              child: state.isLoading && state.users.isEmpty
                  ? const Center(
                      child: CircularProgressIndicator(color: AppColors.accent),
                    )
                  : users.isEmpty
                  ? const Center(
                      child: Text(
                        'No accounts match your search.',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondaryDark,
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                      itemCount: users.length,
                      itemBuilder: (context, index) =>
                          _userRow(context, users[index]),
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _toolbar(BuildContext context, AdminUsersState state) {
    final cubit = context.read<AdminUsersCubit>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 44,
              child: TextField(
                controller: _searchController,
                onChanged: cubit.setQuery,
                style: const TextStyle(fontSize: 13),
                decoration: const InputDecoration(
                  hintText: 'Search by username or role',
                  isDense: true,
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 18,
                    color: AppColors.textSecondaryDark,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '${state.adminCount} admin · ${state.viewerCount} viewer',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondaryDark,
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton.icon(
            onPressed: () => _edit(context, null),
            icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
            label: const Text('New user'),
          ),
        ],
      ),
    );
  }

  Widget _userRow(BuildContext context, UserEntity user) {
    final isSelf = context.read<AuthCubit>().currentUser?.id == user.id;
    final accent = user.isAdmin
        ? AppColors.primaryLight
        : AppColors.accentLight;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelf
              ? AppColors.primary.withValues(alpha: 0.45)
              : AppColors.glassBorder,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: accent.withValues(alpha: 0.3)),
            ),
            child: Icon(
              user.isAdmin
                  ? Icons.shield_outlined
                  : Icons.person_outline_rounded,
              color: accent,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      user.username,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimaryDark,
                      ),
                    ),
                    if (isSelf) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'YOU',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            color: AppColors.primaryLight,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${user.roleLabel} · type: ${user.type}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMutedDark,
                  ),
                ),
              ],
            ),
          ),

          IconButton(
            onPressed: () => _edit(context, user),
            icon: const Icon(Icons.edit_outlined, size: 18),
            color: AppColors.accentLight,
            tooltip: 'Edit this user',
            visualDensity: VisualDensity.compact,
          ),
          IconButton(
            onPressed: isSelf ? null : () => _confirmDelete(context, user),
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            color: AppColors.error,
            disabledColor: AppColors.textMutedDark.withValues(alpha: 0.4),
            tooltip: isSelf
                ? 'You cannot delete your own account'
                : 'Delete this user',
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }

  Future<void> _edit(BuildContext context, UserEntity? user) async {
    final cubit = context.read<AdminUsersCubit>();
    final authCubit = context.read<AuthCubit>();
    final isSelf = user != null && authCubit.currentUser?.id == user.id;

    final edited = await UserFormDialog.show(
      context,
      user: user,
      isSelf: isSelf,
    );
    if (edited == null) return;

    final saved = await cubit.saveUser(edited);
    // Keep the live session in step when an admin renames or re-passwords self.
    if (saved && isSelf) authCubit.refreshSession(edited);
  }

  Future<void> _confirmDelete(BuildContext context, UserEntity user) async {
    final cubit = context.read<AdminUsersCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.glassBorder),
        ),
        title: const Text('Delete this user?'),
        content: Text(
          '“${user.username}” (${user.roleLabel}) will no longer be able to '
          'sign in.',
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondaryDark,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textSecondaryDark),
            ),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            label: const Text('Delete'),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
          ),
        ],
      ),
    );
    if (confirmed == true) await cubit.deleteUser(user.id);
  }
}
