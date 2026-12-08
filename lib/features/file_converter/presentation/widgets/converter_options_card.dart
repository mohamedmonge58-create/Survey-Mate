import 'package:flutter/material.dart';
import '../../../../core/constants/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../domain/models/file_converter_models.dart';

class ConverterOptionsCard extends StatefulWidget {
  final ConverterOptionsConfig options;
  final ValueChanged<ConverterOptionsConfig> onOptionsChanged;

  const ConverterOptionsCard({
    super.key,
    required this.options,
    required this.onOptionsChanged,
  });

  @override
  State<ConverterOptionsCard> createState() => _ConverterOptionsCardState();
}

class _ConverterOptionsCardState extends State<ConverterOptionsCard> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            borderRadius: BorderRadius.circular(10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.tune_rounded,
                      color: AppColors.goldDark,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      l10n.converterOptions,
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
                Icon(
                  _isExpanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  color: AppColors.goldDark,
                  size: 22,
                ),
              ],
            ),
          ),
          if (_isExpanded) ...[
            const Divider(height: 24),

            // 1. Angle Format
            Text(
              l10n.angleFormatLabel,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? AppColors.darkSecondaryText
                    : AppColors.secondaryText,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                _buildChoiceChip(
                  label: 'DMS (° \' ")',
                  selected: widget.options.angleFormat == AngleFormat.dms,
                  onSelected: (_) {
                    widget.onOptionsChanged(
                      widget.options.copyWith(angleFormat: AngleFormat.dms),
                    );
                  },
                ),
                _buildChoiceChip(
                  label: 'Decimal (123.456°)',
                  selected: widget.options.angleFormat == AngleFormat.decimal,
                  onSelected: (_) {
                    widget.onOptionsChanged(
                      widget.options.copyWith(angleFormat: AngleFormat.decimal),
                    );
                  },
                ),
                _buildChoiceChip(
                  label: 'DDD.MMSS',
                  selected: widget.options.angleFormat == AngleFormat.dddmmss,
                  onSelected: (_) {
                    widget.onOptionsChanged(
                      widget.options.copyWith(angleFormat: AngleFormat.dddmmss),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 2. CSV Column Order
            Text(
              l10n.csvColumnOrderLabel,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? AppColors.darkSecondaryText
                    : AppColors.secondaryText,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                _buildChoiceChip(
                  label: 'PNEZD',
                  selected: widget.options.csvColumnOrder == CsvColumnOrder.pnezd,
                  onSelected: (_) {
                    widget.onOptionsChanged(
                      widget.options
                          .copyWith(csvColumnOrder: CsvColumnOrder.pnezd),
                    );
                  },
                ),
                _buildChoiceChip(
                  label: 'PENZD',
                  selected: widget.options.csvColumnOrder == CsvColumnOrder.penzd,
                  onSelected: (_) {
                    widget.onOptionsChanged(
                      widget.options
                          .copyWith(csvColumnOrder: CsvColumnOrder.penzd),
                    );
                  },
                ),
                _buildChoiceChip(
                  label: 'ENZ',
                  selected: widget.options.csvColumnOrder == CsvColumnOrder.enz,
                  onSelected: (_) {
                    widget.onOptionsChanged(
                      widget.options
                          .copyWith(csvColumnOrder: CsvColumnOrder.enz),
                    );
                  },
                ),
                _buildChoiceChip(
                  label: 'NEZ',
                  selected: widget.options.csvColumnOrder == CsvColumnOrder.nez,
                  onSelected: (_) {
                    widget.onOptionsChanged(
                      widget.options
                          .copyWith(csvColumnOrder: CsvColumnOrder.nez),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 3. Distance Units
            Text(
              l10n.distanceUnitLabel,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? AppColors.darkSecondaryText
                    : AppColors.secondaryText,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                _buildChoiceChip(
                  label: 'أمتار (Meters)',
                  selected: widget.options.distanceUnit == DistanceUnit.meters,
                  onSelected: (_) {
                    widget.onOptionsChanged(
                      widget.options
                          .copyWith(distanceUnit: DistanceUnit.meters),
                    );
                  },
                ),
                _buildChoiceChip(
                  label: 'أقدام (Feet)',
                  selected: widget.options.distanceUnit == DistanceUnit.feet,
                  onSelected: (_) {
                    widget.onOptionsChanged(
                      widget.options.copyWith(distanceUnit: DistanceUnit.feet),
                    );
                  },
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildChoiceChip({
    required String label,
    required bool selected,
    required ValueChanged<bool> onSelected,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: onSelected,
      selectedColor: AppColors.electricBlue,
      backgroundColor:
          isDark ? AppColors.secondaryNavy : AppColors.lightBackground,
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: selected ? FontWeight.bold : FontWeight.w500,
        color: selected
            ? Colors.white
            : (isDark ? AppColors.darkPrimaryText : AppColors.primaryText),
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: selected
              ? AppColors.electricBlue
              : (isDark ? AppColors.borderDark : AppColors.borderLight),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    );
  }
}
