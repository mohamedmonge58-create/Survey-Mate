import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/entities/drawing_annotation_entity.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/entities/pdf_cad_drawing_entity.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/services/survey_drawing_viewer_service.dart';
import 'package:survey_mate/features/pdf_to_cad/presentation/pages/survey_drawing_viewer_page.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Survey Drawing Viewer Unit & Widget Tests', () {
    test('1. Scale calibration computes metersPerPixel factor correctly', () {
      final res = SurveyDrawingViewerService.calibrateScale(
        p1: const Offset(0, 0),
        p2: const Offset(100, 0),
        realDistanceMeters: 5.0,
      );

      expect(res.metersPerPixel, equals(0.05));
      expect(res.pixelsPerMeter, equals(20.0));
    });

    test('2. Polygon area calculation on canvas returns square meters', () {
      final points = [
        const Offset(0, 0),
        const Offset(100, 0),
        const Offset(100, 100),
        const Offset(0, 100),
      ];

      final area = SurveyDrawingViewerService.calculatePolygonAreaMeters(
        points: points,
        metersPerPixel: 0.1,
      );

      expect(area, greaterThan(0.0));
      expect(area, closeTo(100.0, 0.001)); // 10m x 10m = 100m²
    });

    test('3. UndoRedoStackManager manages state history correctly', () {
      final manager = UndoRedoStackManager<DrawingAnnotationEntity>();
      final state1 = [
        const DrawingAnnotationEntity(
          id: 'a1',
          type: AnnotationType.point,
          title: 'P1',
          pixelPoints: [Offset(10, 10)],
        ),
      ];

      manager.pushState(state1);
      expect(manager.canUndo, isTrue);

      final undone = manager.undo(state1);
      expect(undone, isNotNull);
      expect(undone!.length, equals(1));
    });

    testWidgets('4. SurveyDrawingViewerPage renders CAD viewport and toolbar',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      const drawing = PdfCadDrawingEntity(
        id: 'dwg_101',
        fileName: 'test_drawing.pdf',
        filePath: '/test.pdf',
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: SurveyDrawingViewerPage(drawing: drawing),
        ),
      );

      expect(find.byType(CustomPaint), findsAtLeastNWidgets(1));
      expect(find.byType(GestureDetector), findsAtLeastNWidgets(1));
    });
  });
}
