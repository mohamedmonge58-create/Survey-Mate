import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/models/file_converter_models.dart';

class FileFormatBadge extends StatelessWidget {
  final FileFormat format;
  final bool isLarge;
  final bool isDisabled;

  const FileFormatBadge({
    super.key,
    required this.format,
    this.isLarge = false,
    this.isDisabled = false,
  });

  static Color getFormatColor(FileFormat format) {
    switch (format) {
      case FileFormat.sdr:
        return AppColors.accentOrange;
      case FileFormat.dwg:
        return AppColors.accentCyan;
      case FileFormat.dxf:
        return AppColors.electricBlue;
      case FileFormat.csv:
        return AppColors.accentGreen;
      case FileFormat.txt:
        return AppColors.accentPurple;
      case FileFormat.pdf:
        return AppColors.error;
      case FileFormat.unknown:
        return AppColors.secondaryText;
    }
  }

  static IconData getFormatIcon(FileFormat format) {
    switch (format) {
      case FileFormat.sdr:
        return Icons.storage_rounded;
      case FileFormat.dwg:
        return Icons.architecture_rounded;
      case FileFormat.dxf:
        return Icons.draw_rounded;
      case FileFormat.csv:
        return Icons.table_chart_rounded;
      case FileFormat.txt:
        return Icons.description_rounded;
      case FileFormat.pdf:
        return Icons.picture_as_pdf_rounded;
      case FileFormat.unknown:
        return Icons.insert_drive_file_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final baseColor = isDisabled
        ? AppColors.secondaryText
        : getFormatColor(format);
    final label = format.name.toUpperCase();
    final icon = getFormatIcon(format);

    if (isLarge) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: baseColor.withOpacity(0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: baseColor.withOpacity(0.4),
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: baseColor, size: 20),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: baseColor,
                fontWeight: FontWeight.bold,
                fontSize: 14,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: baseColor.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: baseColor.withOpacity(0.3),
          width: 1.0,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: baseColor, size: 14),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: baseColor,
              fontWeight: FontWeight.bold,
              fontSize: 11,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}
