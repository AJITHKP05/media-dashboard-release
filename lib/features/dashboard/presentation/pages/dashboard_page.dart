import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../common/app_colors.dart';
import '../../../../core/components/glass_container.dart';
import '../../../../core/di/injection.dart';
import '../../../ads/domain/repositories/ads_repository.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../cubit/dashboard_cubit.dart';
import '../cubit/dashboard_state.dart';
import '../widgets/ad_ticker_widget.dart';
import '../widgets/image_slider_widget.dart';
import '../widgets/location_widget.dart';
import '../widgets/video_player_widget.dart';

/// The viewer-facing screen. Ads arrive already shuffled from
/// [DashboardCubit] so repeat viewers do not see the same rotation.
class DashboardPage extends StatefulWidget {
  /// True when an admin opened this from the console, which swaps the logout
  /// action for a back action.
  final bool isPreview;

  const DashboardPage({super.key, this.isPreview = false});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late final DashboardCubit _dashboardCubit;

  @override
  void initState() {
    super.initState();
    _dashboardCubit = sl<DashboardCubit>();
    _dashboardCubit.loadDashboard();
  }

  @override
  void dispose() {
    _dashboardCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext buildContext) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          // Base Cinematic Dark Background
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
            child: BlocProvider<DashboardCubit>.value(
              value: _dashboardCubit,
              child: BlocBuilder<DashboardCubit, DashboardState>(
                builder: (context, state) {
                  if (state is DashboardLoading || state is DashboardInitial) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.accent),
                    );
                  }
                  if (state is DashboardError) {
                    return _errorView(state.message);
                  }
                  if (state is DashboardLoaded) {
                    return _loadedView(context, state);
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorView(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: AppColors.error, size: 64),
            const SizedBox(height: 16),
            Text(
              'Could not load ads: $message',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () =>
                  _dashboardCubit.loadDashboard(forceRefresh: true),
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _loadedView(BuildContext context, DashboardLoaded state) {
    // Location, expiry, type labels and skip controls are operator detail —
    // viewers get just the media.
    final isAdmin = context.read<AuthCubit>().currentUser?.isAdmin == true;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _topBar(context, state),
          if (state.syncWarning != null) ...[
            const SizedBox(height: 10),
            _offlineBanner(),
          ],
          const SizedBox(height: 16),

          // Split media panel: video ads left, image ads right
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 5,
                  child: VideoPlayerWidget(
                    ads: state.videoAds,
                    isAdmin: isAdmin,
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  flex: 3,
                  child: GlassContainer(
                    padding: const EdgeInsets.all(16.0),
                    borderColor: AppColors.glassBorder,
                    child: ImageSliderWidget(
                      ads: state.imageAds,
                      isAdmin: isAdmin,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Text ads scroll along the bottom
          AdTickerWidget(ads: state.textAds),
        ],
      ),
    );
  }

  Widget _topBar(BuildContext context, DashboardLoaded state) {
    final user = context.read<AuthCubit>().currentUser;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Branding + signed-in identity
        Row(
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
                Icons.connected_tv,
                color: AppColors.primaryLight,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'SMART DASHBOARD',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 1.0,
                  ),
                ),
                Text(
                  user == null
                      ? '${state.ads.length} active ads'
                      : '${user.username} · ${user.roleLabel} · '
                            '${state.ads.length} active ads',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondaryDark,
                  ),
                ),
              ],
            ),
          ],
        ),

        // Live location + actions
        Row(
          children: [
            _syncBadge(state),
            const SizedBox(width: 12),
            LocationWidget(locationText: state.locationText),
            const SizedBox(width: 12),
            // IconButton(
            //   onPressed: _dashboardCubit.reshuffle,
            //   icon: const Icon(
            //     Icons.shuffle_rounded,
            //     color: AppColors.textSecondaryDark,
            //   ),
            //   tooltip: 'Reshuffle ads',
            // ),
            IconButton(
              onPressed: () =>
                  _dashboardCubit.loadDashboard(forceRefresh: true),
              icon: const Icon(
                Icons.refresh,
                color: AppColors.textSecondaryDark,
              ),
              tooltip: 'Force a Firestore refresh now',
            ),
            if (widget.isPreview)
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(
                  Icons.close_rounded,
                  color: AppColors.textSecondaryDark,
                ),
                tooltip: 'Close preview',
              )
            else
              IconButton(
                onPressed: () => context.read<AuthCubit>().logout(),
                icon: const Icon(Icons.logout_rounded, color: AppColors.error),
                tooltip: 'Logout',
              ),
          ],
        ),
      ],
    );
  }

  /// Tells the viewer whether this screen is live from Firestore or cached, and
  /// when the daily sync last ran.
  Widget _syncBadge(DashboardLoaded state) {
    final (label, color, icon) = switch (state.source) {
      AdsSource.remote => (
        'Synced',
        AppColors.success,
        Icons.cloud_done_outlined,
      ),
      AdsSource.cache => (
        'Cached',
        AppColors.accentLight,
        Icons.sd_storage_outlined,
      ),
      AdsSource.seed => (
        'Demo data',
        AppColors.warning,
        Icons.science_outlined,
      ),
    };
    final stamp = state.lastSyncedAt == null
        ? 'never synced'
        : DateFormat('dd MMM, HH:mm').format(state.lastSyncedAt!);

    return Tooltip(
      message:
          'Last Data sync: $stamp\n'
          'Data is read once a day; everything else comes from local storage.',
      child: GlassContainer(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        borderRadius: 20,
        borderColor: color.withValues(alpha: 0.35),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _offlineBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.wifi_off_rounded,
            size: 16,
            color: AppColors.warning,
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Serving ads from local storage — the Firestore refresh failed.',
              style: TextStyle(fontSize: 12, color: AppColors.textPrimaryDark),
            ),
          ),
        ],
      ),
    );
  }
}
