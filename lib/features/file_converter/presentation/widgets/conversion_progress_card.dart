import 'package:flutter/material.dart';
import '../../../../core/constants/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../domain/models/file_converter_models.dart';

class ConversionProgressCard extends StatelessWidget {
  final ConversionProgress progress;
  final String sourceFileName;
  final VoidCallback onCancel;

  const ConversionProgressCard({
    super.key,
    required this.progress,
    required this.sourceFileName,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final double readProg = progress.readProgress.clamp(0.0, 1.0);
    final double convProg = progress.conversionProgress.clamp(0.0, 1.0);
    final double saveProg = progress.saveProgress.clamp(0.0, 1.0);

    final double overallProgress =
        ((readProg * 0.3) + (convProg * 0.5) + (saveProg * 0.2)).clamp(0.0, 1.0);
    final int percentInt = (overallProgress * 100).toInt();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldCancel = await _showCancelConfirmDialog(context);
        if (shouldCancel == true) {
          onCancel();
        }
      },
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        children: [
          AppCard(
            hasGoldBorder: true,
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(
                  l10n.convertingTitle,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark
                        ? AppColors.darkPrimaryText
                        : AppColors.primaryNavy,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  sourceFileName,
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark
                        ? AppColors.darkSecondaryText
                        : AppColors.secondaryText,
                  ),
                ),
                const SizedBox(height: 24),

                // Stepper Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildStepItem(
                      label: l10n.stepReading,
                      icon: Icons.auto_stories_rounded,
                      isCompleted: readProg >= 1.0,
                      isActive: progress.status == ConversionStatus.reading ||
                          (readProg > 0 && readProg < 1.0),
                      context: context,
                    ),
                    _buildStepConnector(
                      isCompleted: readProg >= 1.0,
                      context: context,
                    ),
                    _buildStepItem(
                      label: l10n.stepConverting,
                      icon: Icons.sync_rounded,
                      isCompleted: convProg >= 1.0,
                      isActive:
                          progress.status == ConversionStatus.converting ||
                              (convProg > 0 && convProg < 1.0),
                      context: context,
                    ),
                    _buildStepConnector(
                      isCompleted: convProg >= 1.0,
                      context: context,
                    ),
                    _buildStepItem(
                      label: l10n.stepSaving,
                      icon: Icons.save_alt_rounded,
                      isCompleted: saveProg >= 1.0,
                      isActive: progress.status == ConversionStatus.saving ||
                          (saveProg > 0 && saveProg < 1.0),
                      context: context,
                    ),
                  ],
                ),
                const SizedBox(height: 28),

                // Linear Progress Bar & Live Percentage
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      progress.currentStep.isNotEmpty
                          ? progress.currentStep
                          : l10n.convertingTitle,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.goldDark,
                      ),
                    ),
                    Text(
                      '$percentInt%',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.electricBlue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: overallProgress,
                    minHeight: 10,
                    backgroundColor: isDark
                        ? AppColors.secondaryNavy
                        : AppColors.lightBackground,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.electricBlue,
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                // Cancel Button
                AppButton(
                  text: l10n.cancelBtn,
                  isSecondary: true,
                  icon: Icons.close_rounded,
                  onPressed: () async {
                    final shouldCancel =
                        await _showCancelConfirmDialog(context);
                    if (shouldCancel == true) {
                      onCancel();
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepItem({
    required String label,
    required IconData icon,
    required bool isCompleted,
    required bool isActive,
    required BuildContext context,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Color color = isDark ? AppColors.darkSecondaryText : AppColors.secondaryText;
    Widget iconChild = Icon(icon, color: color, size: 18);

    if (isCompleted) {
      color = AppColors.success;
      iconChild = const Icon(Icons.check_rounded, color: Colors.white, size: 18);
    } else if (isActive) {
      color = AppColors.electricBlue;
      iconChild = const SizedBox(
        width: 16,
        height: 16,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
        ),
      );
    }

    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: isCompleted
                ? AppColors.success
                : (isActive ? AppColors.electricBlue : color.withOpacity(0.12)),
            shape: BoxShape.circle,
          ),
          child: iconChild,
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isActive || isCompleted ? FontWeight.bold : FontWeight.normal,
            color: isActive || isCompleted
                ? (isDark ? AppColors.darkPrimaryText : AppColors.primaryNavy)
                : (isDark ? AppColors.darkSecondaryText : AppColors.secondaryText),
          ),
        ),
      ],
    );
  }

  Widget _buildStepConnector({
    required bool isCompleted,
    required BuildContext context,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Container(
        height: 2,
        color: isCompleted
            ? AppColors.success
            : (isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
    );
  }

  Future<bool?> _showCancelConfirmDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.cancelConfirmTitle),
        content: Text(l10n.cancelConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.noKeep),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: Text(l10n.yesCancel),
          ),
        ],
      ),
    );
  }
}
