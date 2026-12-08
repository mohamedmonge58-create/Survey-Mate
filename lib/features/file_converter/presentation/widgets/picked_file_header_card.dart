import 'package:flutter/material.dart';
import '../../../../core/constants/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../domain/models/file_converter_models.dart';
import 'file_format_badge.dart';

class PickedFileHeaderCard extends StatelessWidget {
  final DetectedFileInfo fileInfo;
  final VoidCallback onChangeFile;

  const PickedFileHeaderCard({
    super.key,
    required this.fileInfo,
    required this.onChangeFile,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final formatColor = FileFormatBadge.getFormatColor(fileInfo.detectedFormat);

    final String sizeFormatted = fileInfo.size < 1024 * 1024
        ? '${(fileInfo.size / 1024).toStringAsFixed(1)} KB'
        : '${(fileInfo.size / (1024 * 1024)).toStringAsFixed(2)} MB';

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: formatColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: formatColor.withOpacity(0.3),
                width: 1.2,
              ),
            ),
            child: Icon(
              FileFormatBadge.getFormatIcon(fileInfo.detectedFormat),
              color: formatColor,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    FileFormatBadge(format: fileInfo.detectedFormat),
                    const SizedBox(width: 8),
                    Text(
                      sizeFormatted,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? AppColors.darkSecondaryText
                            : AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  fileInfo.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: isDark
                        ? AppColors.darkPrimaryText
                        : AppColors.primaryNavy,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: onChangeFile,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              side: const BorderSide(color: AppColors.goldAccent, width: 1.2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(
              Icons.swap_horiz_rounded,
              size: 16,
              color: AppColors.goldDark,
            ),
            label: Text(
              l10n.changeFileBtn,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.goldDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
