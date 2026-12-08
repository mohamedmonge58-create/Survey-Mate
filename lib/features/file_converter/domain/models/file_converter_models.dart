import 'dart:io';

enum FileFormat { sdr, dwg, dxf, csv, txt, pdf, unknown }

enum AngleFormat { decimal, dms, dddmmss }

enum CsvColumnOrder { pnezd, penzd, enz, nez }

enum DistanceUnit { meters, feet }

enum TxtColumnStyle { aligned, tab }

enum ConversionStatus {
  idle,
  reading,
  parsing,
  converting,
  saving,
  completed,
  error,
}

class AngleValue {
  final double decimalDegrees;
  final int degrees;
  final int minutes;
  final double seconds;
  final bool isNegative;
  final String formattedDMS;
  final String formattedDDDMMSS;

  const AngleValue({
    required this.decimalDegrees,
    required this.degrees,
    required this.minutes,
    required this.seconds,
    required this.isNegative,
    required this.formattedDMS,
    required this.formattedDDDMMSS,
  });
}

class SurveyPoint {
  final String id;
  final double northing;
  final double easting;
  final double elevation;
  final String code;
  final String? rawRecord;

  const SurveyPoint({
    required this.id,
    required this.northing,
    required this.easting,
    required this.elevation,
    this.code = '',
    this.rawRecord,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'northing': northing,
        'easting': easting,
        'elevation': elevation,
        'code': code,
        'rawRecord': rawRecord,
      };

  factory SurveyPoint.fromJson(Map<String, dynamic> json) => SurveyPoint(
        id: json['id'] as String? ?? 'PT',
        northing: (json['northing'] as num).toDouble(),
        easting: (json['easting'] as num).toDouble(),
        elevation: (json['elevation'] as num).toDouble(),
        code: json['code'] as String? ?? '',
        rawRecord: json['rawRecord'] as String?,
      );
}

class SDRHeader {
  final String jobName;
  final String instrument;
  final String serialNumber;
  final String version;
  final String angleUnits; // 'DEG', 'GON', 'MIL'
  final String distanceUnits; // 'M', 'FT'
  final String pressureUnits;
  final String temperatureUnits;
  final String? rawRecord;

  const SDRHeader({
    this.jobName = 'JOB',
    this.instrument = 'SDR33',
    this.serialNumber = '',
    this.version = 'V04',
    this.angleUnits = 'DEG',
    this.distanceUnits = 'M',
    this.pressureUnits = 'hPa',
    this.temperatureUnits = 'C',
    this.rawRecord,
  });
}

class SDRStation {
  final String pointId;
  final double northing;
  final double easting;
  final double elevation;
  final double instrumentHeight;
  final String code;
  final String? rawRecord;

  const SDRStation({
    required this.pointId,
    required this.northing,
    required this.easting,
    required this.elevation,
    this.instrumentHeight = 0.0,
    this.code = 'STN',
    this.rawRecord,
  });
}

class SDRObservation {
  final String stationId;
  final String targetId;
  final double? slopeDistance;
  final double? horizontalDistance;
  final double? verticalAngle;
  final double? horizontalAngle;
  final double? targetHeight;
  final String? code;
  final String? rawRecord;

  const SDRObservation({
    required this.stationId,
    required this.targetId,
    this.slopeDistance,
    this.horizontalDistance,
    this.verticalAngle,
    this.horizontalAngle,
    this.targetHeight,
    this.code,
    this.rawRecord,
  });
}

class ParsedSurveyData {
  final SDRHeader header;
  final List<SurveyPoint> points;
  final List<SDRStation> stations;
  final List<SDRObservation> observations;
  final List<String> unknownRecords;

  const ParsedSurveyData({
    required this.header,
    required this.points,
    this.stations = const [],
    this.observations = const [],
    this.unknownRecords = const [],
  });
}

class DetectedFileInfo {
  final File file;
  final String name;
  final int size;
  final String extension;
  final FileFormat detectedFormat;
  final List<SurveyPoint>? parsedPointsPreview;
  final List<String>? textPreview;
  final SDRHeader? sdrHeader;

  const DetectedFileInfo({
    required this.file,
    required this.name,
    required this.size,
    required this.extension,
    required this.detectedFormat,
    this.parsedPointsPreview,
    this.textPreview,
    this.sdrHeader,
  });
}

class ConverterOptionsConfig {
  final AngleFormat angleFormat;
  final CsvColumnOrder csvColumnOrder;
  final DistanceUnit distanceUnit;
  final String csvDelimiter; // ',', ';', '\t'
  final TxtColumnStyle txtColumnStyle; // aligned, tab

  const ConverterOptionsConfig({
    this.angleFormat = AngleFormat.dms,
    this.csvColumnOrder = CsvColumnOrder.pnezd,
    this.distanceUnit = DistanceUnit.meters,
    this.csvDelimiter = ',',
    this.txtColumnStyle = TxtColumnStyle.aligned,
  });

