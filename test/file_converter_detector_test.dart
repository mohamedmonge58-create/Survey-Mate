import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:survey_mate/features/file_converter/domain/models/file_converter_models.dart';
import 'package:survey_mate/features/file_converter/domain/services/conversion_history_service.dart';
import 'package:survey_mate/features/file_converter/domain/services/csv_service.dart';
import 'package:survey_mate/features/file_converter/domain/services/file_detector_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('File Converter Detector & CSV Column Order Unit Tests', () {
    const List<SurveyPoint> samplePoints = [
      SurveyPoint(
        id: 'P101',
        northing: 1000.0,
        easting: 2000.0,
        elevation: 10.0,
        code: 'STN',
      ),
    ];

    test('1. CSV Writer respects CsvColumnOrder.pnezd', () {
      final String csvStr = CSVService.writeCSV(samplePoints, columnOrder: CsvColumnOrder.pnezd);
      expect(csvStr, contains('Point,Northing,Easting,Elevation,Code'));
      expect(csvStr, contains('P101,1000.0000,2000.0000,10.0000,STN'));
    });

    test('2. CSV Writer respects CsvColumnOrder.penzd', () {
      final String csvStr = CSVService.writeCSV(samplePoints, columnOrder: CsvColumnOrder.penzd);
      expect(csvStr, contains('Point,Easting,Northing,Elevation,Code'));
      expect(csvStr, contains('P101,2000.0000,1000.0000,10.0000,STN'));
    });

    test('3. CSV Writer respects DistanceUnit.feet conversion', () {
      final String csvStr = CSVService.writeCSV(
        samplePoints,
        columnOrder: CsvColumnOrder.pnezd,
        distanceUnit: DistanceUnit.feet,
      );
      // 1000m * 3.28084 = 3280.84ft
      expect(csvStr, contains('3280.8400'));
    });

    test('4. FileDetectorService returns correct available conversions per format', () {
      final sdrConversions = FileDetectorService.getAvailableConversions(FileFormat.sdr);
      expect(sdrConversions.length, equals(4));
      expect(sdrConversions.any((c) => c['target'] == FileFormat.dxf), isTrue);

      final dwgConversions = FileDetectorService.getAvailableConversions(FileFormat.dwg);
      expect(dwgConversions.length, equals(5));

      final csvConversions = FileDetectorService.getAvailableConversions(FileFormat.csv);
      expect(csvConversions.length, equals(4));
    });

    test('5. ConversionHistoryService persists and retrieves history items', () async {
      final item = ConversionHistoryItem(
        id: 'h1',
        sourceFileName: 'job1.sdr',
        sourceFormat: FileFormat.sdr,
        targetFormat: FileFormat.dxf,
        fileSize: 1024,
        timestamp: DateTime.now(),
        resultPath: '/documents/job1.dxf',
      );

      await ConversionHistoryService.addHistoryItem(item);
      final history = await ConversionHistoryService.getHistory();

      expect(history.length, equals(1));
      expect(history[0].sourceFileName, equals('job1.sdr'));
      expect(history[0].targetFormat, equals(FileFormat.dxf));
    });
  });
}
