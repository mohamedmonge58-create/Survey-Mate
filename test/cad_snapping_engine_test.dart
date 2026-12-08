import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/models/cad_document_model.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/models/cad_entity_model.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/services/cad_snapping_engine.dart';

void main() {
  group('CAD OSNAP Snapping Engine Suite Unit Tests', () {
    test('1. Endpoint and Midpoint snapping returns exact CAD coordinates', () {
      final doc = CadDocumentModel(
        fileName: 'snap_test.dxf',
        filePath: '/tmp/snap_test.dxf',
        entities: {
          'h_1': const CadEntityModel(
            handle: 'h_1',
            type: CadEntityType.line,
            layerName: 'ROAD',
            points: [Vector3D(0, 0, 0), Vector3D(100, 0, 0)],
          ),
        },
      );

      final matrix = Matrix4.identity();

      // Touch near endpoint (100, 0)
      final snapEndpoint = CadSnappingEngine.findSnapCandidate(
        touchScreenPos: const Offset(98, 2),
        document: doc,
        transformMatrix: matrix,
        pixelTolerance: 15.0,
      );

      expect(snapEndpoint, isNotNull);
      expect(snapEndpoint!.mode, equals(SnapMode.endpoint));
      expect(snapEndpoint.cadPosition.x, equals(100.0));
      expect(snapEndpoint.cadPosition.y, equals(0.0));

      // Touch near midpoint (50, 0)
      final snapMidpoint = CadSnappingEngine.findSnapCandidate(
        touchScreenPos: const Offset(49, 1),
        document: doc,
        transformMatrix: matrix,
        pixelTolerance: 15.0,
      );

      expect(snapMidpoint, isNotNull);
      expect(snapMidpoint!.mode, equals(SnapMode.midpoint));
      expect(snapMidpoint.cadPosition.x, equals(50.0));
    });

    test('2. Line-Line Geometric Intersection snapping finds exact intersection', () {
      final doc = CadDocumentModel(
        fileName: 'inter_test.dxf',
        filePath: '/tmp/inter_test.dxf',
        entities: {
          'line_1': const CadEntityModel(
            handle: 'line_1',
            type: CadEntityType.line,
            layerName: '0',
            points: [Vector3D(0, 0, 0), Vector3D(100, 100, 0)],
          ),
          'line_2': const CadEntityModel(
            handle: 'line_2',
            type: CadEntityType.line,
            layerName: '0',
            points: [Vector3D(0, 80, 0), Vector3D(120, 20, 0)],
          ),
        },
      );

      final matrix = Matrix4.identity();

      final snapInter = CadSnappingEngine.findSnapCandidate(
        touchScreenPos: const Offset(53, 53),
        document: doc,
        transformMatrix: matrix,
        pixelTolerance: 15.0,
      );

      expect(snapInter, isNotNull);
      expect(snapInter!.mode, equals(SnapMode.intersection));
      expect((snapInter.cadPosition.x - 53.3333).abs(), lessThan(0.001));
      expect((snapInter.cadPosition.y - 53.3333).abs(), lessThan(0.001));
    });
  });
}
