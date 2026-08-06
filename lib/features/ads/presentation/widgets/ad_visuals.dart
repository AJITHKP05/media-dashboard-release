import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../common/app_colors.dart';
import '../../domain/entities/ad_entity.dart';

/// Shared presentation vocabulary for ads, so the dashboard and the admin
/// console label and colour things identically.
class AdVisuals {
  const AdVisuals._();

  static final DateFormat _dateFormat = DateFormat('dd MMM yyyy');

  static IconData iconFor(AdType type) => switch (type) {
    AdType.video => Icons.play_circle_outline_rounded,
    AdType.image => Icons.image_outlined,
    AdType.text => Icons.campaign_outlined,
  };

  static Color colorFor(AdType type) => switch (type) {
    AdType.video => AppColors.primaryLight,
    AdType.image => AppColors.accentLight,
    AdType.text => AppColors.warning,
  };

  static Color colorForStatus(AdStatus status) => switch (status) {
    AdStatus.active => AppColors.success,
    AdStatus.expiringSoon => AppColors.warning,
    AdStatus.expired => AppColors.error,
  };

  static IconData iconForStatus(AdStatus status) => switch (status) {
    AdStatus.active => Icons.check_circle_outline_rounded,
    AdStatus.expiringSoon => Icons.hourglass_bottom_rounded,
    AdStatus.expired => Icons.block_rounded,
  };

  static String formatDate(DateTime? date) =>
      date == null ? 'No expiry' : _dateFormat.format(date);

  /// Human phrasing of how much life an ad has left.
  static String expiryLabel(AdEntity ad) {
    if (ad.expiry == null) return 'Never expires';
    final days = ad.daysUntilExpiry!;
    if (days < 0) {
      final ago = -days;
      return ago == 1 ? 'Expired yesterday' : 'Expired $ago days ago';
    }
    if (days == 0) return 'Expires today';
    if (days == 1) return 'Expires tomorrow';
    return 'Expires in $days days';
  }
}

/// Small pill showing an ad's validity, used across both UIs.
class AdStatusChip extends StatelessWidget {
  final AdStatus status;
  final String? label;
  final bool compact;

  const AdStatusChip({
    super.key,
    required this.status,
    this.label,
    this.compact = false,
  });

  @override
  Widget build(BuildContext buildContext) {
    final color = AdVisuals.colorForStatus(status);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            AdVisuals.iconForStatus(status),
            size: compact ? 11 : 13,
            color: color,
          ),
          const SizedBox(width: 5),
          Text(
            label ?? status.label,
            style: TextStyle(
              fontSize: compact ? 10 : 11,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Small pill showing an ad's content kind.
class AdTypeChip extends StatelessWidget {
  final AdType type;
  final bool compact;

  const AdTypeChip({super.key, required this.type, this.compact = false});

  @override
  Widget build(BuildContext buildContext) {
    final color = AdVisuals.colorFor(type);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(AdVisuals.iconFor(type), size: compact ? 11 : 13, color: color),
          const SizedBox(width: 5),
          Text(
            type.label.toUpperCase(),
            style: TextStyle(
              fontSize: compact ? 9 : 10,
              fontWeight: FontWeight.w900,
              color: color,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}

/// `📍 location` pill used on ad cards and media overlays.
class AdLocationChip extends StatelessWidget {
  final String location;
  final bool compact;

  const AdLocationChip({
    super.key,
    required this.location,
    this.compact = false,
  });

  @override
  Widget build(BuildContext buildContext) {
    if (location.trim().isEmpty) return const SizedBox.shrink();
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.place_outlined,
            size: compact ? 11 : 13,
            color: AppColors.accentLight,
          ),
          const SizedBox(width: 4),
          // A width cap rather than Flexible: this chip is also placed inside
          // Wrap (image overlay, ad rows), which hands children *unbounded*
          // width — and a flex child under unbounded constraints asserts.
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 200),
            child: Text(
              location,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: compact ? 10 : 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimaryDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Recognises YouTube links so the right playback engine is picked.
bool isYoutubeUrl(String url) {
  final lower = url.trim().toLowerCase();
  return lower.contains('youtube.com') || lower.contains('youtu.be');
}
