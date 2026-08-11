import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../common/app_colors.dart';
import '../../../../core/components/glass_container.dart';
import '../../../ads/domain/entities/ad_entity.dart';
import '../../../ads/domain/repositories/ads_repository.dart';
import '../cubit/admin_ads_cubit.dart';
import '../cubit/admin_ads_state.dart';
import '../cubit/admin_users_cubit.dart';
import '../cubit/admin_users_state.dart';
import 'ad_form_dialog.dart';
import 'ad_row.dart';
import 'stat_tile.dart';

/// Validity dashboard: counts by status and type, plus the expiring-soon queue
/// the admin is meant to act on.
class AdminOverviewTab extends StatelessWidget {
  /// Jumps the shell to the ads tab with a status filter applied.
  final void Function(AdStatus? status) onDrillDown;

  const AdminOverviewTab({super.key, required this.onDrillDown});

  @override
  Widget build(BuildContext buildContext) {
    return BlocBuilder<AdminAdsCubit, AdminAdsState>(
      builder: (context, state) {
        if (state.isLoading && state.ads.isEmpty) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.accent),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            _syncRow(context, state),
            const SizedBox(height: 20),
            _statusStats(state),
            const SizedBox(height: 14),
            _typeStats(context, state),
            const SizedBox(height: 24),
            _expiringSoonPanel(context, state),
            const SizedBox(height: 20),
            if (state.expired.isNotEmpty) _expiredPanel(context, state),
          ],
        );
      },
    );
  }

  Widget _syncRow(BuildContext context, AdminAdsState state) {
    final (sourceLabel, sourceColor) = switch (state.source) {
      AdsSource.remote => ('Live from Firestore', AppColors.success),
      AdsSource.cache => ('Local Hive cache', AppColors.accentLight),
      AdsSource.seed => ('Bundled demo data', AppColors.warning),
    };
    final stamp = state.lastSyncedAt == null
        ? 'never'
        : DateFormat('dd MMM yyyy, HH:mm').format(state.lastSyncedAt!);

    return GlassContainer(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(Icons.sync_rounded, color: sourceColor, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sourceLabel,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: sourceColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Last Firestore read: $stamp · reads happen once a day, '
                  'everything else is served from local storage.',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondaryDark,
                  ),
                ),
              ],
            ),
          ),
          OutlinedButton.icon(
            onPressed: () {
              context.read<AdminAdsCubit>().load(forceRefresh: true);
              context.read<AdminUsersCubit>().load(forceRefresh: true);
            },
            icon: const Icon(Icons.cloud_download_outlined, size: 16),
            label: const Text('Sync now'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.accentLight,
              side: BorderSide(color: AppColors.accent.withValues(alpha: 0.4)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusStats(AdminAdsState state) {
    return _statGrid([
      StatTile(
        label: 'Total ads',
        value: '${state.ads.length}',
        icon: Icons.dashboard_customize_outlined,
        color: AppColors.primaryLight,
        caption: 'In the ads collection',
        onTap: () => onDrillDown(null),
      ),
      StatTile(
        label: 'Active',
        value: '${state.active.length}',
        icon: Icons.check_circle_outline_rounded,
        color: AppColors.success,
        caption: 'Playing on dashboards',
        onTap: () => onDrillDown(AdStatus.active),
      ),
      StatTile(
        label: 'Expiring soon',
        value: '${state.expiringSoon.length}',
        icon: Icons.hourglass_bottom_rounded,
        color: AppColors.warning,
        caption: 'Within ${AdEntity.expiringSoonWindowDays} days',
        onTap: () => onDrillDown(AdStatus.expiringSoon),
      ),
      StatTile(
        label: 'Expired',
        value: '${state.expired.length}',
        icon: Icons.block_rounded,
        color: AppColors.error,
        caption: 'Hidden from dashboards',
        onTap: () => onDrillDown(AdStatus.expired),
      ),
    ]);
  }

  Widget _typeStats(BuildContext context, AdminAdsState state) {
    return BlocBuilder<AdminUsersCubit, AdminUsersState>(
      builder: (context, usersState) {
        return _statGrid([
          for (final type in AdType.values)
            StatTile(
              label: '${type.label} ads',
              value: '${state.countOfType(type)}',
              icon: switch (type) {
                AdType.video => Icons.play_circle_outline_rounded,
                AdType.image => Icons.image_outlined,
                AdType.text => Icons.campaign_outlined,
              },
              color: switch (type) {
                AdType.video => AppColors.primaryLight,
                AdType.image => AppColors.accentLight,
                AdType.text => AppColors.warning,
              },
            ),
          StatTile(
            label: 'Accounts',
            value: '${usersState.users.length}',
            icon: Icons.group_outlined,
            color: AppColors.primary,
            caption:
                '${usersState.adminCount} admin · '
                '${usersState.viewerCount} viewer',
          ),
        ]);
      },
    );
  }

  /// Lays the metric tiles out in a grid that reflows instead of crushing them:
  /// four across on a wide console, two on a landscape phone, one in portrait.
  Widget _statGrid(List<Widget> tiles) {
    const gap = 14.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 560 ? 4 : (width >= 300 ? 2 : 1);
        final itemWidth = (width - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final tile in tiles) SizedBox(width: itemWidth, child: tile),
          ],
        );
      },
    );
  }

  Widget _expiringSoonPanel(BuildContext context, AdminAdsState state) {
    final expiring = state.expiringSoon;
    return GlassContainer(
      padding: const EdgeInsets.all(18),
      borderColor: AppColors.warning.withValues(alpha: 0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.hourglass_bottom_rounded,
                color: AppColors.warning,
                size: 18,
              ),
              const SizedBox(width: 10),
              const Text(
                'Expiring soon',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimaryDark,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'next ${AdEntity.expiringSoonWindowDays} days',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textMutedDark,
                ),
              ),
              const Spacer(),
              if (expiring.isNotEmpty)
                TextButton.icon(
                  onPressed: () => onDrillDown(AdStatus.expiringSoon),
                  icon: const Icon(Icons.list_alt_rounded, size: 16),
                  label: const Text('Manage all'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.accentLight,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (expiring.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Icon(
                    Icons.verified_outlined,
                    color: AppColors.success,
                    size: 16,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Nothing expires in the next week.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondaryDark,
                    ),
                  ),
                ],
              ),
            )
          else
            for (final ad in expiring)
              AdRow(ad: ad, dense: true, onEdit: () => _edit(context, ad)),
        ],
      ),
    );
  }

  Widget _expiredPanel(BuildContext context, AdminAdsState state) {
    return GlassContainer(
      padding: const EdgeInsets.all(18),
      borderColor: AppColors.error.withValues(alpha: 0.25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.block_rounded, color: AppColors.error, size: 18),
              const SizedBox(width: 10),
              const Text(
                'Already expired',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimaryDark,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => onDrillDown(AdStatus.expired),
                icon: const Icon(Icons.list_alt_rounded, size: 16),
                label: const Text('Manage all'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.accentLight,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'These are kept in Firestore but never reach a dashboard. '
            'Extend the expiry to bring one back.',
            style: TextStyle(fontSize: 11, color: AppColors.textMutedDark),
          ),
          const SizedBox(height: 12),
          for (final ad in state.expired.take(4))
            AdRow(ad: ad, dense: true, onEdit: () => _edit(context, ad)),
          if (state.expired.length > 4)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '+${state.expired.length - 4} more',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textMutedDark,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _edit(BuildContext context, AdEntity ad) async {
    final cubit = context.read<AdminAdsCubit>();
    final edited = await AdFormDialog.show(context, ad: ad);
    if (edited != null) await cubit.saveAd(edited);
  }
}
