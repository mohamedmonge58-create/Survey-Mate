import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../models/survey_calculation_result.dart';

class SurveyResultTableWidget extends StatelessWidget {
  final List<ResultRow> rows;

  const SurveyResultTableWidget({
    super.key,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCardNavy : AppColors.whiteCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withOpacity(0.25)
                : AppColors.primaryNavy.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: MaterialStateProperty.all(
              isDark ? AppColors.secondaryNavy : AppColors.primaryNavy,
            ),
            headingTextStyle: const TextStyle(
              color: AppColors.goldAccent,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
            dataRowMinHeight: 42,
            dataRowMaxHeight: 50,
            columns: const [
              DataColumn(label: Text('العنصر / البيان')),
              DataColumn(label: Text('القيمة المحسوبة')),
              DataColumn(label: Text('الوحدة')),
            ],
            rows: rows.map((row) {
              final textStyle = TextStyle(
                fontWeight:
                    row.isHighlight ? FontWeight.bold : FontWeight.normal,
                color: row.isHighlight
                    ? AppColors.goldDark
                    : (isDark
                        ? AppColors.darkPrimaryText
                        : AppColors.primaryNavy),
                fontSize: 13,
              );
              return DataRow(
                color: row.isHighlight
                    ? MaterialStateProperty.all(
                        AppColors.goldAccent.withOpacity(0.12))
                    : null,
                cells: [
                  DataCell(Text(row.label, style: textStyle)),
                  DataCell(Text(row.value, style: textStyle)),
                  DataCell(Text(row.unit, style: textStyle)),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

class SlopeStationsTableWidget extends StatelessWidget {
  final List<SlopeStationRow> stations;

  const SlopeStationsTableWidget({
    super.key,
    required this.stations,
  });

  @override
  Widget build(BuildContext context) {
    if (stations.isEmpty) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCardNavy : AppColors.whiteCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.goldAccent, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: AppColors.goldAccent.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: MaterialStateProperty.all(AppColors.primaryNavy),
            headingTextStyle: const TextStyle(
                color: AppColors.goldAccent,
                fontWeight: FontWeight.bold,
                fontSize: 12),
            dataRowMinHeight: 42,
            columns: const [
              DataColumn(label: Text('النقطة')),
              DataColumn(label: Text('المسافة من البداية')),
              DataColumn(label: Text('المنسوب عند النقطة')),
              DataColumn(label: Text('فرق المنسوب عن السابقة')),
            ],
            rows: stations.asMap().entries.map((entry) {
              final idx = entry.key;
              final st = entry.value;
              final isFirst = idx == 0;

              return DataRow(
                cells: [
                  DataCell(Text(st.pointId,
                      style: const TextStyle(fontWeight: FontWeight.bold))),
                  DataCell(Text('${st.distFromStart.toStringAsFixed(0)} m')),
                  DataCell(Text(st.designElevation.toStringAsFixed(3),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.goldDark))),
                  DataCell(Text(
                    isFirst
                        ? '—'
                        : '${st.elevationChange >= 0 ? "+" : ""}${st.elevationChange.toStringAsFixed(3)}',
                    style: TextStyle(
                      fontWeight: isFirst ? FontWeight.normal : FontWeight.bold,
                      color: isFirst
                          ? (isDark
                              ? AppColors.darkSecondaryText
                              : AppColors.secondaryText)
                          : (st.elevationChange >= 0
                              ? AppColors.success
                              : AppColors.error),
                    ),
                  )),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

class LevelingFieldbookTableWidget extends StatelessWidget {
  final List<LevelingRow> rows;

  const LevelingFieldbookTableWidget({
    super.key,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCardNavy : AppColors.whiteCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.goldAccent, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withOpacity(0.25)
                : AppColors.primaryNavy.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: MaterialStateProperty.all(AppColors.primaryNavy),
            headingTextStyle: const TextStyle(
                color: AppColors.goldAccent,
                fontWeight: FontWeight.bold,
                fontSize: 12),
            dataRowMinHeight: 42,
            columns: const [
              DataColumn(label: Text('النقطة')),
              DataColumn(label: Text('B.S (خلفية)')),
              DataColumn(label: Text('I.S (متوسطة)')),
              DataColumn(label: Text('F.S (أمامية)')),
              DataColumn(label: Text('H.I (سطح الميزان)')),
              DataColumn(label: Text('R.L (المنسوب)')),
              DataColumn(label: Text('النوع')),
            ],
            rows: rows.map((r) {
              return DataRow(
                cells: [
                  DataCell(Text(r.pointId,
                      style: const TextStyle(fontWeight: FontWeight.bold))),
                  DataCell(Text(r.bs?.toStringAsFixed(3) ?? '-')),
                  DataCell(Text(r.isVal?.toStringAsFixed(3) ?? '-')),
                  DataCell(Text(r.fs?.toStringAsFixed(3) ?? '-')),
                  DataCell(Text(r.hi?.toStringAsFixed(3) ?? '-')),
                  DataCell(Text(r.reducedLevel.toStringAsFixed(3),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.goldDark))),
                  DataCell(
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: r.pointType == 'BM'
                            ? AppColors.goldAccent.withOpacity(0.2)
                            : AppColors.primaryNavy.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(r.pointType,
                          style: const TextStyle(
                              fontSize: 10, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

class SurveyPointsTableWidget extends StatelessWidget {
  final List<SurveyPointRow> points;

  const SurveyPointsTableWidget({
    super.key,
    required this.points,
  });

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCardNavy : AppColors.whiteCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withOpacity(0.25)
                : AppColors.primaryNavy.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: MaterialStateProperty.all(
                isDark ? AppColors.secondaryNavy : AppColors.primaryNavy),
            headingTextStyle: const TextStyle(
                color: AppColors.goldAccent,
                fontWeight: FontWeight.bold,
                fontSize: 12),
            dataRowMinHeight: 42,
            columns: const [
              DataColumn(label: Text('معرف النقطة')),
              DataColumn(label: Text('الشرقيات (Easting)')),
              DataColumn(label: Text('الشماليات (Northing)')),
              DataColumn(label: Text('المنسوب (Elevation)')),
              DataColumn(label: Text('الكود')),
            ],
            rows: points.map((p) {
              return DataRow(
                cells: [
                  DataCell(Text(p.pointId,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.goldDark))),
                  DataCell(Text(p.easting.toStringAsFixed(3))),
                  DataCell(Text(p.northing.toStringAsFixed(3))),
                  DataCell(Text(p.elevation?.toStringAsFixed(3) ?? '-')),
                  DataCell(Text(p.code, style: const TextStyle(fontSize: 11))),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}
