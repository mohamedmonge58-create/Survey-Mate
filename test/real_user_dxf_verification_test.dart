import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/entities/pdf_cad_drawing_entity.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/models/cad_camera_state.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/models/cad_entity_model.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/models/cad_feature_model.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/services/cad_feature_recognizer.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/services/dwg_dxf_parser_engine.dart';
import 'package:survey_mate/features/pdf_to_cad/presentation/pages/survey_drawing_viewer_page.dart';

void main() {
  group('Real User DXF File Verification Test (ACAD-point26-9-2026 - Copy-Model_converted.dxf)', () {
    const filePath = r'C:\Users\HP - Z440\Downloads\ACAD-point26-9-2026 - Copy-Model_converted.dxf';

    test('1. Parses real user DXF file and extracts all 9 entities without data loss', () {
      final file = File(filePath);
      expect(file.existsSync(), isTrue, reason: 'Real DXF file must exist at $filePath');

      final content = file.readAsStringSync();
      final doc = DwgDxfParserEngine.parseDxfFileContent(content, fileName: 'ACAD-point26-9-2026 - Copy-Model_converted.dxf');

      // Verify AST document properties
      expect(doc.entities.length, equals(9));
      expect(doc.unsupportedEntities.length, equals(0));
      expect(doc.acadVersion, equals('AC1015'));

      // Check entity types count
      final pointCount = doc.entities.values.where((e) => e.type == CadEntityType.point).length;
      final textCount = doc.entities.values.where((e) => e.type == CadEntityType.text).length;
      final polylineCount = doc.entities.values.where((e) => e.type == CadEntityType.lwpolyline).length;

      expect(pointCount, equals(2));
      expect(textCount, equals(6));
      expect(polylineCount, equals(1));

      // Verify coordinate ranges & bounds
      expect(doc.minBounds.x, closeTo(2000.0, 0.01));
      expect(doc.minBounds.y, closeTo(999.20, 0.01));
      expect(doc.maxBounds.x, closeTo(2026.05, 0.01));
      expect(doc.maxBounds.y, closeTo(1015.80, 0.01));

      // Verify point & text content
      final textTexts = doc.entities.values
          .where((e) => e.type == CadEntityType.text)
          .map((e) => e.textContent)
          .toList();

      expect(textTexts.contains('DWG_PT_001'), isTrue);
      expect(textTexts.contains('Z:100.000'), isTrue);
      expect(textTexts.contains('DWG_STN'), isTrue);
      expect(textTexts.contains('DWG_PT_002'), isTrue);
      expect(textTexts.contains('Z:101.200'), isTrue);
      expect(textTexts.contains('DWG_POINT'), isTrue);
    });

    test('2. Intelligent Feature Recognizer classifies survey points & survey station alignment', () {
      final file = File(filePath);
      final content = file.readAsStringSync();
      final doc = DwgDxfParserEngine.parseDxfFileContent(content, fileName: 'ACAD-point26-9-2026 - Copy-Model_converted.dxf');

      final featureDoc = CadFeatureRecognizer.analyzeDocument(document: doc);

      expect(featureDoc.features.length, equals(9));

      final surveyPointFeatures = featureDoc.features.values
          .where((f) => f.category == CadFeatureCategory.surveyPoint)
          .toList();

      expect(surveyPointFeatures.length, equals(2));
      expect(surveyPointFeatures.first.easting, closeTo(2000.0, 0.01));
      expect(surveyPointFeatures.first.elevation, equals(100.0));

      // Connecting linework between survey stations is correctly classified as surveyAlignment (NOT falsely as a road!)
      final surveyAlignFeatures = featureDoc.features.values
          .where((f) => f.category == CadFeatureCategory.surveyAlignment)
          .toList();

      expect(surveyAlignFeatures.length, equals(1));
      expect(surveyAlignFeatures.first.reasons.any((r) => r.contains('survey station layer')), isTrue);
    });

    testWidgets('3. AutoCADCanvasPainter renders real user DXF entities on Flutter Canvas without throwing', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));

      final file = File(filePath);
      final content = file.readAsStringSync();
      final doc = DwgDxfParserEngine.parseDxfFileContent(content, fileName: 'ACAD-point26-9-2026 - Copy-Model_converted.dxf');
      final featureDoc = CadFeatureRecognizer.analyzeDocument(document: doc);

      final drawing = PdfCadDrawingEntity(
        id: 'real_dxf_1',
        fileName: 'ACAD-point26-9-2026 - Copy-Model_converted.dxf',
        filePath: filePath,
      );

      final cameraState = CadCameraState(minBounds: doc.minBounds, maxBounds: doc.maxBounds);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustomPaint(
              size: const Size(800, 1200),
              painter: AutoCADCanvasPainter(
                drawing: drawing,
                cadDocument: doc,
                featureDoc: featureDoc,
                isSmartMode: true,
                cameraState: cameraState,
                annotations: const [],
                tempPoints: const [],
                showCadGrid: true,
                showOriginalPaperSheet: false,
                visualStyle: CadVisualStyle.wireframe2D,
                isDark: true,
              ),
            ),
          ),
        ),
      );

      expect(find.byType(CustomPaint), findsAtLeastNWidgets(1));
    });
  });

  group('Binary DWG (GSAT.dwg) -> DXF Conversion & Recognition Test', () {
    const gsatDxfPath = r'C:\Monge\survey_mate\tools\libredwg\GSAT_real.dxf';

    test('1. Parses real converted GSAT_real.dxf file from GSAT.dwg binary', () {
      final file = File(gsatDxfPath);
      expect(file.existsSync(), isTrue, reason: 'Converted GSAT_real.dxf must exist at $gsatDxfPath');

      final content = file.readAsStringSync();
      final doc = DwgDxfParserEngine.parseDxfFileContent(content, fileName: 'GSAT_real.dxf');

      expect(doc, isNotNull);
      expect(doc.entities.length, greaterThan(100), reason: 'GSAT drawing contains over 100 entities');
      
      final pointCount = doc.entities.values.where((e) => e.type == CadEntityType.point).length;
      final textCount = doc.entities.values.where((e) => e.type == CadEntityType.text || e.type == CadEntityType.mtext).length;

      expect(pointCount, greaterThan(0), reason: 'Must find survey points in GSAT drawing');
      expect(textCount, greaterThan(0), reason: 'Must find text annotations in GSAT drawing');

      final featureDoc = CadFeatureRecognizer.analyzeDocument(document: doc);
      expect(featureDoc.features.length, greaterThan(100));
    });

    testWidgets('2. AutoCADCanvasPainter renders GSAT drawing without exceptions', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));

      final file = File(gsatDxfPath);
      final content = file.readAsStringSync();
      final doc = DwgDxfParserEngine.parseDxfFileContent(content, fileName: 'GSAT_real.dxf');
      final featureDoc = CadFeatureRecognizer.analyzeDocument(document: doc);

      final drawing = PdfCadDrawingEntity(
        id: 'gsat_1',
        fileName: 'GSAT_real.dxf',
        filePath: gsatDxfPath,
      );

      final cameraState = CadCameraState(minBounds: doc.minBounds, maxBounds: doc.maxBounds);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustomPaint(
              size: const Size(1200, 800),
              painter: AutoCADCanvasPainter(
                drawing: drawing,
                cadDocument: doc,
                featureDoc: featureDoc,
                isSmartMode: true,
                cameraState: cameraState,
                annotations: const [],
                tempPoints: const [],
                showCadGrid: true,
                showOriginalPaperSheet: false,
                visualStyle: CadVisualStyle.wireframe2D,
                isDark: true,
              ),
            ),
          ),
        ),
      );

      expect(find.byType(CustomPaint), findsAtLeastNWidgets(1));
    });
  });
}
