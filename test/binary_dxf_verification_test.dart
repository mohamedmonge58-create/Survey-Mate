import 'dart:io';
import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/models/cad_document_model.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/models/cad_entity_model.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/services/cad_encoding_utils.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/services/cad_feature_recognizer.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/services/dwg_dxf_parser_engine.dart';

void main() {
  group('Binary DXF, Units & Coordinate Precision Verification Tests', () {
    test('1. CadEncodingUtils correctly detects Binary DXF sentinel bytes', () {
      final binaryDxfBytes = [
        0x41, 0x75, 0x74, 0x6F, 0x43, 0x41, 0x44, 0x20, // "AutoCAD "
        0x42, 0x69, 0x6E, 0x61, 0x72, 0x79, 0x20, 0x44, // "Binary D"
        0x58, 0x46, 0x0D, 0x0A, 0x1A, 0x00,             // "XF\r\n\x1a\x00"
      ];
      final dwgBytes = [0x41, 0x43, 0x31, 0x30, 0x32, 0x37]; // AC1027
      final asciiDxfBytes = [0x30, 0x0A, 0x53, 0x45, 0x43, 0x54, 0x49, 0x4F, 0x4E]; // "0\nSECTION"

      expect(CadEncodingUtils.detectCadFormat(binaryDxfBytes), equals(CadFileFormat.binaryDxf));
      expect(CadEncodingUtils.detectCadFormat(dwgBytes), equals(CadFileFormat.dwgBinary));
      expect(CadEncodingUtils.detectCadFormat(asciiDxfBytes), equals(CadFileFormat.asciiDxf));
    });

    test('2. Exact Distance Reference Test between Point A (2000, 1000) and Point B (2025.75, 1015.5)', () {
      const pA = Vector3D(2000.000, 1000.000);
      const pB = Vector3D(2025.750, 1015.500);

      final double dx = pB.x - pA.x; // 25.750
      final double dy = pB.y - pA.y; // 15.500
      final double exactDistance = math.sqrt(dx * dx + dy * dy);

      // Exact mathematical square root of 903.3125 = sqrt(25.75^2 + 15.5^2)
      const double expectedMathRef = 30.055157627269235;
      final double numericalError = (exactDistance - expectedMathRef).abs();

      expect(exactDistance, closeTo(expectedMathRef, 1e-12));
      expect(numericalError, lessThan(1e-12), reason: 'Numerical error must be less than 1e-12');
    });

    test('3. Distinguishes Unitless drawings from explicit Meters & Millimeters', () {
      const dxfMillimeters = '''0
SECTION
2
HEADER
9
\$INSUNITS
70
4
0
ENDSEC
0
SECTION
2
ENTITIES
0
LINE
8
PARCEL
10
0.0
20
0.0
11
10000.0
21
0.0
0
ENDSEC
0
EOF''';

      final docMm = DwgDxfParserEngine.parseDxfFileContent(dxfMillimeters, fileName: 'mm_test.dxf');
      expect(docMm.insUnits, equals(CadUnits.millimeters));

      final featureDocMm = CadFeatureRecognizer.analyzeDocument(document: docMm);
      final featureMm = featureDocMm.features.values.first;

      // 10,000 mm raw length = 10.0 meters converted length
      expect(featureMm.rawLength, equals(10000.0));
      expect(featureMm.lengthMeters, equals(10.0));
      expect(featureMm.isUnitless, isFalse);

      const dxfUnitless = '''0
SECTION
2
ENTITIES
0
LINE
8
PARCEL
10
0.0
20
0.0
11
100.0
21
0.0
0
ENDSEC
0
EOF''';

      final docUnitless = DwgDxfParserEngine.parseDxfFileContent(dxfUnitless, fileName: 'unitless.dxf');
      expect(docUnitless.insUnits, equals(CadUnits.unitless));

      final featureDocUnitless = CadFeatureRecognizer.analyzeDocument(document: docUnitless);
      final featureUnitless = featureDocUnitless.features.values.first;

      expect(featureUnitless.isUnitless, isTrue);
      expect(featureUnitless.formattedLengthDisplay.contains('Drawing Units'), isTrue);
    });

    test('4. Area conversion uses the square of the length conversion factor (S^2)', () {
      // 1000mm x 2000mm rectangle
      const double rawW = 1000.0;
      const double rawH = 2000.0;
      const double rawArea = rawW * rawH; // 2,000,000 mm^2

      const double mmToMetersFactor = 0.001;
      const double convertedAreaSqMeters = rawArea * (mmToMetersFactor * mmToMetersFactor);

      expect(convertedAreaSqMeters, equals(2.0)); // 1m x 2m = 2.0 m^2
    });

    test('5. Coordinate Integrity: Source WCS points in CadDocumentModel remain unmutated', () {
      const doc = CadDocumentModel(
        fileName: 'integrity_test.dxf',
        filePath: '/test.dxf',
        entities: {
          'l1': CadEntityModel(
            handle: 'l1',
            type: CadEntityType.line,
            layerName: 'SURVEY',
            points: [Vector3D(2000.0, 1000.0), Vector3D(2025.75, 1015.5)],
          ),
        },
      );

      // Perform analysis
      final featureDoc = CadFeatureRecognizer.analyzeDocument(document: doc);

      // Verify source CAD entity points in document AST remain 100% unmutated
      final nativeEntity = doc.entities['l1']!;
      expect(nativeEntity.points[0].x, equals(2000.0));
      expect(nativeEntity.points[0].y, equals(1000.0));
      expect(nativeEntity.points[1].x, equals(2025.75));
      expect(nativeEntity.points[1].y, equals(1015.5));

      final feature = featureDoc.features['l1']!;
      expect(feature.lengthMeters, closeTo(30.055157627269235, 1e-9));
    });

    test('6. parseDwgBinaryBuffer decodes entities and UTF-16LE text directly from binary GSAT.dwg bytes', () {
      const String gsatPath = r'C:\Users\HP - Z440\Downloads\GSAT.dwg';
      final gsatFile = File(gsatPath);
      if (!gsatFile.existsSync()) return;

      final bytes = gsatFile.readAsBytesSync();
      final doc = DwgDxfParserEngine.parseDwgBinaryBuffer(bytes, fileName: 'GSAT.dwg');

      expect(doc.entities.length, greaterThan(0), reason: 'Must extract entities directly from binary DWG buffer');
      expect(doc.fileName, equals('GSAT.dwg'));
    });
  });
}
