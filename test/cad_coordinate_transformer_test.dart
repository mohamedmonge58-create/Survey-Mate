import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/models/cad_entity_model.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/services/cad_coordinate_transformer.dart';

void main() {
  group('CAD Coordinate Transformer Suite Unit Tests', () {
    test('1. Reversible WCS to Viewport to WCS round-trip coordinate accuracy',
        () {
      final transformMatrix = CadCoordinateTransformer.calculateZoomExtentsMatrix(
        minBounds: const Vector3D(500000, 2700000, 0),
        maxBounds: const Vector3D(501000, 2701000, 100),
        canvasSize: const Size(800, 1200),
      );

      const Vector3D originalCadPoint =
          Vector3D(500500.1234, 2700600.5678, 25.5);

      final Offset screenPx = CadCoordinateTransformer.wcsToViewport(
        wcsPoint: originalCadPoint,
        transformMatrix: transformMatrix,
      );

      final Vector3D recoveredCadPoint = CadCoordinateTransformer.viewportToWcs(
        screenPoint: screenPx,
        transformMatrix: transformMatrix,
        defaultZ: 25.5,
      );

      expect((recoveredCadPoint.x - originalCadPoint.x).abs(),
          lessThan(0.0001));
      expect((recoveredCadPoint.y - originalCadPoint.y).abs(),
          lessThan(0.0001));
      expect(recoveredCadPoint.z, equals(25.5));
    });

    test('2. OCS to WCS Arbitrary Axis Algorithm preserves coordinates', () {
      const Vector3D ocsPoint = Vector3D(10.0, 20.0, 0.0);
      const Vector3D standardExtrusion = Vector3D(0.0, 0.0, 1.0);

      final Vector3D wcsPoint = CadCoordinateTransformer.ocsToWcs(
        ocsPoint,
        standardExtrusion,
      );

      expect(wcsPoint.x, equals(10.0));
      expect(wcsPoint.y, equals(20.0));
      expect(wcsPoint.z, equals(0.0));
    });
  });
}
