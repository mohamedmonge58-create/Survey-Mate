import 'package:flutter/material.dart';
import '../../../../core/constants/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/header_widget.dart';
import '../../domain/models/file_converter_models.dart';
import '../../domain/services/file_detector_service.dart';
import 'file_format_badge.dart';

class TargetFormatGrid extends StatelessWidget {
  final FileFormat sourceFormat;
  final Function(FileFormat) onSelectTarget;

  const TargetFormatGrid({
    super.key,
    required this.sourceFormat,
    required this.onSelectTarget,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final available = FileDetectorService.getAvailableConversions(sourceFormat);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeaderWidget(
          title: l10n.convertTo,
          icon: Icons.transform_rounded,
        ),
        const SizedBox(height: 4),

        // Grid of target conversion cards
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: available.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final conv = available[index];
            final FileFormat target = conv['target'] as FileFormat;
            final String label = conv['label'] as String? ?? '';
            final String desc = conv['desc'] as String? ?? 'تحويل صيغة البيانات المساحية';
            final bool isDisabled = conv['disabled'] == true || conv['isServerOnly'] == true;

            if (target == FileFormat.dwg || isDisabled) {
              // Disabled DWG card
              return AppCard(
                hasGoldBorder: false,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        FileFormatBadge(format: sourceFormat),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            size: 16,
                            color: AppColors.secondaryText,
                          ),
                        ),
                        const FileFormatBadge(
                          format: FileFormat.dwg,
                          isDisabled: true,
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppColors.warning.withOpacity(0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.lock_outline_rounded,
                            size: 16,
                            color: AppColors.warning,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: isDark
                            ? AppColors.darkPrimaryText.withOpacity(0.6)
                            : AppColors.primaryNavy.withOpacity(0.6),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.dwgNotSupported,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.warning,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => onSelectTarget(FileFormat.dxf),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.electricBlue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(Icons.draw_rounded, size: 16),
                        label: Text(
                          l10n.saveAsDxfInstead,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }

            // Normal active conversion card
            return AppCard(
              onTap: () => onSelectTarget(target),
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  FileFormatBadge(format: sourceFormat, isLarge: true),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 20,
                      color: AppColors.goldAccent,
                    ),
                  ),
                  FileFormatBadge(format: target, isLarge: true),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: isDark
                                ? AppColors.darkPrimaryText
                                : AppColors.primaryNavy,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          desc,
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? AppColors.darkSecondaryText
                                : AppColors.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_left_rounded, // Directional chevron in RTL
                    color: AppColors.goldAccent,
                    size: 22,
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
