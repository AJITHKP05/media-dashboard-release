import 'package:flutter/material.dart';
import '../../../../common/app_colors.dart';
import '../../../../core/components/glass_container.dart';

class LocationWidget extends StatelessWidget {
  final String locationText;

  const LocationWidget({super.key, required this.locationText});

  @override
  Widget build(BuildContext buildContext) {
    return GlassContainer(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      borderRadius: 20,
      borderColor: AppColors.accent.withValues(alpha: 0.3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Glowing green/cyan GPS active indicator dot
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.success,
              boxShadow: [
                BoxShadow(
                  color: AppColors.success,
                  blurRadius: 6,
                  spreadRadius: 2,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(
            Icons.location_on_outlined,
            size: 16,
            color: AppColors.accentLight,
          ),
          const SizedBox(width: 6),
          Text(
            locationText,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimaryDark,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}
