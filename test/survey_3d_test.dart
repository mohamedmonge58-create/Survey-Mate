import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_mate/core/diagram/models/diagram_data.dart';
import 'package:survey_mate/core/diagram/engine/diagram_builder.dart';

void main() {
  group('Professional 3D Surveying Model & Perspective Projection Tests', () {
    test('1. Modifying Z elevation changes 3D projected point depth and offset',
        () {
      final inputs1 = {'bm': 100.0, 'bs': 1.0, 'fs': 0.5};
      final diagram =
          DiagramBuilder.buildDiagram(toolId: 'level_hi', inputs: inputs1);

      expect(diagram.supports3D, isTrue);

      const size = Size(400, 300);
      final trans = Perspective3DTransformer(
          bounds: diagram.bounds, size: size, yawRad: 0.5, pitchRad: -0.3);

      final ptBM = diagram.points.firstWhere((p) => p.id == 'bm');
      final ptInst = diagram.points.firstWhere((p) => p.id == 'inst');

      expect(ptBM.z, equals(100.0));
      expect(ptInst.z, equals(101.0)); // H.I = 100 + 1.0

      final projBM = trans.project(ptBM.x, ptBM.y, ptBM.z);
      final projInst = trans.project(ptInst.x, ptInst.y, ptInst.z);

      // Higher elevation Z produces higher screen Y offset in 3D projection
      expect(projBM.offset.dy, isNot(equals(projInst.offset.dy)));
    });

    test(
        '2. Camera Yaw and Pitch rotation changes 2D projection without altering 3D physical data',
        () {
      final inputs = {'side_a': 30.0, 'side_b': 40.0, 'side_c': 50.0};
      final diagram =
          DiagramBuilder.buildDiagram(toolId: 'triangle_area', inputs: inputs);

      expect(diagram.isValid, isTrue);
      final pC = diagram.points.firstWhere((p) => p.id == 'C');

      const size = Size(500, 400);
      final transCamera1 = Perspective3DTransformer(
          bounds: diagram.bounds, size: size, yawRad: 0.0, pitchRad: 0.0);
      final transCamera2 = Perspective3DTransformer(
          bounds: diagram.bounds, size: size, yawRad: 1.2, pitchRad: -0.6);

      final proj1 = transCamera1.project(pC.x, pC.y, pC.z);
      final proj2 = transCamera2.project(pC.x, pC.y, pC.z);

      // Camera orientation alters screen pixel projections
      expect(proj1.offset, isNot(equals(proj2.offset)));

      // Physical 3D coordinates in diagram model remain untouched
      expect(pC.z, equals(15.0));
      expect(pC.x, closeTo(32.0, 0.001));
    });

    test('3. 3D point labels match actual input/calculated elevations Z', () {
      final inputs = {'bm': 100.0, 'bs': 1.45, 'fs': 0.85};
      final diagram =
          DiagramBuilder.buildDiagram(toolId: 'level_hi', inputs: inputs);

      expect(diagram.isValid, isTrue);
      final pBM = diagram.points.firstWhere((p) => p.id == 'bm');
      final pTarget = diagram.points.firstWhere((p) => p.id == 'target');

      expect(pBM.z, equals(100.0));
      expect(pTarget.z, closeTo(100.6, 0.001));
    });

    test('4. Earthwork volume 3D prism polygons contain Z depth for 3D faces',
        () {
      final inputs = {'a1': 40.0, 'a2': 60.0, 'length': 30.0};
      final diagram =
          DiagramBuilder.buildDiagram(toolId: 'avg_end_area', inputs: inputs);

      expect(diagram.isValid, isTrue);
      expect(diagram.polygons.isNotEmpty, isTrue);
      expect(diagram.polygons.first.is3DFace, isTrue);
    });
  });
}
