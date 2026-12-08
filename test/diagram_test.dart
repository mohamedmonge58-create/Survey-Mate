import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_mate/core/diagram/models/diagram_data.dart';
import 'package:survey_mate/core/diagram/engine/diagram_builder.dart';

void main() {
  group('Comprehensive Surveying Diagram & Geometric Engine Tests', () {
    test('1. Right Triangle (30, 40, 50 meters) geometry and dimensions', () {
      // Triangle SSS with a=30, b=40, c=50
      final inputs = {'side_a': 30.0, 'side_b': 40.0, 'side_c': 50.0};
      final diagram =
          DiagramBuilder.buildDiagram(toolId: 'triangle_area', inputs: inputs);

      expect(diagram.isValid, isTrue);

      final pA = diagram.points.firstWhere((p) => p.id == 'A');
      final pB = diagram.points.firstWhere((p) => p.id == 'B');
      final pC = diagram.points.firstWhere((p) => p.id == 'C');

      // Origin P_A = (0,0,0), P_B = (c=50, 0, 0)
      expect(pA.x, equals(0.0));
      expect(pA.y, equals(0.0));
      expect(pB.x, equals(50.0));

      // cos(A) = (1600 + 2500 - 900) / 4000 = 3200/4000 = 0.8
      // xC = b * cos(A) = 40 * 0.8 = 32.0
      // yC = b * sin(A) = 40 * 0.6 = 24.0
      expect(pC.x, closeTo(32.0, 0.001));
      expect(pC.y, closeTo(24.0, 0.001));

      final segC = diagram.segments
          .firstWhere((s) => s.start.id == 'A' && s.end.id == 'B');
      expect(segC.label, contains('50.0م'));
    });

    test(
        '2. Rectangle aspect ratio preservation across different width/height ratios',
        () {
      const bounds =
          DiagramBounds(minX: 0, maxX: 100, minY: 0, maxY: 10); // 10:1 ratio
      const canvasSize = Size(400, 200);

      final transformer = ViewportTransformer(
        bounds: bounds,
        size: canvasSize,
        padding: 20.0,
        preserveAspectRatio: true,
      );

      // Uniform scale factor MUST equal min(scaleX, scaleY)
      expect(transformer.scale,
          equals(math.min(transformer.scaleX, transformer.scaleY)));

      // P1(0,0) and P2(100,10)
      final p1 = transformer.transform(0, 0);
      final p2 = transformer.transform(100, 10);

      final screenWidth = (p2.dx - p1.dx).abs();
      final screenHeight = (p1.dy - p2.dy).abs();

      // Screen aspect ratio must equal physical aspect ratio (100:10 = 10:1)
      expect(screenWidth / screenHeight, closeTo(10.0, 0.001));
    });

    test('3. Positive and negative coordinate points handling', () {
      const p1 = DiagramPoint(id: 'p1', label: 'P1', x: -100.0, y: -50.0);
      const p2 = DiagramPoint(id: 'p2', label: 'P2', x: 200.0, y: 150.0);

      final bounds = DiagramBounds.fromPoints([p1, p2]);
      expect(bounds.minX, lessThanOrEqualTo(-100.0));
      expect(bounds.minY, lessThanOrEqualTo(-50.0));

      const canvasSize = Size(300, 300);
      final transformer = ViewportTransformer(bounds: bounds, size: canvasSize);

      final screenP1 = transformer.transform(-100.0, -50.0);
      final screenP2 = transformer.transform(200.0, 150.0);

      // Both screen points must lie inside valid canvas viewport
      expect(screenP1.dx, greaterThanOrEqualTo(0));
      expect(screenP1.dy, lessThanOrEqualTo(300));
      expect(screenP2.dx, lessThanOrEqualTo(300));
      expect(screenP2.dy, greaterThanOrEqualTo(0));
    });

    test(
        '4. Large coordinates (E:500000, N:2700000) and small geometries (0.05m)',
        () {
      // Large UTM coordinates
      final largeInputs = {
        'e1': 500000.0,
        'n1': 2700000.0,
        'dist': 100.0,
        'az': 45.0
      };
      final largeDiagram = DiagramBuilder.buildDiagram(
          toolId: 'polar_to_rect', inputs: largeInputs);
      expect(largeDiagram.isValid, isTrue);

      const canvasSize = Size(400, 400);
      final largeTrans =
          ViewportTransformer(bounds: largeDiagram.bounds, size: canvasSize);
      final pt = largeTrans.transform(500000.0, 2700000.0);
      expect(pt.dx.isFinite, isTrue);
      expect(pt.dy.isFinite, isTrue);

      // Tiny geometry (0.05m)
      final tinyInputs = {'side_a': 0.05, 'side_b': 0.05, 'side_c': 0.08};
      final tinyDiagram = DiagramBuilder.buildDiagram(
          toolId: 'triangle_area', inputs: tinyInputs);
      expect(tinyDiagram.isValid, isTrue);
    });

    test('5. Contradictory/Incomplete measurements produce validation errors',
        () {
      final impossibleInputs = {'side_a': 10.0, 'side_b': 10.0, 'side_c': 50.0};
      final diagram = DiagramBuilder.buildDiagram(
          toolId: 'triangle_area', inputs: impossibleInputs);

      expect(diagram.isValid, isFalse);
      expect(diagram.invalidReason, contains('المتباينة'));
    });

    test('6. Diagram updates automatically when an input changes', () {
      final initialInputs = {'bm': 100.0, 'bs': 1.0, 'fs': 0.5};
      final initialDiagram = DiagramBuilder.buildDiagram(
          toolId: 'level_hi', inputs: initialInputs);
      final initialHI =
          initialDiagram.points.firstWhere((p) => p.id == 'inst').z;
      expect(initialHI, equals(101.0));

      final updatedInputs = {'bm': 100.0, 'bs': 2.5, 'fs': 0.5};
      final updatedDiagram = DiagramBuilder.buildDiagram(
          toolId: 'level_hi', inputs: updatedInputs);
      final updatedHI =
          updatedDiagram.points.firstWhere((p) => p.id == 'inst').z;
      expect(updatedHI, equals(102.5));
    });

    test('7. Zooming/Scaling does not alter physical calculated results', () {
      final inputs = {'slope_dist': 120.0, 'zenith_angle': 15.0};
      final diagram =
          DiagramBuilder.buildDiagram(toolId: 'slope_to_horiz', inputs: inputs);

      const smallCanvas = Size(200, 100);
      const largeCanvas = Size(1000, 500);

      final transSmall =
          ViewportTransformer(bounds: diagram.bounds, size: smallCanvas);
      final transLarge =
          ViewportTransformer(bounds: diagram.bounds, size: largeCanvas);

      // Physical data in model remains untouched by canvas viewports
      expect(diagram.segments.first.label, contains('120.00م'));
      expect(transSmall.scale, isNot(equals(transLarge.scale)));
    });

    test('8. Ensure shape and labels remain bounded within viewport padding',
        () {
      final inputs = {'e1': 0.0, 'n1': 0.0, 'e2': 100.0, 'n2': 100.0};
      final diagram =
          DiagramBuilder.buildDiagram(toolId: 'inverse_coords', inputs: inputs);

      const padding = 30.0;
      const canvasSize = Size(300, 300);
      final transformer = ViewportTransformer(
          bounds: diagram.bounds, size: canvasSize, padding: padding);

      for (var p in diagram.points) {
        final screenPt = transformer.transform(p.x, p.y);
        expect(screenPt.dx, greaterThanOrEqualTo(padding - 0.01));
        expect(
            screenPt.dx, lessThanOrEqualTo(canvasSize.width - padding + 0.01));
        expect(screenPt.dy, greaterThanOrEqualTo(padding - 0.01));
        expect(
            screenPt.dy, lessThanOrEqualTo(canvasSize.height - padding + 0.01));
      }
    });
  });
}
