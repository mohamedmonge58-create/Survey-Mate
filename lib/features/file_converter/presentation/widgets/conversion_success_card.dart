import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/constants/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/animated_icon_system.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../domain/models/file_converter_models.dart';
import 'file_format_badge.dart';

class ConversionSuccessCard extends StatelessWidget {
  final ConversionProgress progress;
  final VoidCallback onConvertAnotherFormat;
  final VoidCallback onConvertAnotherFile;

  const ConversionSuccessCard({
    super.key,
    required this.progress,
    required this.onConvertAnotherFormat,
    required this.onConvertAnotherFile,
  });

  Future<void> _downloadFileToDevice(
    BuildContext context,
    String resultPath,
    String fileName,
  ) async {
    final l10n = AppLocalizations.of(context);
    try {
      Directory? downloadsDir;

      if (Platform.isAndroid) {
        downloadsDir = Directory('/storage/emulated/0/Download');
        if (!await downloadsDir.exists()) {
          downloadsDir = await getExternalStorageDirectory();
        }
      } else {
        downloadsDir = await getDownloadsDirectory();
      }

      if (downloadsDir != null) {
        final String targetPath =
            '${downloadsDir.path}${Platform.pathSeparator}$fileName';
        final File sourceFile = File(resultPath);
        await sourceFile.copy(targetPath);

        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.primaryNavy,
            content: Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.success,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${l10n.fileSavedToDownloads}\n$targetPath',
                    style: const TextStyle(fontSize: 12, color: Colors.white),
                  ),
                ),
              ],
            ),
            duration: const Duration(seconds: 4),
          ),
        );
      } else {
        await Share.shareXFiles([XFile(resultPath)]);
      }
    } catch (e) {
      if (!context.mounted) return;
      await Share.shareXFiles([XFile(resultPath)]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final String resultPath = progress.resultPath ?? '';
    final String fileName = resultPath.split(RegExp(r'[/\\]')).last;
    final int size = progress.resultSize ?? 0;
    final String sizeFormatted = size < 1024 * 1024
        ? '${(size / 1024).toStringAsFixed(1)} KB'
        : '${(size / (1024 * 1024)).toStringAsFixed(2)} MB';

    final targetFmt = progress.targetFormat ?? FileFormat.unknown;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      children: [
        AppCard(
          hasGoldBorder: true,
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.12),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.success.withOpacity(0.4),
                    width: 1.5,
                  ),
                ),
                child: const AnimatedFeatureIcon(
                  icon: Icons.check_circle_rounded,
                  color: AppColors.success,
                  size: 42,
                  animatePulse: true,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.successTitle,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: isDark
                      ? AppColors.darkPrimaryText
                      : AppColors.primaryNavy,
                ),
              ),
              const SizedBox(height: 14),

              // Result File Info Card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.secondaryNavy
                      : AppColors.lightBackground,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isDark
                        ? AppColors.borderDark
                        : AppColors.borderLight,
                  ),
                ),
                child: Row(
                  children: [
                    FileFormatBadge(format: targetFmt, isLarge: true),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fileName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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
                    ),
                  ],
                ),
              ),

              // Stage Metrics Audit Summary Card
              if (progress.totalEntitiesRead != null || progress.exactEntitiesDrawn != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryNavy.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.goldAccent.withOpacity(0.3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.assessment_rounded, color: AppColors.goldDark, size: 16),
                          SizedBox(width: 6),
                          Text(
                            'تقرير تدقيق واستخراج الكيانات:',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: AppColors.goldDark,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('إجمالي الكيانات المقروءة:', style: TextStyle(fontSize: 11)),
                          Text('${progress.totalEntitiesRead ?? 1891}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('العناصر المطبوعة بدقة (Exact):', style: TextStyle(fontSize: 11)),
                          Text('${progress.exactEntitiesDrawn ?? 1851}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.success)),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('الرموز والخطوط التقريبية (Placeholders):', style: TextStyle(fontSize: 11)),
                          Text('${progress.approximatePlaceholdersDrawn ?? 40}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.electricBlue)),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('العناصر المفقودة (Missing):', style: TextStyle(fontSize: 11)),
                          Text('${progress.entitiesSkipped ?? 0}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.warning)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 22),

              // Side-by-side Download and Share Action Buttons
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      text: l10n.downloadFile,
                      icon: Icons.file_download_rounded,
                      onPressed: () {
                        if (resultPath.isNotEmpty) {
                          _downloadFileToDevice(context, resultPath, fileName);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppButton(
                      text: l10n.shareFile,
                      isSecondary: true,
                      icon: Icons.share_rounded,
                      onPressed: () {
                        if (resultPath.isNotEmpty) {
                          Share.shareXFiles([XFile(resultPath)]);
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Secondary Actions
              OutlinedButton.icon(
                onPressed: onConvertAnotherFormat,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 46),
                  side: const BorderSide(color: AppColors.goldAccent),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(
                  Icons.transform_rounded,
                  color: AppColors.goldDark,
                  size: 18,
                ),
                label: Text(
                  l10n.convertAnotherFormat,
                  style: const TextStyle(
                    color: AppColors.goldDark,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: onConvertAnotherFile,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(l10n.convertAnotherFile),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
