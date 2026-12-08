import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/widgets/animated_icon_system.dart';

class BrandHeader extends StatelessWidget {
  final VoidCallback? onSearchTap;
  final VoidCallback? onSettingsTap;
  final VoidCallback? onConverterTap;

  const BrandHeader({
    super.key,
    this.onSearchTap,
    this.onSettingsTap,
    this.onConverterTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 14, bottom: 18, left: 16, right: 16),
      decoration: BoxDecoration(
        color: AppColors.primaryNavy,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border(
          bottom: BorderSide(
            color: AppColors.goldAccent.withOpacity(0.25),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          // Animated Engineering Emblem Logo
          AnimatedFeatureIcon(
            icon: Icons.square_foot_rounded,
            color: AppColors.goldAccent,
            size: 26,
            animateFloat: true,
            animatePulse: true,
            containerDecoration: BoxDecoration(
              color: AppColors.secondaryNavy,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.goldAccent, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: AppColors.goldAccent.withOpacity(0.25),
                  blurRadius: 10,
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),

          // Brand Title & Tagline with Animated Status Indicator
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        AppConstants.appName,
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppColors.goldAccent,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Container(
                    //   padding: const EdgeInsets.symmetric(
                    //     horizontal: 7,
                    //     vertical: 3,
                    //   ),
                    //   decoration: BoxDecoration(
                    //     color: AppColors.goldAccent.withOpacity(0.18),
                    //     borderRadius: BorderRadius.circular(12),
                    //     border: Border.all(
                    //       color: AppColors.goldAccent.withOpacity(0.4),
                    //     ),
                    //   ),
                    //   child: const Row(
                    //     mainAxisSize: MainAxisSize.min,
                    //     children: [
                    //
                    //     ],
                    //   ),
                    // ),
                  ],
                ),
                const SizedBox(height: 2),
                const Text(
                  AppConstants.appTagline,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white70,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          // Interactive Action Buttons
          InteractiveIconButton(
            icon: Icons.transform_rounded,
            color: AppColors.goldAccent,
            size: 22,
            onPressed: onConverterTap,
            tooltip: 'محوّل الملفات',
          ),
          const SizedBox(width: 4),
          InteractiveIconButton(
            icon: Icons.search_rounded,
            color: Colors.white,
            size: 22,
            onPressed: onSearchTap,
            tooltip: 'بحث في الحاسبات',
          ),
          const SizedBox(width: 4),
          InteractiveIconButton(
            icon: Icons.settings_outlined,
            color: AppColors.goldAccent,
            size: 22,
            onPressed: onSettingsTap,
            tooltip: 'الإعدادات',
          ),
        ],
      ),
    );
  }
}