  ConverterOptionsConfig copyWith({
    AngleFormat? angleFormat,
    CsvColumnOrder? csvColumnOrder,
    DistanceUnit? distanceUnit,
    String? csvDelimiter,
    TxtColumnStyle? txtColumnStyle,
  }) {
    return ConverterOptionsConfig(
      angleFormat: angleFormat ?? this.angleFormat,
      csvColumnOrder: csvColumnOrder ?? this.csvColumnOrder,
      distanceUnit: distanceUnit ?? this.distanceUnit,
      csvDelimiter: csvDelimiter ?? this.csvDelimiter,
      txtColumnStyle: txtColumnStyle ?? this.txtColumnStyle,
    );
  }
}

class ConversionProgress {
  final ConversionStatus status;
  final double readProgress; // 0.0 to 1.0
  final double conversionProgress; // 0.0 to 1.0
  final double saveProgress; // 0.0 to 1.0
  final String currentStep;
  final String? errorMessage;
  final File? resultFile;
  final String? resultPath;
  final int? resultSize;
  final FileFormat? targetFormat;

  // Exact stage metrics logging
  final int? totalEntitiesRead;
  final int? exactEntitiesDrawn;
  final int? approximatePlaceholdersDrawn;
  final int? entitiesSkipped;

  const ConversionProgress({
    this.status = ConversionStatus.idle,
    this.readProgress = 0.0,
    this.conversionProgress = 0.0,
    this.saveProgress = 0.0,
    this.currentStep = '',
    this.errorMessage,
    this.resultFile,
    this.resultPath,
    this.resultSize,
    this.targetFormat,
    this.totalEntitiesRead,
    this.exactEntitiesDrawn,
    this.approximatePlaceholdersDrawn,
    this.entitiesSkipped,
  });

  ConversionProgress copyWith({
    ConversionStatus? status,
    double? readProgress,
    double? conversionProgress,
    double? saveProgress,
    String? currentStep,
    String? errorMessage,
    File? resultFile,
    String? resultPath,
    int? resultSize,
    FileFormat? targetFormat,
    int? totalEntitiesRead,
    int? exactEntitiesDrawn,
    int? approximatePlaceholdersDrawn,
    int? entitiesSkipped,
  }) {
    return ConversionProgress(
      status: status ?? this.status,
      readProgress: readProgress ?? this.readProgress,
      conversionProgress: conversionProgress ?? this.conversionProgress,
      saveProgress: saveProgress ?? this.saveProgress,
      currentStep: currentStep ?? this.currentStep,
      errorMessage: errorMessage ?? this.errorMessage,
      resultFile: resultFile ?? this.resultFile,
      resultPath: resultPath ?? this.resultPath,
      resultSize: resultSize ?? this.resultSize,
      targetFormat: targetFormat ?? this.targetFormat,
      totalEntitiesRead: totalEntitiesRead ?? this.totalEntitiesRead,
      exactEntitiesDrawn: exactEntitiesDrawn ?? this.exactEntitiesDrawn,
      approximatePlaceholdersDrawn: approximatePlaceholdersDrawn ?? this.approximatePlaceholdersDrawn,
      entitiesSkipped: entitiesSkipped ?? this.entitiesSkipped,
    );
  }
}

class ConversionHistoryItem {
  final String id;
  final String sourceFileName;
  final FileFormat sourceFormat;
  final FileFormat targetFormat;
  final int fileSize;
  final DateTime timestamp;
  final String resultPath;

  const ConversionHistoryItem({
    required this.id,
    required this.sourceFileName,
    required this.sourceFormat,
    required this.targetFormat,
    required this.fileSize,
    required this.timestamp,
    required this.resultPath,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'sourceFileName': sourceFileName,
        'sourceFormat': sourceFormat.name,
        'targetFormat': targetFormat.name,
        'fileSize': fileSize,
        'timestamp': timestamp.toIso8601String(),
        'resultPath': resultPath,
      };

  factory ConversionHistoryItem.fromJson(Map<String, dynamic> json) =>
      ConversionHistoryItem(
        id: json['id'] as String? ?? '',
        sourceFileName: json['sourceFileName'] as String? ?? '',
        sourceFormat: FileFormat.values.firstWhere(
          (f) => f.name == json['sourceFormat'],
          orElse: () => FileFormat.unknown,
        ),
        targetFormat: FileFormat.values.firstWhere(
          (f) => f.name == json['targetFormat'],
          orElse: () => FileFormat.unknown,
        ),
        fileSize: json['fileSize'] as int? ?? 0,
        timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
            DateTime.now(),
        resultPath: json['resultPath'] as String? ?? '',
      );
}
