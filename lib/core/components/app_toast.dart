import 'dart:async';

import 'package:flutter/material.dart';

import '../../common/app_colors.dart';

enum ToastKind { success, error, info }

/// Lightweight toast rendered in the **root** overlay.
///
/// A `SnackBar` would be painted behind the modal barrier of the ad/user
/// dialogs, so upload feedback has to sit in the overlay above them instead.
class AppToast {
  const AppToast._();

  static OverlayEntry? _entry;
  static Timer? _timer;

  static void success(BuildContext context, String message) =>
      show(context, message, kind: ToastKind.success);

  static void error(BuildContext context, String message) => show(
    context,
    message,
    kind: ToastKind.error,
    duration: const Duration(seconds: 5),
  );

  static void info(BuildContext context, String message) =>
      show(context, message, kind: ToastKind.info);

  static void show(
    BuildContext context,
    String message, {
    ToastKind kind = ToastKind.info,
    Duration duration = const Duration(seconds: 3),
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    dismiss();
    final entry = OverlayEntry(
      builder: (_) => _ToastView(message: message, kind: kind),
    );
    _entry = entry;
    overlay.insert(entry);
    _timer = Timer(duration, dismiss);
  }

  static void dismiss() {
    _timer?.cancel();
    _timer = null;
    final entry = _entry;
    _entry = null;
    if (entry != null && entry.mounted) entry.remove();
  }
}

class _ToastView extends StatefulWidget {
  final String message;
  final ToastKind kind;

  const _ToastView({required this.message, required this.kind});

  @override
  State<_ToastView> createState() => _ToastViewState();
}

class _ToastViewState extends State<_ToastView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  (Color, IconData) get _style => switch (widget.kind) {
    ToastKind.success => (
      AppColors.success,
      Icons.check_circle_outline_rounded,
    ),
    ToastKind.error => (AppColors.error, Icons.error_outline_rounded),
    ToastKind.info => (AppColors.accentLight, Icons.info_outline_rounded),
  };

  @override
  Widget build(BuildContext buildContext) {
    final (color, icon) = _style;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 32,
      child: SafeArea(
        child: IgnorePointer(
          child: FadeTransition(
            opacity: _controller,
            child: SlideTransition(
              position:
                  Tween<Offset>(
                    begin: const Offset(0, 0.35),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(
                      parent: _controller,
                      curve: Curves.easeOutCubic,
                    ),
                  ),
              child: Center(
                child: Material(
                  color: Colors.transparent,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 24),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF111827).withValues(alpha: 0.97),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: color.withValues(alpha: 0.5)),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x66000000),
                            blurRadius: 24,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icon, size: 18, color: color),
                          const SizedBox(width: 12),
                          Flexible(
                            child: Text(
                              widget.message,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimaryDark,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
