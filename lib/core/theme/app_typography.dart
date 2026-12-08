import 'package:flutter/material.dart';
import 'app_colors.dart';

abstract class AppTypography {
  static const String? fontFamily = null;

  static TextStyle get brandTitle => const TextStyle(
        fontFamily: fontFamily,
        fontSize: 22,
        fontWeight: FontWeight.bold,
        color: AppColors.goldAccent,
        letterSpacing: 0.5,
      );

  static TextStyle get brandTagline => const TextStyle(
        fontFamily: fontFamily,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: AppColors.secondaryText,
      );

  static TextStyle get screenTitle => const TextStyle(
        fontFamily: fontFamily,
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: AppColors.primaryText,
      );

  static TextStyle get sectionHeader => const TextStyle(
        fontFamily: fontFamily,
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: AppColors.primaryNavy,
      );

  static TextStyle get cardTitle => const TextStyle(
        fontFamily: fontFamily,
        fontSize: 15,
        fontWeight: FontWeight.bold,
        color: AppColors.primaryText,
      );

  static TextStyle get cardSubtitle => const TextStyle(
        fontFamily: fontFamily,
        fontSize: 12,
        fontWeight: FontWeight.normal,
        color: AppColors.secondaryText,
        height: 1.4,
      );

  static TextStyle get inputLabel => const TextStyle(
        fontFamily: fontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppColors.primaryText,
      );

  static TextStyle get buttonText => const TextStyle(
        fontFamily: fontFamily,
        fontSize: 15,
        fontWeight: FontWeight.bold,
        color: AppColors.primaryNavy,
      );

  static TextStyle get resultHeader => const TextStyle(
        fontFamily: fontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppColors.goldAccent,
      );

  static TextStyle get resultValue => const TextStyle(
        fontFamily: fontFamily,
        fontSize: 32,
        fontWeight: FontWeight.bold,
        color: AppColors.whiteCard,
      );
}
