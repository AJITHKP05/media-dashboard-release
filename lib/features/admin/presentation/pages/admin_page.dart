import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../common/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../ads/domain/entities/ad_entity.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../dashboard/presentation/pages/dashboard_page.dart';
import '../cubit/admin_ads_cubit.dart';
import '../cubit/admin_ads_state.dart';
import '../cubit/admin_users_cubit.dart';
import '../cubit/admin_users_state.dart';
import '../widgets/admin_ads_tab.dart';
import '../widgets/admin_overview_tab.dart';
import '../widgets/admin_users_tab.dart';

/// Console shown instead of the dashboard when the signed-in user's `type` is
/// `admin`: ad validity overview, ad CRUD and user CRUD.
class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  late final AdminAdsCubit _adsCubit;
  late final AdminUsersCubit _usersCubit;
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    _adsCubit = sl<AdminAdsCubit>()..load();
    _usersCubit = sl<AdminUsersCubit>()..load();
  }

  @override
  void dispose() {
    _adsCubit.close();
    _usersCubit.close();
    super.dispose();
  }

  void _drillDownToAds(AdStatus? status) {
    _adsCubit
      ..clearFilters()
      ..setStatusFilter(status);
    setState(() => _tabIndex = 1);
  }

  @override
  Widget build(BuildContext buildContext) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AdminAdsCubit>.value(value: _adsCubit),
        BlocProvider<AdminUsersCubit>.value(value: _usersCubit),
      ],
      child: Scaffold(
        // The console is a fixed-height layout; letting the soft keyboard
        // resize it crushes the header and rail behind any open dialog.
        resizeToAvoidBottomInset: false,
        body: Stack(
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.backgroundDark,
                    Color(0xFF0F172A),
                    Color(0xFF020617),
                  ],
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  _header(context),
                  _noticeBars(),
                  Expanded(
                    child: Row(
                      children: [
                        _navRail(),
                        const VerticalDivider(
                          width: 1,
                          color: AppColors.glassBorder,
                        ),
                        Expanded(child: _tabBody()),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabBody() {
    return switch (_tabIndex) {
      1 => const AdminAdsTab(),
      2 => const AdminUsersTab(),
      _ => AdminOverviewTab(onDrillDown: _drillDownToAds),
    };
  }

  Widget _header(BuildContext context) {
    final user = context.watch<AuthCubit>().currentUser;
    // Below this the labelled button no longer fits beside the identity block.
    // A landscape phone is ~800dp and does fit it; the portrait pass at ~360dp
    // is the case this guards against.
    final isNarrow = MediaQuery.of(context).size.width < 620;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isNarrow ? 12 : 24,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: AppColors.glassBorder.withValues(alpha: 0.6),
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.3),
              ),
            ),
            child: const Icon(
              Icons.admin_panel_settings_outlined,
              color: AppColors.primaryLight,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          // Expanded + ellipsis: the header must survive a narrow frame (the
          // portrait layout pass before the landscape lock takes effect).
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ADMIN CONSOLE',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 1.0,
                  ),
                ),
                Text(
                  user == null
                      ? 'Manage ads and accounts'
                      : 'Signed in as ${user.username} · ${user.roleLabel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondaryDark,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          _previewAction(context, compact: isNarrow),
          const SizedBox(width: 4),
          IconButton(
            onPressed: () {
              _adsCubit.load(forceRefresh: true);
              _usersCubit.load(forceRefresh: true);
            },
            icon: const Icon(
              Icons.refresh_rounded,
              color: AppColors.textSecondaryDark,
            ),
            tooltip: 'Force a Firestore refresh now',
          ),
          IconButton(
            onPressed: () => context.read<AuthCubit>().logout(),
            icon: const Icon(Icons.logout_rounded, color: AppColors.error),
            tooltip: 'Logout',
          ),
        ],
      ),
    );
  }

  /// Full labelled button when there is room, icon-only when there is not.
  Widget _previewAction(BuildContext context, {required bool compact}) {
    void open() => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const DashboardPage(isPreview: true),
      ),
    );

    if (compact) {
      return IconButton(
        onPressed: open,
        icon: const Icon(Icons.tv_rounded, color: AppColors.accentLight),
        tooltip: 'Preview dashboard',
      );
    }
    return OutlinedButton.icon(
      onPressed: open,
      icon: const Icon(Icons.tv_rounded, size: 16),
      label: const Text('Preview dashboard'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.accentLight,
        side: BorderSide(color: AppColors.accent.withValues(alpha: 0.4)),
      ),
    );
  }

  /// Surfaces write failures and local-only saves without stealing focus.
  Widget _noticeBars() {
    return Column(
      children: [
        BlocBuilder<AdminAdsCubit, AdminAdsState>(
          buildWhen: (previous, current) =>
              previous.notice != current.notice ||
              previous.error != current.error,
          builder: (context, state) => _banner(
            message: state.error ?? state.notice,
            isError: state.error != null,
            onDismiss: context.read<AdminAdsCubit>().dismissNotice,
          ),
        ),
        BlocBuilder<AdminUsersCubit, AdminUsersState>(
          buildWhen: (previous, current) =>
              previous.notice != current.notice ||
              previous.error != current.error,
          builder: (context, state) => _banner(
            message: state.error ?? state.notice,
            isError: state.error != null,
            onDismiss: context.read<AdminUsersCubit>().dismissNotice,
          ),
        ),
      ],
    );
  }

  Widget _banner({
    required String? message,
    required bool isError,
    required VoidCallback onDismiss,
  }) {
    if (message == null) return const SizedBox.shrink();
    final color = isError ? AppColors.error : AppColors.warning;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(24, 12, 24, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error_outline_rounded : Icons.info_outline_rounded,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textPrimaryDark,
              ),
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            icon: const Icon(Icons.close_rounded, size: 14),
            color: AppColors.textSecondaryDark,
            visualDensity: VisualDensity.compact,
            tooltip: 'Dismiss',
          ),
        ],
      ),
    );
  }

  Widget _navRail() {
    return BlocBuilder<AdminAdsCubit, AdminAdsState>(
      builder: (context, state) {
        final expiringCount = state.expiringSoon.length;
        return NavigationRail(
          backgroundColor: Colors.transparent,
          selectedIndex: _tabIndex,
          onDestinationSelected: (index) => setState(() => _tabIndex = index),
          labelType: NavigationRailLabelType.all,
          selectedIconTheme: const IconThemeData(
            color: AppColors.primaryLight,
            size: 22,
          ),
          unselectedIconTheme: const IconThemeData(
            color: AppColors.textSecondaryDark,
            size: 22,
          ),
          selectedLabelTextStyle: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.primaryLight,
          ),
          unselectedLabelTextStyle: const TextStyle(
            fontSize: 11,
            color: AppColors.textSecondaryDark,
          ),
          destinations: [
            const NavigationRailDestination(
              icon: Icon(Icons.insights_outlined),
              selectedIcon: Icon(Icons.insights_rounded),
              label: Text('Overview'),
            ),
            NavigationRailDestination(
              icon: Badge(
                isLabelVisible: expiringCount > 0,
                label: Text('$expiringCount'),
                backgroundColor: AppColors.warning,
                child: const Icon(Icons.campaign_outlined),
              ),
              selectedIcon: Badge(
                isLabelVisible: expiringCount > 0,
                label: Text('$expiringCount'),
                backgroundColor: AppColors.warning,
                child: const Icon(Icons.campaign_rounded),
              ),
              label: const Text('Ads'),
            ),
            const NavigationRailDestination(
              icon: Icon(Icons.group_outlined),
              selectedIcon: Icon(Icons.group_rounded),
              label: Text('Users'),
            ),
          ],
        );
      },
    );
  }
}
