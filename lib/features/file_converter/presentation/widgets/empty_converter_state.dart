import 'package:flutter/material.dart';
import '../../../../core/constants/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/animated_icon_system.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/header_widget.dart';
import '../../domain/models/file_converter_models.dart';
import 'file_format_badge.dart';

class EmptyConverterState extends StatelessWidget {
  final VoidCallback onPickFile;
  final List<ConversionHistoryItem> history;
  final Function(ConversionHistoryItem) onSelectHistoryItem;

  const EmptyConverterState({
    super.key,
    required onPickFile,
    required this.history,
    required this.onSelectHistoryItem,
  }) : onPickFile = onPickFile;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final supportedFormats = [
      FileFormat.sdr,
      FileFormat.dwg,
      FileFormat.dxf,
      FileFormat.csv,
      FileFormat.txt,
      FileFormat.pdf,
    ];

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      children: [
        // Upload Card
        AppCard(
          hasGoldBorder: true,
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.goldAccent.withOpacity(0.12),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.goldAccent.withOpacity(0.3),
                    width: 1.5,
                  ),
                ),
                child: const AnimatedFeatureIcon(
                  icon: Icons.cloud_upload_rounded,
                  color: AppColors.goldAccent,
                  size: 38,
                  animateFloat: true,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.selectFileTitle,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.darkPrimaryText : AppColors.primaryNavy,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                l10n.selectFileSubtitle,
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? AppColors.darkSecondaryText : AppColors.secondaryText,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              // Supported formats chips
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: supportedFormats
                    .map((fmt) => FileFormatBadge(format: fmt))
                    .toList(),
              ),
              const SizedBox(height: 22),
              AppButton(
                text: l10n.selectFileBtn,
                icon: Icons.file_open_rounded,
                onPressed: onPickFile,
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // Recent Conversions Header
        SectionHeaderWidget(
          title: l10n.recentConversions,
          icon: Icons.history_rounded,
        ),

        if (history.isEmpty) ...[
          AppCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Icon(
                  Icons.find_in_page_outlined,
                  size: 42,
                  color: isDark
                      ? AppColors.darkSecondaryText.withOpacity(0.5)
                      : AppColors.secondaryText.withOpacity(0.5),
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.noRecentConversions,
                  style: TextStyle(
                    fontSize: 14,
                    color: isDark ? AppColors.darkSecondaryText : AppColors.secondaryText,
                  ),
                ),
              ],
            ),
          ),
        ] else ...[
          ...history.take(5).map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppCard(
                    onTap: () => onSelectHistoryItem(item),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        FileFormatBadge(format: item.sourceFormat),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            size: 14,
                            color: AppColors.goldAccent,
                          ),
                        ),
                        FileFormatBadge(format: item.targetFormat),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            item.sourceFileName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              color: isDark
                                  ? AppColors.darkPrimaryText
                                  : AppColors.primaryNavy,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${(item.fileSize / 1024).toStringAsFixed(1)} KB',
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark
                                ? AppColors.darkSecondaryText
                                : AppColors.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
        ],
      ],
    );
  }
}
