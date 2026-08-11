import 'package:flutter/material.dart';

import '../../../../common/app_colors.dart';
import '../../../ads/domain/entities/ad_entity.dart';
import '../../../ads/presentation/widgets/ad_network_image.dart';
import '../../../ads/presentation/widgets/ad_visuals.dart';

/// One ad in the admin lists: thumbnail/icon, content, validity, actions.
class AdRow extends StatelessWidget {
  final AdEntity ad;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool dense;

  const AdRow({
    super.key,
    required this.ad,
    this.onEdit,
    this.onDelete,
    this.dense = false,
  });

  @override
  Widget build(BuildContext buildContext) {
    final typeColor = AdVisuals.colorFor(ad.type);
    final statusColor = AdVisuals.colorForStatus(ad.status);

    return Container(
      margin: EdgeInsets.only(bottom: dense ? 8 : 10),
      padding: EdgeInsets.all(dense ? 10 : 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: ad.status == AdStatus.active
              ? AppColors.glassBorder
              : statusColor.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _leading(typeColor),
          const SizedBox(width: 12),

          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // The name is what the admin manages the ad by, so it leads;
                // the URL/message drops to a muted subtitle.
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        ad.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: dense ? 13 : 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimaryDark,
                          height: 1.3,
                        ),
                      ),
                    ),
                    if (!ad.hasName) ...[
                      const SizedBox(width: 8),
                      _unnamedBadge(),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  ad.url.isEmpty ? '(empty)' : ad.url,
                  maxLines: dense ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: dense ? 11 : 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondaryDark,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    AdTypeChip(type: ad.type, compact: true),
                    AdStatusChip(
                      status: ad.status,
                      label: AdVisuals.expiryLabel(ad),
                      compact: true,
                    ),
                    _metaText(
                      Icons.place_outlined,
                      ad.location.isEmpty ? 'No location' : ad.location,
                    ),
                    _metaText(
                      Icons.event_outlined,
                      AdVisuals.formatDate(ad.expiry),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Spacer(),
          Spacer(),
          if (onEdit != null)
            IconButton(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 18),
              color: AppColors.accentLight,
              tooltip: 'Edit this ad',
              visualDensity: VisualDensity.compact,
            ),
          if (onDelete != null)
            IconButton(
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline_rounded, size: 18),
              color: AppColors.error,
              tooltip: 'Delete this ad',
              visualDensity: VisualDensity.compact,
            ),
        ],
      ),
    );
  }

  /// Image ads preview their artwork; the other kinds show their type glyph.
  Widget _leading(Color typeColor) {
    final size = dense ? 40.0 : 52.0;
    if (ad.type == AdType.image && ad.url.startsWith('http')) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: AdNetworkImage(
          url: ad.url,
          width: size,
          height: size,
          compact: true,
        ),
      );
    }
    return _glyph(typeColor, size);
  }

  Widget _glyph(Color typeColor, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: typeColor.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: typeColor.withValues(alpha: 0.3)),
      ),
      child: Icon(
        AdVisuals.iconFor(ad.type),
        color: typeColor,
        size: size / 2.4,
      ),
    );
  }

  /// Flags documents created before the `name` field existed, so the admin can
  /// spot and label them.
  Widget _unnamedBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
      ),
      child: const Text(
        'UNNAMED',
        style: TextStyle(
          fontSize: 8,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.6,
          color: AppColors.warning,
        ),
      ),
    );
  }

  Widget _metaText(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 11, color: AppColors.textMutedDark),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(
            fontSize: 10,
            color: AppColors.textMutedDark,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
