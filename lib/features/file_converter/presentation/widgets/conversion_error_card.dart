import 'package:flutter/material.dart';
import '../../../../core/constants/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';

class ConversionErrorCard extends StatelessWidget {
  final String? errorMessage;
  final VoidCallback onTryAgain;

  const ConversionErrorCard({
    super.key,
    this.errorMessage,
    required this.onTryAgain,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      children: [
        AppCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.error.withOpacity(0.12),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.error.withOpacity(0.4),
                    width: 1.5,
                  ),
                ),
                child: const Icon(
                  Icons.error_outline_rounded,
                  color: AppColors.error,
                  size: 42,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.errorTitle,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark
                      ? AppColors.darkPrimaryText
                      : AppColors.primaryNavy,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                errorMessage ?? 'تعذر معالجة أو تحويل بيانات هذا الملف.',
                style: TextStyle(
                  fontSize: 13,
                  color: isDark
                      ? AppColors.darkSecondaryText
                      : AppColors.secondaryText,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              AppButton(
                text: l10n.tryAgain,
                icon: Icons.refresh_rounded,
                onPressed: onTryAgain,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
