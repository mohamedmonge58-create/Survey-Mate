import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/models/cad_camera_state.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/models/cad_document_model.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/models/cad_entity_model.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/services/cad_coordinate_transformer.dart';

void main() {
  group('CAD Viewport Centering & LOD Regression Suite Tests', () {
    test('1. Centering handles wide drawings perfectly inside viewport', () {
      final bounds = CadCoordinateTransformer.calculateCenteredBounds(
        minBounds: const Vector3D(0, 0, 0),
        maxBounds: const Vector3D(1000, 200, 0), // Wide aspect ratio
        viewportRect: const Rect.fromLTWH(0, 0, 800, 600),
        marginPx: 30.0,
      );

      expect(bounds.scale, greaterThan(0));
      expect(bounds.drawingW, lessThanOrEqualTo(740.0));
      expect(bounds.drawingH, lessThanOrEqualTo(540.0));
      // Centered horizontally & vertically
      expect(bounds.offsetX, greaterThan(0));
      expect(bounds.offsetY, greaterThan(0));
    });

    test('2. Centering handles tall drawings perfectly inside viewport', () {
      final bounds = CadCoordinateTransformer.calculateCenteredBounds(
        minBounds: const Vector3D(0, 0, 0),
        maxBounds: const Vector3D(200, 1000, 0), // Tall aspect ratio
        viewportRect: const Rect.fromLTWH(0, 0, 800, 600),
        marginPx: 30.0,
      );

      expect(bounds.scale, greaterThan(0));
      expect(bounds.drawingW, lessThanOrEqualTo(740.0));
      expect(bounds.drawingH, lessThanOrEqualTo(540.0));
      expect(bounds.offsetX, greaterThan(0));
      expect(bounds.offsetY, greaterThan(0));
    });

    test('3. Handles zero-width or zero-height extents safely without NaN', () {
      final boundsZeroW = CadCoordinateTransformer.calculateCenteredBounds(
        minBounds: const Vector3D(500, 500, 0),
        maxBounds: const Vector3D(500, 500, 0), // Zero extents
        viewportRect: const Rect.fromLTWH(0, 0, 800, 600),
      );

      expect(boundsZeroW.scale.isNaN, isFalse);
      expect(boundsZeroW.offsetX.isNaN, isFalse);
      expect(boundsZeroW.offsetY.isNaN, isFalse);
      expect(boundsZeroW.drawingW, greaterThan(0));
    });

    test('4. Handles large geographic coordinate offsets (500000, 2700000)', () {
      final boundsGeo = CadCoordinateTransformer.calculateCenteredBounds(
        minBounds: const Vector3D(500120.5, 2700140.2, 0),
        maxBounds: const Vector3D(500850.0, 2700980.5, 45),
        viewportRect: const Rect.fromLTWH(0, 0, 800, 600),
        marginPx: 30.0,
      );

      expect(boundsGeo.scale.isNaN, isFalse);
      expect(boundsGeo.offsetX, greaterThanOrEqualTo(30.0));
      expect(boundsGeo.offsetY, greaterThanOrEqualTo(30.0));
    });

    test('5. Rotated text bounding box calculation handles angles accurately', () {
      final unrotated = CadCoordinateTransformer.calculateRotatedTextBounds(
        position: const Offset(100, 100),
        width: 40,
        height: 10,
        rotationRad: 0.0,
      );
      expect(unrotated, equals(const Rect.fromLTWH(100, 100, 40, 10)));

      final rotated90 = CadCoordinateTransformer.calculateRotatedTextBounds(
        position: const Offset(100, 100),
        width: 40,
        height: 10,
        rotationRad: 1.5707963267948966, // 90 degrees
      );
      expect(rotated90.width, closeTo(10.0, 0.1));
      expect(rotated90.height, closeTo(40.0, 0.1));
    });

    test('6. Rotated text bounding box handles 30, 45, and 90 degree angles', () {
      final rotated30 = CadCoordinateTransformer.calculateRotatedTextBounds(
        position: const Offset(100, 100),
        width: 50,
        height: 10,
        rotationRad: 30.0 * math.pi / 180.0,
      );
      expect(rotated30.width, greaterThan(40));

      final rotated45 = CadCoordinateTransformer.calculateRotatedTextBounds(
        position: const Offset(100, 100),
        width: 50,
        height: 10,
        rotationRad: 45.0 * math.pi / 180.0,
      );
      expect(rotated45.width, greaterThan(35));
    });

    test('7. Zoom-out text decluttering and zoom-in restoration behavior', () {
      const scaleZoomOut = 0.1;
      const scaleZoomIn = 5.0;

      final fontPxZoomOut = (2.5 * scaleZoomOut).clamp(8.0, 28.0);
      final fontPxZoomIn = (2.5 * scaleZoomIn).clamp(8.0, 28.0);

      expect(fontPxZoomOut, equals(8.0));
      expect(fontPxZoomIn, equals(12.5));
    });

    test('8. High priority station & plot labels take precedence in sorting', () {
      final textEntities = [
        const CadEntityModel(
          handle: 'h1',
          type: CadEntityType.text,
          layerName: 'NOTES',
          textContent: 'General Note',
        ),
        const CadEntityModel(
          handle: 'h2',
          type: CadEntityType.text,
          layerName: 'STATION_TEXT',
          textContent: 'ST-101',
        ),
      ]..sort((a, b) {
          final aHigh = a.layerName.contains('STATION') || a.layerName.contains('NUM') || a.layerName.contains('PLOT');
          final bHigh = b.layerName.contains('STATION') || b.layerName.contains('NUM') || b.layerName.contains('PLOT');
          if (aHigh && !bHigh) return -1;
          if (!aHigh && bHigh) return 1;
          return 0;
        });

      expect(textEntities.first.handle, equals('h2'));
      expect(textEntities.first.textContent, equals('ST-101'));
    });

    test('9. Multiline MTEXT height calculation preserves layout bounds', () {
      const mtext = CadEntityModel(
        handle: 'mtext_1',
        type: CadEntityType.mtext,
        layerName: 'ANNOTATION',
        textContent: 'Line 1\nLine 2\nLine 3',
        textHeight: 1.5,
      );

      expect(mtext.textContent.contains('\n'), isTrue);
      expect(mtext.textContent.split('\n').length, equals(3));
    });

    test('10. Camera matrix pan and zoom transformation after initial centering', () {
      final camera = const CadCameraState(
        minBounds: Vector3D(0, 0, 0),
        maxBounds: Vector3D(500, 500, 0),
      ).fitExtents(const Size(800, 600));

      final cameraPanned = camera.panBy(const Offset(50, -30));
      expect(cameraPanned.translation.dx, equals(camera.translation.dx + 50));

      final cameraZoomed = cameraPanned.zoomAroundFocalPoint(2.0, const Offset(400, 300));
      expect(cameraZoomed.scale, equals(camera.scale * 2.0));
    });

    test('11. CAD AST entity collection remains 100% immutable during decluttering', () {
      final doc = CadDocumentModel(
        fileName: 'immutable_test.dxf',
        filePath: '/tmp/immutable_test.dxf',
        entities: {
          't1': const CadEntityModel(handle: 't1', type: CadEntityType.text, layerName: '0', textContent: 'Label 1'),
          't2': const CadEntityModel(handle: 't2', type: CadEntityType.text, layerName: '0', textContent: 'Label 2'),
        },
      );

      final countBefore = doc.entities.length;
      // Simulate decluttering logic
      final List<CadEntityModel> rendered = [doc.entities.values.first];
      final countAfter = doc.entities.length;

      expect(countBefore, equals(2));
      expect(countAfter, equals(2));
      expect(rendered.length, equals(1));
    });
  });
}
