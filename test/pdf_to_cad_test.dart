import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/entities/control_point_entity.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/entities/pdf_cad_drawing_entity.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/services/pdf_cad_converter_service.dart';
import 'package:survey_mate/features/pdf_to_cad/presentation/pages/pdf_to_cad_main_page.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Survey Drawing & PDF to CAD Module Unit & Widget Tests', () {
    test(
        '1. Helmert 2D Affine Calibration Engine computes scale, rotation, and RMS error',
        () {
      final controlPoints = [
        const ControlPointEntity(
          id: 'cp_1',
          name: 'CP-1',
          pixelOffset: Offset(100, 100),
          easting: 500100.0,
          northing: 2700100.0,
          elevation: 100.0,
        ),
        const ControlPointEntity(
          id: 'cp_2',
          name: 'CP-2',
          pixelOffset: Offset(200, 100),
          easting: 500200.0,
          northing: 2700100.0,
          elevation: 105.0,
        ),
      ];

      final result =
          PdfCadConverterService.calibrateDrawing(controlPoints: controlPoints);

      // Verify exact mathematical outputs for 100px = 100m horizontal line
      expect(result.scaleFactor, closeTo(1.0, 0.001));
      expect(result.rotationAngleRad, closeTo(0.0, 0.001));
      expect(result.translationX, closeTo(500000.0, 0.001));
      expect(result.translationY, closeTo(2700000.0, 0.001));
      expect(result.rmsError, closeTo(0.0, 0.001));

      // Test point transformation at Pixel (150, 150) -> Expected E: 500150.000, N: 2700150.000
      final easting = PdfCadConverterService.transformPixelToEasting(
        px: 150,
        py: 150,
        scale: result.scaleFactor,
        theta: result.rotationAngleRad,
        tE: result.translationX,
        tN: result.translationY,
      );
      final northing = PdfCadConverterService.transformPixelToNorthing(
        px: 150,
        py: 150,
        scale: result.scaleFactor,
        theta: result.rotationAngleRad,
        tE: result.translationX,
        tN: result.translationY,
      );

      expect(easting, closeTo(500150.0, 0.001));
      expect(northing, closeTo(2700150.0, 0.001));
    });

    test('2. DXF CAD Format Generator outputs valid AutoCAD DXF structure', () {
      const drawing = PdfCadDrawingEntity(
        id: 'dwg_test',
        fileName: 'test_drawing.pdf',
        filePath: '/test.pdf',
        extractedElements: [
          ExtractedVectorElement(
            id: 'v1',
            type: PdfVectorType.point,
            label: 'P101',
            points: [Offset(10, 10)],
            easting: 500100.0,
            northing: 2700100.0,
            elevation: 50.0,
          ),
        ],
      );

      final dxfOutput =
          PdfCadConverterService.generateDxfFormat(drawing: drawing);

      expect(dxfOutput, contains('SECTION'));
      expect(dxfOutput, contains('ENTITIES'));
      expect(dxfOutput, contains('SURVEY_POINTS'));
      expect(dxfOutput, contains('P101'));
      expect(dxfOutput, contains('EOF'));
    });

    test('3. CSV Data Exporter generates structured coordinates table', () {
      const drawing = PdfCadDrawingEntity(
        id: 'dwg_test',
        fileName: 'test_drawing.pdf',
        filePath: '/test.pdf',
        extractedElements: [
          ExtractedVectorElement(
            id: 'v1',
            type: PdfVectorType.point,
            label: 'P101',
            points: [Offset(10, 10)],
            easting: 500100.0,
            northing: 2700100.0,
            elevation: 50.0,
          ),
        ],
      );

      final csvOutput =
          PdfCadConverterService.generateCsvData(drawing: drawing);

      expect(
          csvOutput,
          contains(
              'Point_ID,Easting,Northing,Elevation,Code,Confidence,Status'));
      expect(csvOutput, contains('500100.000'));
      expect(csvOutput, contains('2700100.000'));
    });

    testWidgets('4. PdfToCadMainPage renders module dashboard correctly',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      await tester.pumpWidget(
        const MaterialApp(
          home: PdfToCadMainPage(),
        ),
      );

      expect(find.text('Survey Drawing & PDF to CAD'), findsOneWidget);
      expect(find.text('رفع واختيار اللوحة المساحية'), findsAtLeastNWidgets(1));
      expect(find.text('1. عارض اللوحة المساحية واستخراج الإحداثيات'), findsOneWidget);
      expect(
          find.text('2. معايرة الإحداثيات (2D Helmert Transformation)'), findsOneWidget);
      expect(find.text('3. إسقاط اللوحة على الخريطة الميدانية'),
          findsOneWidget);
    });
  });
}
