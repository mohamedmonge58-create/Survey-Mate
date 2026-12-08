import '../models/file_converter_models.dart';

class TXTService {
  /// Parses space-aligned or tab-separated text survey data using user-confirmed column mapping.
  static List<SurveyPoint> parseTXT(
    String content, {
    CsvColumnOrder columnOrder = CsvColumnOrder.pnezd,
  }) {
    final List<String> lines = content
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final List<SurveyPoint> points = [];

    for (int i = 0; i < lines.length; i++) {
      final String line = lines[i];

      // Skip comment or separator lines
      if (line.startsWith('#') ||
          line.startsWith('//') ||
          line.startsWith(';') ||
          line.startsWith('-')) {
        continue;
      }

      // Split by multiple spaces or tabs
      final List<String> cols =
          line.split(RegExp(r'\s+')).map((c) => c.trim()).toList();
      if (cols.length < 3) continue;

      // Skip header row if present
      if (i == 0 &&
          (cols[0].toLowerCase().contains('point') ||
              cols[0].toLowerCase() == 'p')) {
        continue;
      }

      final String id = columnOrder == CsvColumnOrder.enz || columnOrder == CsvColumnOrder.nez
          ? 'PT_${i + 1}'
          : cols[0];

      final int c1 = (columnOrder == CsvColumnOrder.enz || columnOrder == CsvColumnOrder.nez) ? 0 : 1;
      final int c2 = (columnOrder == CsvColumnOrder.enz || columnOrder == CsvColumnOrder.nez) ? 1 : 2;

      double? v1 = c1 < cols.length ? double.tryParse(cols[c1]) : null;
      double? v2 = c2 < cols.length ? double.tryParse(cols[c2]) : null;

      if (v1 == null || v2 == null) continue;

      double northing = v1;
      double easting = v2;

      if (columnOrder == CsvColumnOrder.penzd || columnOrder == CsvColumnOrder.enz) {
        easting = v1;
        northing = v2;
      }

      final int cElev = (columnOrder == CsvColumnOrder.enz || columnOrder == CsvColumnOrder.nez) ? 2 : 3;
      final double elevation =
          cElev < cols.length ? (double.tryParse(cols[cElev]) ?? 0.0) : 0.0;
      final int cCode = (columnOrder == CsvColumnOrder.enz || columnOrder == CsvColumnOrder.nez) ? 3 : 4;
      final String code = cCode < cols.length ? cols.sublist(cCode).join(' ') : '';

      points.add(
        SurveyPoint(
          id: id,
          northing: northing,
          easting: easting,
          elevation: elevation,
          code: code,
        ),
      );
    }

    return points;
  }

  /// Writes SurveyPoint[] into formatted text (Tab-separated or Aligned fixed-width columns).
  static String writeTXT(
    List<SurveyPoint> points, {
    TxtColumnStyle style = TxtColumnStyle.aligned,
  }) {
    final List<String> lines = [];

    if (style == TxtColumnStyle.tab) {
      lines.add('Point\tNorthing\tEasting\tElevation\tCode');
      for (final pt in points) {
        lines.add(
            '${pt.id}\t${pt.northing.toStringAsFixed(4)}\t${pt.easting.toStringAsFixed(4)}\t${pt.elevation.toStringAsFixed(4)}\t${pt.code}');
      }
    } else {
      // Aligned fixed-width columns
      final String headerStr =
          '${'Point'.padRight(16, ' ')}${'Northing'.padLeft(16, ' ')}${'Easting'.padLeft(16, ' ')}${'Elevation'.padLeft(16, ' ')}  Code';
      lines.add(headerStr);
      lines.add('-' * 72);

      for (final pt in points) {
        final String idStr = pt.id.padRight(16, ' ').substring(0, 16);
        final String northStr = pt.northing.toStringAsFixed(4).padLeft(16, ' ');
        final String eastStr = pt.easting.toStringAsFixed(4).padLeft(16, ' ');
        final String elevStr = pt.elevation.toStringAsFixed(4).padLeft(16, ' ');
        final String codeStr = pt.code.isNotEmpty ? '  ${pt.code}' : '';

        lines.add('$idStr$northStr$eastStr$elevStr$codeStr');
      }
    }

    return '${lines.join('\n')}\n';
  }
}
