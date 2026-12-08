import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'cad_entity_model.dart';

class CadCameraState {
  final double scale;
  final Offset translation;
  final Rect viewportRect;
  final Vector3D minBounds;
  final Vector3D maxBounds;

  static const double minScaleLimit = 0.001;
  static const double maxScaleLimit = 500.0;

  const CadCameraState({
    this.scale = 1.0,
    this.translation = Offset.zero,
    this.viewportRect = Rect.zero,
    this.minBounds = const Vector3D(0, 0, 0),
    this.maxBounds = const Vector3D(500, 500, 0),
  });

  /// Composite 2D transformation matrix M = Translate(Tx, Ty) * Scale(S, -S, 1.0)
  Matrix4 get transformMatrix {
    final double safeScale = scale.clamp(minScaleLimit, maxScaleLimit);
    if (safeScale.isNaN || translation.dx.isNaN || translation.dy.isNaN) {
      return Matrix4.identity();
    }
    return Matrix4.identity()
      ..translate(translation.dx, translation.dy)
      ..scale(safeScale, -safeScale, 1.0);
  }

  /// Maps CAD WCS coordinates to viewport screen offset.
  Offset wcsToScreen(Vector3D wcsPoint) {
    final Matrix4 m = transformMatrix;
    final double x = m.storage[0] * wcsPoint.x + m.storage[4] * wcsPoint.y + m.storage[12];
    final double y = m.storage[1] * wcsPoint.x + m.storage[5] * wcsPoint.y + m.storage[13];
    return Offset(x, y);
  }

  /// Reversibly maps screen pixel offset back to exact CAD WCS coordinates.
  Vector3D screenToWcs(Offset screenPoint, {double defaultZ = 0.0}) {
    final Matrix4 inv = Matrix4.tryInvert(transformMatrix) ?? Matrix4.identity();
    final double x = inv.storage[0] * screenPoint.dx + inv.storage[4] * screenPoint.dy + inv.storage[12];
    final double y = inv.storage[1] * screenPoint.dx + inv.storage[5] * screenPoint.dy + inv.storage[13];
    return Vector3D(x, y, defaultZ);
  }

  /// Sets absolute camera scale around a focal point on screen (smooth pinch zoom gesture).
  CadCameraState setAbsoluteScaleAroundFocalPoint(double targetScale, Offset focalPoint) {
    if (targetScale <= 0 || targetScale.isNaN) return this;

    final double clampedScale = targetScale.clamp(minScaleLimit, maxScaleLimit);
    final double effectiveFactor = clampedScale / scale;

    final double newTx = focalPoint.dx - (focalPoint.dx - translation.dx) * effectiveFactor;
    final double newTy = focalPoint.dy - (focalPoint.dy - translation.dy) * effectiveFactor;

    return copyWith(
      scale: clampedScale,
      translation: Offset(newTx, newTy),
    );
  }

  /// Scales camera around a specific focal point on screen using scale multiplier.
  CadCameraState zoomAroundFocalPoint(double scaleFactor, Offset focalPoint) {
    if (scaleFactor <= 0 || scaleFactor.isNaN) return this;

    final double targetScale = (scale * scaleFactor).clamp(minScaleLimit, maxScaleLimit);
    final double effectiveFactor = targetScale / scale;

    final double newTx = focalPoint.dx - (focalPoint.dx - translation.dx) * effectiveFactor;
    final double newTy = focalPoint.dy - (focalPoint.dy - translation.dy) * effectiveFactor;

    return copyWith(
      scale: targetScale,
      translation: Offset(newTx, newTy),
    );
  }

  /// Pans camera translation by screen delta.
  CadCameraState panBy(Offset delta) {
    if (delta.dx.isNaN || delta.dy.isNaN) return this;
    return copyWith(
      translation: Offset(translation.dx + delta.dx, translation.dy + delta.dy),
    );
  }

  /// Fits drawing bounds inside viewport size preserving aspect ratio with margin.
  CadCameraState fitExtents(Size canvasSize, {double marginPercent = 0.05}) {
    if (canvasSize.width <= 0 || canvasSize.height <= 0) return this;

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

    final double availW = canvasSize.width * (1.0 - 2 * marginPercent);
    final double availH = canvasSize.height * (1.0 - 2 * marginPercent);

    final double scaleX = availW / rangeX;
    final double scaleY = availH / rangeY;
    final double targetScale = math.min(scaleX, scaleY).clamp(minScaleLimit, maxScaleLimit);

    final double drawingW = rangeX * targetScale;
    final double drawingH = rangeY * targetScale;

    final double transX = (canvasSize.width - drawingW) / 2.0 - minX * targetScale;
    final double transY = (canvasSize.height + drawingH) / 2.0 + minY * targetScale;

    return copyWith(
      scale: targetScale,
      translation: Offset(transX, transY),
      viewportRect: Rect.fromLTWH(0, 0, canvasSize.width, canvasSize.height),
    );
  }

  /// Fits drawing width to viewport width.
  CadCameraState fitWidth(Size canvasSize) {
    final double rangeX = (maxBounds.x - minBounds.x).abs() < 1e-6 ? 1.0 : (maxBounds.x - minBounds.x);
    final double targetScale = (canvasSize.width * 0.9 / rangeX).clamp(minScaleLimit, maxScaleLimit);
    final double transX = (canvasSize.width - (rangeX * targetScale)) / 2.0 - minBounds.x * targetScale;
    final double transY = translation.dy;
    return copyWith(scale: targetScale, translation: Offset(transX, transY));
  }

  /// Fits drawing height to viewport height.
  CadCameraState fitHeight(Size canvasSize) {
    final double rangeY = (maxBounds.y - minBounds.y).abs() < 1e-6 ? 1.0 : (maxBounds.y - minBounds.y);
    final double targetScale = (canvasSize.height * 0.9 / rangeY).clamp(minScaleLimit, maxScaleLimit);
    final double transX = translation.dx;
    final double transY = (canvasSize.height + (rangeY * targetScale)) / 2.0 + minBounds.y * targetScale;
    return copyWith(scale: targetScale, translation: Offset(transX, transY));
  }

  /// Resets scale to 1.0 and centers drawing.
  CadCameraState resetView(Size canvasSize) {
    return fitExtents(canvasSize).copyWith(scale: 1.0);
  }

  /// Live zoom percentage string (e.g. "100%", "250%", "1500%")
  String get zoomPercentageString {
    final int pct = (scale * 100).round();
    return '$pct%';
  }

  CadCameraState copyWith({
    double? scale,
    Offset? translation,
    Rect? viewportRect,
    Vector3D? minBounds,
    Vector3D? maxBounds,
  }) {
    return CadCameraState(
      scale: (scale ?? this.scale).clamp(minScaleLimit, maxScaleLimit),
      translation: translation ?? this.translation,
      viewportRect: viewportRect ?? this.viewportRect,
      minBounds: minBounds ?? this.minBounds,
      maxBounds: maxBounds ?? this.maxBounds,
    );
  }
}
