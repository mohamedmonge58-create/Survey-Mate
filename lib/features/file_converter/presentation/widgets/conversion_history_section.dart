import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/constants/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/header_widget.dart';
import '../../domain/models/file_converter_models.dart';
import '../../domain/services/conversion_history_service.dart';
import 'file_format_badge.dart';

class ConversionHistorySection extends StatefulWidget {
  final List<ConversionHistoryItem> history;
  final VoidCallback onHistoryChanged;

  const ConversionHistorySection({
    super.key,
    required this.history,
    required this.onHistoryChanged,
  });

  @override
  State<ConversionHistorySection> createState() =>
      _ConversionHistorySectionState();
}

class _ConversionHistorySectionState extends State<ConversionHistorySection> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      children: [
        SectionHeaderWidget(
          title: l10n.recentConversions,
          icon: Icons.history_rounded,
          actionLabel: widget.history.isNotEmpty ? 'مسح الكل' : null,
          onActionTap: widget.history.isNotEmpty
              ? () async {
                  await ConversionHistoryService.clearHistory();
                  widget.onHistoryChanged();
                }
              : null,
        ),
        if (widget.history.isEmpty) ...[
          AppCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Icon(
                  Icons.history_toggle_off_rounded,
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
                    color: isDark
                        ? AppColors.darkSecondaryText
                        : AppColors.secondaryText,
                  ),
                ),
              ],
            ),
          ),
        ] else ...[
          ...widget.history.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Dismissible(
                key: Key(item.id),
                direction: DismissDirection.endToStart,
                onDismissed: (_) async {
                  await ConversionHistoryService.deleteHistoryItem(item.id);
                  widget.onHistoryChanged();
                },
                background: Container(
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(
                    Icons.delete_outline_rounded,
                    color: Colors.white,
                  ),
                ),
                child: AppCard(
                  onTap: () {
                    if (item.resultPath.isNotEmpty) {
                      Share.shareXFiles([XFile(item.resultPath)]);
                    }
                  },
                  padding: const EdgeInsets.all(14),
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.sourceFileName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: isDark
                                    ? AppColors.darkPrimaryText
                                    : AppColors.primaryNavy,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${(item.fileSize / 1024).toStringAsFixed(1)} KB • ${_formatDate(item.timestamp)}',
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
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.share_rounded,
                        color: AppColors.goldAccent,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }
}
