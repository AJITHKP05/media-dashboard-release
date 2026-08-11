import 'package:flutter/material.dart';

import '../../../../common/app_colors.dart';
import '../../../auth/domain/entities/user_entity.dart';

/// Create / edit form for one document of the `users` collection.
///
/// Returns the edited [UserEntity], or `null` if the admin cancelled.
class UserFormDialog extends StatefulWidget {
  final UserEntity? user;

  /// True when the admin is editing their own account, which locks the role so
  /// they cannot demote themselves out of the console.
  final bool isSelf;

  /// Renders as a full page rather than a centred dialog — see
  /// [AdFormDialog] for why short screens need this.
  final bool fullscreen;

  const UserFormDialog({
    super.key,
    this.user,
    this.isSelf = false,
    this.fullscreen = false,
  });

  /// Height below which the centred dialog stops being usable.
  static const double _fullscreenBelowHeight = 560;

  static Future<UserEntity?> show(
    BuildContext context, {
    UserEntity? user,
    bool isSelf = false,
  }) {
    if (MediaQuery.of(context).size.height < _fullscreenBelowHeight) {
      return Navigator.of(context).push<UserEntity>(
        MaterialPageRoute<UserEntity>(
          fullscreenDialog: true,
          builder: (_) =>
              UserFormDialog(user: user, isSelf: isSelf, fullscreen: true),
        ),
      );
    }
    return showDialog<UserEntity>(
      context: context,
      barrierDismissible: false,
      builder: (_) => UserFormDialog(user: user, isSelf: isSelf),
    );
  }

  @override
  State<UserFormDialog> createState() => _UserFormDialogState();
}

class _UserFormDialogState extends State<UserFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _usernameController;
  late final TextEditingController _passwordController;
  late String _type;
  bool _obscurePassword = false;

  bool get _isEditing => widget.user != null;

  @override
  void initState() {
    super.initState();
    final user = widget.user;
    _usernameController = TextEditingController(text: user?.username ?? '');
    _passwordController = TextEditingController(text: user?.password ?? '');
    _type = user?.isAdmin == true
        ? UserEntity.adminType
        : UserEntity.viewerType;
    _obscurePassword = _isEditing;
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      UserEntity(
        id: widget.user?.id ?? '',
        username: _usernameController.text.trim(),
        password: _passwordController.text,
        type: _type,
      ),
    );
  }

  @override
  Widget build(BuildContext buildContext) {
    if (widget.fullscreen) {
      return Scaffold(
        backgroundColor: AppColors.surfaceDark,
        body: SafeArea(child: _body(scrollWholePage: true)),
      );
    }

    final media = MediaQuery.of(buildContext);
    final maxHeight = media.size.height - media.viewInsets.bottom - 24;

    return Dialog(
      backgroundColor: AppColors.surfaceDark,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.glassBorder),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 440, maxHeight: maxHeight),
        child: _body(),
      ),
    );
  }

  /// Header, form and actions; the whole page scrolls when full-screen.
  Widget _body({bool scrollWholePage = false}) {
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
          child: Row(
            children: [
              Icon(
                _type == UserEntity.adminType
                    ? Icons.admin_panel_settings_outlined
                    : Icons.person_outline_rounded,
                color: _type == UserEntity.adminType
                    ? AppColors.primaryLight
                    : AppColors.accentLight,
              ),
              const SizedBox(width: 10),
              Text(
                _isEditing ? 'Edit user' : 'New user',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),

        _FlexIf(
          flex: !scrollWholePage,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
            physics: scrollWholePage
                ? const NeverScrollableScrollPhysics()
                : null,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: _usernameController,
                    decoration: const InputDecoration(
                      labelText: 'Username',
                      prefixIcon: Icon(
                        Icons.person_outline,
                        color: AppColors.textSecondaryDark,
                      ),
                    ),
                    validator: (value) => (value ?? '').trim().isEmpty
                        ? 'Enter a username'
                        : null,
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(
                        Icons.lock_outline,
                        color: AppColors.textSecondaryDark,
                      ),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: AppColors.textSecondaryDark,
                        ),
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                      ),
                    ),
                    validator: (value) => (value ?? '').length < 6
                        ? 'Password must be at least 6 characters'
                        : null,
                  ),
                  const SizedBox(height: 20),

                  const Text(
                    'ROLE',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.0,
                      color: AppColors.textSecondaryDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment<String>(
                        value: UserEntity.viewerType,
                        label: Text('Viewer'),
                        icon: Icon(Icons.tv_rounded, size: 16),
                      ),
                      ButtonSegment<String>(
                        value: UserEntity.adminType,
                        label: Text('Admin'),
                        icon: Icon(Icons.shield_outlined, size: 16),
                      ),
                    ],
                    selected: {_type},
                    onSelectionChanged: widget.isSelf
                        ? null
                        : (selection) =>
                              setState(() => _type = selection.first),
                  ),
                  if (widget.isSelf) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'You cannot change your own role while signed in.',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textMutedDark,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text(
                  'Cancel',
                  style: TextStyle(color: AppColors.textSecondaryDark),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.check_rounded, size: 18),
                label: Text(_isEditing ? 'Save changes' : 'Create user'),
              ),
            ],
          ),
        ),
      ],
    );

    if (!scrollWholePage) return column;
    return SingleChildScrollView(child: column);
  }
}

/// `Flexible` only when the parent bounds the height.
class _FlexIf extends StatelessWidget {
  final bool flex;
  final Widget child;

  const _FlexIf({required this.flex, required this.child});

  @override
  Widget build(BuildContext context) => flex ? Flexible(child: child) : child;
}
