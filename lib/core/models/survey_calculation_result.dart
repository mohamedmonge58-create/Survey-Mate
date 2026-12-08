class ResultRow {
  final String label;
  final String value;
  final String unit;
  final bool isHighlight;

  const ResultRow({
    required this.label,
    required this.value,
    this.unit = '',
    this.isHighlight = false,
  });
}

class SurveyPointRow {
  final String pointId;
  final double easting;
  final double northing;
  final double? elevation;
  final String code;

  const SurveyPointRow({
    required this.pointId,
    required this.easting,
    required this.northing,
    this.elevation,
    this.code = 'POINT',
  });
}

class LevelingRow {
  final String pointId;
  final double? bs; // Backsight
  final double? isVal; // Intermediate sight
  final double? fs; // Foresight
  final double? hi; // Height of Instrument
  final double? rise;
  final double? fall;
  final double reducedLevel; // Reduced Level (RL)
  final String pointType; // BM, TP, IS, FS

  const LevelingRow({
    required this.pointId,
    this.bs,
    this.isVal,
    this.fs,
    this.hi,
    this.rise,
    this.fall,
    required this.reducedLevel,
    this.pointType = 'IS',
  });
}

class SlopeStationRow {
  final String pointId;
  final double distFromStart;
  final double interval;
  final double designElevation;
  final double staffReading;
  final double elevationChange;

  const SlopeStationRow({
    required this.pointId,
    required this.distFromStart,
    required this.interval,
    required this.designElevation,
    required this.staffReading,
    required this.elevationChange,
  });
}

class SurveyCalculationResult {
  final String toolId;
  final String toolTitle;
  final Map<String, double> inputs;
  final String mainResultLabel;
  final String mainResultValue;
  final String mainResultUnit;
  final List<ResultRow> summaryTable;
  final List<SurveyPointRow> pointsTable;
  final List<LevelingRow> levelingRows;
  final List<SlopeStationRow> slopeStations;
  final String formulaText;
  final String formulaExplanation;
  final List<String> surveyorNotes;
  final bool isValid;
  final String? errorMessage;

  const SurveyCalculationResult({
    required this.toolId,
    required this.toolTitle,
    required this.inputs,
    required this.mainResultLabel,
    required this.mainResultValue,
    required this.mainResultUnit,
    this.summaryTable = const [],
    this.pointsTable = const [],
    this.levelingRows = const [],
    this.slopeStations = const [],
    required this.formulaText,
    required this.formulaExplanation,
    this.surveyorNotes = const [],
    this.isValid = true,
    this.errorMessage,
  });

  String toStructuredSummaryText() {
    final sb = StringBuffer();
    sb.writeln('========================================');
    sb.writeln('  SURVEY MATE — تقرير حساب مساحي ميداني');
    sb.writeln('========================================');
    sb.writeln('اسم الحاسبة: $toolTitle');
    sb.writeln(
        'النتيجة الرئيسية: $mainResultLabel = $mainResultValue $mainResultUnit');
    sb.writeln('----------------------------------------');
    sb.writeln('بيانات الإدخال المقاسة:');
    inputs.forEach((key, val) {
      sb.writeln('  - $key: $val');
    });
    sb.writeln('----------------------------------------');
    sb.writeln('جدول النتائج التفصيلي:');
    for (var row in summaryTable) {
      sb.writeln('  - ${row.label}: ${row.value} ${row.unit}');
    }
    if (slopeStations.isNotEmpty) {
      sb.writeln('----------------------------------------');
      sb.writeln('جدول توزيع المناسيب والقراءات على المسافة:');
      sb.writeln(
          '  Point ID | Dist (m) | Step (m) | Design RL (m) | Staff Reading (m) | Change (m)');
      for (var st in slopeStations) {
        sb.writeln(
            '  ${st.pointId.padRight(8)} | ${st.distFromStart.toStringAsFixed(2).padRight(8)} | ${st.interval.toStringAsFixed(2).padRight(8)} | ${st.designElevation.toStringAsFixed(3).padRight(13)} | ${st.staffReading.toStringAsFixed(3).padRight(17)} | ${st.elevationChange >= 0 ? "+" : ""}${st.elevationChange.toStringAsFixed(3)}');
      }
    }
    if (pointsTable.isNotEmpty) {
      sb.writeln('----------------------------------------');
      sb.writeln('جدول النقاط والإحداثيات:');
      sb.writeln('  Point ID | Easting (E) | Northing (N) | Elev (Z)');
      for (var pt in pointsTable) {
        sb.writeln(
            '  ${pt.pointId.padRight(8)} | ${pt.easting.toStringAsFixed(3).padRight(11)} | ${pt.northing.toStringAsFixed(3).padRight(12)} | ${pt.elevation?.toStringAsFixed(3) ?? "-"}');
      }
    }
    if (surveyorNotes.isNotEmpty) {
      sb.writeln('----------------------------------------');
      sb.writeln('ملاحظات وتوصيات المسّاح:');
      for (var note in surveyorNotes) {
        sb.writeln('  • $note');
      }
    }
    sb.writeln('========================================');
    return sb.toString();
  }

  String toCsvContent() {
    final sb = StringBuffer();
    if (slopeStations.isNotEmpty) {
      sb.writeln(
          'Point_ID,Dist_From_Start_m,Interval_m,Design_Elevation_m,Staff_Reading_m,Elevation_Change_m');
      for (var st in slopeStations) {
        sb.writeln(
            '${st.pointId},${st.distFromStart.toStringAsFixed(2)},${st.interval.toStringAsFixed(2)},${st.designElevation.toStringAsFixed(3)},${st.staffReading.toStringAsFixed(3)},${st.elevationChange.toStringAsFixed(3)}');
      }
      return sb.toString();
    }
    if (pointsTable.isNotEmpty) {
      sb.writeln('Point_ID,Easting_E,Northing_N,Elevation_Z,Code');
      for (var pt in pointsTable) {
        sb.writeln(
            '${pt.pointId},${pt.easting.toStringAsFixed(3)},${pt.northing.toStringAsFixed(3)},${pt.elevation?.toStringAsFixed(3) ?? ""},${pt.code}');
      }
      return sb.toString();
    }
    sb.writeln('Parameter,Value,Unit');
    for (var row in summaryTable) {
      sb.writeln('"${row.label}","${row.value}","${row.unit}"');
    }
    return sb.toString();
  }
}
