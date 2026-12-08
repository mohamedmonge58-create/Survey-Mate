import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/animated_icon_system.dart';
import '../../../categories/domain/entities/tool_entity.dart';

class QuickAccessCard extends StatelessWidget {
  final ToolEntity featuredTool;
  final VoidCallback onTap;

  const QuickAccessCard({
    super.key,
    required this.featuredTool,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCardNavy : AppColors.whiteCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.goldAccent, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppColors.goldAccent.withOpacity(0.14),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          splashColor: AppColors.goldAccent.withOpacity(0.15),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                AnimatedFeatureIcon(
                  icon: featuredTool.icon,
                  color: AppColors.goldAccent,
                  size: 28,
                  animateFloat: true,
                  animatePulse: true,
                  containerDecoration: BoxDecoration(
                    color: AppColors.primaryNavy,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.goldAccent, width: 1.2),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.goldAccent.withOpacity(0.2),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.goldAccent.withOpacity(0.18),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'وصول سريع',
                              style: TextStyle(
                                color: AppColors.goldDark,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'الميزانية والميول',
                            style: TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        featuredTool.title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: isDark
                              ? AppColors.darkPrimaryText
                              : AppColors.primaryNavy,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        featuredTool.description,
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? AppColors.darkSecondaryText
                              : AppColors.secondaryText,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                InteractiveIconButton(
                  icon: Icons.calculate_rounded,
                  color: AppColors.primaryNavy,
                  backgroundColor: AppColors.goldAccent,
                  size: 20,
                  onPressed: onTap,
                  tooltip: 'تشغيل الحساب',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
