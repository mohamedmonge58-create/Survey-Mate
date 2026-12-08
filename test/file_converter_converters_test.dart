import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_mate/features/file_converter/domain/models/file_converter_models.dart';
import 'package:survey_mate/features/file_converter/domain/services/csv_service.dart';
import 'package:survey_mate/features/file_converter/domain/services/dxf_service.dart';
import 'package:survey_mate/features/file_converter/domain/services/file_converter_orchestrator.dart';
import 'package:survey_mate/features/file_converter/domain/services/pdf_service.dart';
import 'package:survey_mate/features/file_converter/domain/services/txt_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('Survey File Converters Suite Unit Tests', () {
    const List<SurveyPoint> samplePoints = [
      SurveyPoint(
        id: 'P101',
        northing: 1234567.89,
        easting: 500123.45,
        elevation: 12.34,
        code: 'STATION',
      ),
      SurveyPoint(
        id: 'P102',
        northing: 1234580.12,
        easting: 500140.50,
        elevation: 12.80,
        code: 'TREE',
      ),
      SurveyPoint(
        id: 'P103',
        northing: 1234600.00,
        easting: 500160.00,
        elevation: 13.10,
        code: 'MANHOLE',
      ),
    ];

    test('1. CSV Parser & Writer round-trips points accurately', () {
      final String csvStr = CSVService.writeCSV(samplePoints);
      final List<SurveyPoint> parsed = CSVService.parseCSV(csvStr);

      expect(parsed.length, equals(3));
      expect(parsed[0].id, equals('P101'));
      expect(parsed[0].northing, closeTo(1234567.89, 0.001));
      expect(parsed[0].easting, closeTo(500123.45, 0.001));
      expect(parsed[0].code, equals('STATION'));
    });

    test(
        '2. DXF Writer outputs valid AutoCAD entities and DXF Parser reads points',
        () {
      final String dxfStr =
          DXFService.writeDXF(samplePoints, includePolyline: true);
      expect(dxfStr, contains('SECTION'));
      expect(dxfStr, contains('ENTITIES'));
      expect(dxfStr, contains('LWPOLYLINE'));
      expect(dxfStr, contains('P101'));

      final List<SurveyPoint> parsedPoints = DXFService.parseDXF(dxfStr);
      expect(parsedPoints.length, equals(3));
      expect(parsedPoints[0].easting, closeTo(500123.45, 0.001));
      expect(parsedPoints[0].northing, closeTo(1234567.89, 0.001));
    });

    test(
        '3. TXT Writer & Parser formats aligned columns and tab-separated text',
        () {
      final String alignedTxt =
          TXTService.writeTXT(samplePoints, style: TxtColumnStyle.aligned);
      final List<SurveyPoint> parsedAligned = TXTService.parseTXT(alignedTxt);
      expect(parsedAligned.length, equals(3));
      expect(parsedAligned[0].id, equals('P101'));
      expect(parsedAligned[0].northing, closeTo(1234567.89, 0.001));

      final String tabTxt =
          TXTService.writeTXT(samplePoints, style: TxtColumnStyle.tab);
      final List<SurveyPoint> parsedTab = TXTService.parseTXT(tabTxt);
      expect(parsedTab.length, equals(3));
    });

    test('4. PDF Generator exports non-empty PDF Uint8List document buffer',
        () async {
      final Uint8List pdfBuffer = await PDFService.generatePDFFromPoints(
          samplePoints,
          title: 'Test Report');
      expect(pdfBuffer, isA<Uint8List>());
      expect(pdfBuffer.length, greaterThan(500));
    });

    test('5. FileConverterOrchestrator converts DWG binary file to full DXF without producing 0.2 KB dummy', () async {
      const String gsatPath = r'C:\Users\HP - Z440\Downloads\GSAT.dwg';
      final gsatFile = File(gsatPath);
      if (!gsatFile.existsSync()) return; // Skip if file not on this path

      final fileInfo = DetectedFileInfo(
        file: gsatFile,
        name: 'GSAT.dwg',
        extension: 'dwg',
        size: gsatFile.lengthSync(),
        detectedFormat: FileFormat.dwg,
      );

      final result = await FileConverterOrchestrator.convertFileInIsolate(
        fileInfo: fileInfo,
        targetFormat: FileFormat.dxf,
        options: const ConverterOptionsConfig(),
        onProgress: (_) {},
      );

      expect(result.status, equals(ConversionStatus.completed));
      expect(result.resultSize, greaterThan(100000), reason: 'Output DXF for GSAT.dwg must be >100KB, not 0.2KB dummy');
      expect(result.resultFile, isNotNull);
      expect(result.resultFile!.existsSync(), isTrue);
    });

    test('6. CSVService parses real PENZ.csv with exact acceptance metrics', () {
      const String penzPath = r'C:\Users\HP - Z440\Downloads\PENZ.csv';
      final penzFile = File(penzPath);
      if (!penzFile.existsSync()) return;

      final String content = penzFile.readAsStringSync();
      final List<SurveyPoint> parsed = CSVService.parseCSV(
        content,
        columnOrder: CsvColumnOrder.penzd,
      );

      expect(parsed.length, equals(4777));
      expect(parsed.first.id, equals('44'));
      expect(parsed.first.easting, closeTo(645514.9610, 0.0001));
      expect(parsed.first.northing, closeTo(811815.3070, 0.0001));
      expect(parsed.first.elevation, closeTo(170.3120, 0.0001));
      expect(parsed.first.code, equals('S'));

      final Map<String, int> codes = {};
      double minE = parsed.first.easting, maxE = minE;
      double minN = parsed.first.northing, maxN = minN;
      double minZ = parsed.first.elevation, maxZ = minZ;

      for (final pt in parsed) {
        codes[pt.code] = (codes[pt.code] ?? 0) + 1;
        if (pt.easting < minE) minE = pt.easting;
        if (pt.easting > maxE) maxE = pt.easting;
        if (pt.northing < minN) minN = pt.northing;
        if (pt.northing > maxN) maxN = pt.northing;
        if (pt.elevation < minZ) minZ = pt.elevation;
        if (pt.elevation > maxZ) maxZ = pt.elevation;
      }

      expect(codes['S'], equals(4478));
      expect(codes['R'], equals(295));
      expect(codes['B'], equals(4));

      expect(minE, closeTo(645514.961, 0.001));
      expect(maxE, closeTo(645843.396, 0.001));
      expect(minN, closeTo(811693.951, 0.001));
      expect(maxN, closeTo(811983.297, 0.001));
      expect(minZ, closeTo(160.361, 0.001));
      expect(maxZ, closeTo(175.457, 0.001));
    });
  });
}
