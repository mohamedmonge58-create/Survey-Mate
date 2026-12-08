import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/cad_entity_model.dart';

class CadCoordinateTransformer {
  /// Converts OCS (Object Coordinate System) to WCS (World Coordinate System) using Autodesk Arbitrary Axis Algorithm.
  static Vector3D ocsToWcs(Vector3D ocsPoint, Vector3D n) {
    if ((n.x - 0).abs() < 1e-6 && (n.y - 0).abs() < 1e-6 && (n.z - 1.0).abs() < 1e-6) {
      return ocsPoint;
    }

    Vector3D ax;
    if (n.x.abs() < 1 / 64.0 && n.y.abs() < 1 / 64.0) {
      ax = Vector3D(-n.z, 0, n.x); // Cross product (0, 1, 0) x N
    } else {
      ax = Vector3D(-n.y, n.x, 0); // Cross product (0, 0, 1) x N
    }

    final double lenAx = math.sqrt(ax.x * ax.x + ax.y * ax.y + ax.z * ax.z);
    final double safeLenAx = lenAx < 1e-9 ? 1.0 : lenAx;
    final Vector3D xOcs = Vector3D(ax.x / safeLenAx, ax.y / safeLenAx, ax.z / safeLenAx);

    // Y_ocs = N x X_ocs
    final Vector3D yOcs = Vector3D(
      n.y * xOcs.z - n.z * xOcs.y,
      n.z * xOcs.x - n.x * xOcs.z,
      n.x * xOcs.y - n.y * xOcs.x,
    );

    return Vector3D(
      ocsPoint.x * xOcs.x + ocsPoint.y * yOcs.x + ocsPoint.z * n.x,
      ocsPoint.x * xOcs.y + ocsPoint.y * yOcs.y + ocsPoint.z * n.y,
      ocsPoint.x * xOcs.z + ocsPoint.y * yOcs.z + ocsPoint.z * n.z,
    );
  }

  /// Safely calculates drawing extents centering and scaling inside a viewport rect, handling zero-width/height extents safely.
  static ({
    double offsetX,
    double offsetY,
    double scale,
    double drawingW,
    double drawingH,
  }) calculateCenteredBounds({
    required Vector3D minBounds,
    required Vector3D maxBounds,
    required Rect viewportRect,
    double marginPx = 30.0,
  }) {
    double minX = minBounds.x;
    double maxX = maxBounds.x;
    double minY = minBounds.y;
    double maxY = maxBounds.y;

    if ((maxX - minX).abs() < 1e-4) {
      minX -= 50.0;
      maxX += 50.0;
    }
    if ((maxY - minY).abs() < 1e-4) {
      minY -= 50.0;
      maxY += 50.0;
    }

    final double rangeX = (maxX - minX).abs() < 1e-6 ? 1.0 : (maxX - minX);
    final double rangeY = (maxY - minY).abs() < 1e-6 ? 1.0 : (maxY - minY);

    final double availW = math.max(10.0, viewportRect.width - (marginPx * 2));
    final double availH = math.max(10.0, viewportRect.height - (marginPx * 2));

    final double scaleX = availW / rangeX;
    final double scaleY = availH / rangeY;
    final double scale = math.min(scaleX, scaleY);

    final double drawingW = rangeX * scale;
    final double drawingH = rangeY * scale;

    final double offsetX = viewportRect.left + (viewportRect.width - drawingW) / 2.0;
    final double offsetY = viewportRect.top + (viewportRect.height - drawingH) / 2.0;

    return (
      offsetX: offsetX,
      offsetY: offsetY,
      scale: scale,
      drawingW: drawingW,
      drawingH: drawingH,
    );
  }

  /// Calculates matrix to fit bounding box to canvas size preserving aspect ratio with 5% margin.
  static Matrix4 calculateZoomExtentsMatrix({
    required Vector3D minBounds,
    required Vector3D maxBounds,
    required Size canvasSize,
    double marginPercent = 0.05,
  }) {
    final bounds = calculateCenteredBounds(
      minBounds: minBounds,
      maxBounds: maxBounds,
      viewportRect: Rect.fromLTWH(0, 0, canvasSize.width, canvasSize.height),
      marginPx: canvasSize.width * marginPercent,
    );

    return Matrix4.identity()
      ..translate(bounds.offsetX, bounds.offsetY + bounds.drawingH)
      ..scale(bounds.scale, -bounds.scale, 1.0); // Flip Y for standard CAD Cartesian orientation
  }

  /// Maps CAD WCS coordinates to viewport screen offset.
  static Offset wcsToViewport({
    required Vector3D wcsPoint,
    required Matrix4 transformMatrix,
  }) {
    final Matrix4 m = transformMatrix;
    final double x = m.storage[0] * wcsPoint.x + m.storage[4] * wcsPoint.y + m.storage[12];
    final double y = m.storage[1] * wcsPoint.x + m.storage[5] * wcsPoint.y + m.storage[13];
    return Offset(x, y);
  }

  /// Reversibly maps screen pixel offset back to exact CAD WCS coordinates.
  static Vector3D viewportToWcs({
    required Offset screenPoint,
    required Matrix4 transformMatrix,
    double defaultZ = 0.0,
  }) {
    final Matrix4 inv = Matrix4.tryInvert(transformMatrix) ?? Matrix4.identity();
    final double x = inv.storage[0] * screenPoint.dx + inv.storage[4] * screenPoint.dy + inv.storage[12];
    final double y = inv.storage[1] * screenPoint.dx + inv.storage[5] * screenPoint.dy + inv.storage[13];
    return Vector3D(x, y, defaultZ);
  }

  /// Calculates bounding box for rotated text around an insertion point.
  static Rect calculateRotatedTextBounds({
    required Offset position,
    required double width,
    required double height,
    required double rotationRad,
  }) {
    if (rotationRad == 0.0) {
      return Rect.fromLTWH(position.dx, position.dy, width, height);
    }
    final double cosA = math.cos(-rotationRad).abs();
    final double sinA = math.sin(-rotationRad).abs();
    final double rotW = width * cosA + height * sinA;
    final double rotH = width * sinA + height * cosA;
    return Rect.fromCenter(
      center: Offset(position.dx + width / 2, position.dy + height / 2),
      width: rotW,
      height: rotH,
    );
  }
}
