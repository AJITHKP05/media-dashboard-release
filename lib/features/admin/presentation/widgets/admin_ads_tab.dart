import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../common/app_colors.dart';
import '../../../ads/domain/entities/ad_entity.dart';
import '../../../ads/presentation/widgets/ad_visuals.dart';
import '../cubit/admin_ads_cubit.dart';
import '../cubit/admin_ads_state.dart';
import 'ad_form_dialog.dart';
import 'ad_row.dart';

/// Full CRUD list over the `ads` collection with type/status/text filters.
class AdminAdsTab extends StatefulWidget {
  const AdminAdsTab({super.key});

  @override
  State<AdminAdsTab> createState() => _AdminAdsTabState();
}

class _AdminAdsTabState extends State<AdminAdsTab> {
  final _searchController = TextEditingController();

  /// null = follow the screen-size default; set once the admin toggles it.
  bool? _filtersExpanded;

  @override
  void initState() {
    super.initState();
    // Keep the field in step when the shell pre-applies a filter.
    _searchController.text = context.read<AdminAdsCubit>().state.query;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext buildContext) {
    return BlocBuilder<AdminAdsCubit, AdminAdsState>(
      builder: (context, state) {
        final ads = state.filteredAds;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _toolbar(context, state),
            const Divider(height: 1, color: AppColors.glassBorder),
            Flexible(
              flex: 1,
              child: state.isLoading && state.ads.isEmpty
                  ? const Center(
                      child: CircularProgressIndicator(color: AppColors.accent),
                    )
                  : ads.isEmpty
                  ? _emptyState(context, state)
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                      itemCount: ads.length,
                      itemBuilder: (context, index) => AdRow(
                        ad: ads[index],
                        onEdit: () => _edit(context, ads[index]),
                        onDelete: () => _confirmDelete(context, ads[index]),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _toolbar(BuildContext context, AdminAdsState state) {
    final cubit = context.read<AdminAdsCubit>();
    // Short screens start collapsed — the two chip rows cost ~150px, which is
    // most of the list on a landscape phone. An explicit toggle wins over the
    // default once the admin has expressed a preference.
    final expanded =
        _filtersExpanded ?? MediaQuery.of(context).size.height >= 560;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: TextField(
                    controller: _searchController,
                    onChanged: cubit.setQuery,
                    style: const TextStyle(fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'Search ads',
                      isDense: true,
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        size: 18,
                        color: AppColors.textSecondaryDark,
                      ),
                      suffixIcon: state.query.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 16),
                              color: AppColors.textSecondaryDark,
                              onPressed: () {
                                _searchController.clear();
                                cubit.setQuery('');
                              },
                            ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),

              Text(
                '${state.filteredAds.length}/${state.ads.length}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondaryDark,
                ),
              ),
              const SizedBox(width: 4),

              // Badged so active filters stay obvious while collapsed.
              Badge(
                isLabelVisible: state.hasFilters,
                backgroundColor: AppColors.warning,
                smallSize: 8,
                child: IconButton(
                  onPressed: () => setState(() => _filtersExpanded = !expanded),
                  icon: Icon(
                    expanded
                        ? Icons.filter_alt_off_outlined
                        : Icons.filter_alt_outlined,
                  ),
                  color: state.hasFilters
                      ? AppColors.warning
                      : AppColors.textSecondaryDark,
                  tooltip: expanded ? 'Hide filters' : 'Show filters',
                  visualDensity: VisualDensity.compact,
                ),
              ),
              const SizedBox(width: 4),
              ElevatedButton.icon(
                onPressed: () => _edit(context, null),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('New ad'),
              ),
            ],
          ),

          if (expanded) ...[
            const SizedBox(height: 12),
            // NOTE: no Spacer/Expanded in here — Wrap cannot accept flex
            // children and throws "Incorrect use of ParentDataWidget".
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _filterLabel('TYPE'),
                _chip(
                  label: 'All',
                  selected: state.typeFilter == null,
                  onTap: () => cubit.setTypeFilter(null),
                ),
                for (final type in AdType.values)
                  _chip(
                    label: type.label,
                    icon: AdVisuals.iconFor(type),
                    color: AdVisuals.colorFor(type),
                    selected: state.typeFilter == type,
                    onTap: () => cubit.setTypeFilter(
                      state.typeFilter == type ? null : type,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _filterLabel('VALIDITY'),
                _chip(
                  label: 'All',
                  selected: state.statusFilter == null,
                  onTap: () => cubit.setStatusFilter(null),
                ),
                for (final status in AdStatus.values)
                  _chip(
                    label: status.label,
                    icon: AdVisuals.iconForStatus(status),
                    color: AdVisuals.colorForStatus(status),
                    selected: state.statusFilter == status,
                    onTap: () => cubit.setStatusFilter(
                      state.statusFilter == status ? null : status,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _filterLabel(String text) => Text(
    text,
    style: const TextStyle(
      fontSize: 9,
      fontWeight: FontWeight.w900,
      letterSpacing: 1.0,
      color: AppColors.textMutedDark,
    ),
  );

  Widget _chip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    IconData? icon,
    Color? color,
  }) {
    final accent = color ?? AppColors.primaryLight;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: 0.18)
              : Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? accent.withValues(alpha: 0.6)
                : AppColors.glassBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 12,
                color: selected ? accent : AppColors.textSecondaryDark,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: selected ? accent : AppColors.textSecondaryDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState(BuildContext context, AdminAdsState state) {
    final cubit = context.read<AdminAdsCubit>();
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.inbox_outlined,
            size: 56,
            color: AppColors.textMutedDark,
          ),
          const SizedBox(height: 14),
          Text(
            state.hasFilters
                ? 'No ads match the current filters.'
                : 'No ads yet — create the first one.',
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondaryDark,
            ),
          ),
          const SizedBox(height: 18),
          if (state.hasFilters)
            OutlinedButton.icon(
              onPressed: () {
                _searchController.clear();
                cubit.clearFilters();
              },
              icon: const Icon(Icons.filter_alt_off_outlined, size: 16),
              label: const Text('Clear filters'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.accentLight,
                side: BorderSide(
                  color: AppColors.accent.withValues(alpha: 0.4),
                ),
              ),
            )
          else
            ElevatedButton.icon(
              onPressed: () => _edit(context, null),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('New ad'),
            ),
        ],
      ),
    );
  }

  Future<void> _edit(BuildContext context, AdEntity? ad) async {
    final cubit = context.read<AdminAdsCubit>();
    final edited = await AdFormDialog.show(context, ad: ad);
    if (edited != null) await cubit.saveAd(edited);
  }

  Future<void> _confirmDelete(BuildContext context, AdEntity ad) async {
    final cubit = context.read<AdminAdsCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.glassBorder),
        ),
        title: const Text('Delete this ad?'),
        content: Text(
          '${ad.displayName}\n\n${ad.type.label} ad · ${ad.location}\n${ad.url}',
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
    if (confirmed == true) await cubit.deleteAd(ad.id);
  }
}
