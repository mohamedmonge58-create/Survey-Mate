import '../models/file_converter_models.dart';

class CSVService {
  /// Parses CSV/TSV survey point data.
  /// Auto-detects delimiter (comma, tab, semicolon) and column headers (Point, Northing, Easting, Elevation, Code).
  static List<SurveyPoint> parseCSV(
    String content, {
    CsvColumnOrder columnOrder = CsvColumnOrder.pnezd,
  }) {
    final List<String> lines = content
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    if (lines.isEmpty) return [];

    // Detect delimiter
    final String firstLine = lines.first;
    String delimiter = ',';
    if (firstLine.contains('\t')) {
      delimiter = '\t';
    } else if (firstLine.contains(';') && !firstLine.contains(',')) {
      delimiter = ';';
    } else if (firstLine.contains('|') && !firstLine.contains(',')) {
      delimiter = '|';
    }

    // Check header
    int startIndex = 0;
    Map<String, int> colIdx = {
      'id': 0,
      'northing': 1,
      'easting': 2,
      'elevation': 3,
      'code': 4,
    };

    final List<String> firstCols =
        firstLine.split(delimiter).map((c) => c.trim().toLowerCase()).toList();

    final bool hasHeader = firstCols.any((c) => [
          'point',
          'pt',
          'id',
          'p',
          'northing',
          'north',
          'n',
          'easting',
          'east',
          'e',
          'elevation',
          'elev',
          'z',
          'code',
          'desc',
          'description'
        ].contains(c));

    if (hasHeader) {
      startIndex = 1;
      for (int i = 0; i < firstCols.length; i++) {
        final col = firstCols[i];
        if (['point', 'pt', 'id', 'p', 'pnt', 'point_id', 'pointid', 'p_id']
            .contains(col)) {
          colIdx['id'] = i;
        } else if (['northing', 'north', 'n', 'y'].contains(col)) {
          colIdx['northing'] = i;
        } else if (['easting', 'east', 'e', 'x'].contains(col)) {
          colIdx['easting'] = i;
        } else if (['elevation', 'elev', 'z', 'el', 'height', 'h']
            .contains(col)) {
          colIdx['elevation'] = i;
        } else if (['code', 'desc', 'description', 'feature', 'remark'].contains(col)) {
          colIdx['code'] = i;
        }
      }
    } else {
      // User-confirmed column order mapping (Default: PNEZD or PENZD based on selection)
      switch (columnOrder) {
        case CsvColumnOrder.penzd:
          colIdx = {'id': 0, 'easting': 1, 'northing': 2, 'elevation': 3, 'code': 4};
          break;
        case CsvColumnOrder.enz:
          colIdx = {'id': -1, 'easting': 0, 'northing': 1, 'elevation': 2, 'code': 3};
          break;
        case CsvColumnOrder.nez:
          colIdx = {'id': -1, 'northing': 0, 'easting': 1, 'elevation': 2, 'code': 3};
          break;
        case CsvColumnOrder.pnezd:
          colIdx = {'id': 0, 'northing': 1, 'easting': 2, 'elevation': 3, 'code': 4};
          break;
      }
    }

    final List<SurveyPoint> points = [];

    for (int i = startIndex; i < lines.length; i++) {
      final List<String> rawCols = lines[i]
          .split(delimiter)
          .map((c) =>
              c.trim().replaceAll(RegExp(r'^["' "'" r']|["' "'" r']$'), ''))
          .toList();

      if (rawCols.length < 2) continue;

      final int idIdx = colIdx['id']!;
      final int northIdx = colIdx['northing']!;
      final int eastIdx = colIdx['easting']!;
      final int elevIdx = colIdx['elevation']!;
      final int codeIdx = colIdx['code']!;

      final String id = (idIdx < rawCols.length && rawCols[idIdx].isNotEmpty)
          ? rawCols[idIdx]
          : 'PT_${i + 1}';

      final double? northing =
          northIdx < rawCols.length ? double.tryParse(rawCols[northIdx]) : null;
      final double? easting =
          eastIdx < rawCols.length ? double.tryParse(rawCols[eastIdx]) : null;
      final double elevation = (elevIdx < rawCols.length)
          ? (double.tryParse(rawCols[elevIdx]) ?? 0.0)
          : 0.0;
      final String code = codeIdx < rawCols.length ? rawCols[codeIdx] : '';

      if (northing != null && easting != null) {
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
    }

    return points;
  }

  /// Writes SurveyPoint[] into clean CSV string using column order and delimiter options.
  static String writeCSV(
    List<SurveyPoint> points, {
    String delimiter = ',',
    CsvColumnOrder columnOrder = CsvColumnOrder.pnezd,
    DistanceUnit distanceUnit = DistanceUnit.meters,
  }) {
    final List<String> lines = [];
    final double unitScale = distanceUnit == DistanceUnit.feet ? 3.28084 : 1.0;

    // Header based on CsvColumnOrder
    switch (columnOrder) {
      case CsvColumnOrder.pnezd:
        lines.add(['Point', 'Northing', 'Easting', 'Elevation', 'Code']
            .join(delimiter));
        break;
      case CsvColumnOrder.penzd:
        lines.add(['Point', 'Easting', 'Northing', 'Elevation', 'Code']
            .join(delimiter));
        break;
      case CsvColumnOrder.enz:
        lines.add(['Easting', 'Northing', 'Elevation'].join(delimiter));
        break;
      case CsvColumnOrder.nez:
        lines.add(['Northing', 'Easting', 'Elevation'].join(delimiter));
        break;
    }

    for (final pt in points) {
      final double n = pt.northing * unitScale;
      final double e = pt.easting * unitScale;
      final double z = pt.elevation * unitScale;

      switch (columnOrder) {
        case CsvColumnOrder.pnezd:
          lines.add([
            pt.id,
            n.toStringAsFixed(4),
            e.toStringAsFixed(4),
            z.toStringAsFixed(4),
            pt.code
          ].join(delimiter));
          break;
        case CsvColumnOrder.penzd:
          lines.add([
            pt.id,
            e.toStringAsFixed(4),
            n.toStringAsFixed(4),
            z.toStringAsFixed(4),
            pt.code
          ].join(delimiter));
          break;
        case CsvColumnOrder.enz:
          lines.add([
            e.toStringAsFixed(4),
            n.toStringAsFixed(4),
            z.toStringAsFixed(4)
          ].join(delimiter));
          break;
        case CsvColumnOrder.nez:
          lines.add([
            n.toStringAsFixed(4),
            e.toStringAsFixed(4),
            z.toStringAsFixed(4)
          ].join(delimiter));
          break;
      }
    }

    return '${lines.join('\n')}\n';
  }
}
