import 'package:flutter/material.dart';
import '../entities/drawing_annotation_entity.dart';

class ScaleCalibrationResult {
  final double pixelsPerMeter;
  final double metersPerPixel;
  final double measuredPixelDistance;
  final double realDistanceMeters;

  const ScaleCalibrationResult({
    required this.pixelsPerMeter,
    required this.metersPerPixel,
    required this.measuredPixelDistance,
    required this.realDistanceMeters,
  });
}

class UndoRedoStackManager<T> {
  final List<List<T>> _undoStack = [];
  final List<List<T>> _redoStack = [];

  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;

  void pushState(List<T> currentState) {
    _undoStack.add(List.from(currentState));
    _redoStack.clear();
  }

  List<T>? undo(List<T> currentState) {
    if (!canUndo) return null;
    _redoStack.add(List.from(currentState));
    return _undoStack.removeLast();
  }

  List<T>? redo(List<T> currentState) {
    if (!canRedo) return null;
    _undoStack.add(List.from(currentState));
    return _redoStack.removeLast();
  }
}

class SurveyDrawingViewerService {
  /// Computes scale calibration factor from 2 pixel points and known real distance.
  static ScaleCalibrationResult calibrateScale({
    required Offset p1,
    required Offset p2,
    required double realDistanceMeters,
  }) {
    if (realDistanceMeters <= 0) {
      throw Exception('يجب أن تكون المسافة الحقيقية أكبر من صفر.');
    }

    final double pixelDist = (p2 - p1).distance;
    if (pixelDist <= 0) {
      throw Exception('يجب تحديد نقطتين مختلفتين على اللوحة.');
    }

    final double metersPerPx = realDistanceMeters / pixelDist;
    final double pxPerMeter = pixelDist / realDistanceMeters;

    return ScaleCalibrationResult(
      pixelsPerMeter: pxPerMeter,
      metersPerPixel: metersPerPx,
      measuredPixelDistance: pixelDist,
      realDistanceMeters: realDistanceMeters,
    );
  }

  /// Calculates real distance in meters between two pixel offsets using scale factor.
  static double calculateRealDistance({
    required Offset p1,
    required Offset p2,
    required double metersPerPixel,
  }) {
    final double pixelDist = (p2 - p1).distance;
    return pixelDist * metersPerPixel;
  }

  /// Calculates real polygon area in square meters using Shoelace formula.
  static double calculatePolygonAreaMeters({
    required List<Offset> points,
    required double metersPerPixel,
  }) {
    if (points.length < 3) return 0.0;

    double areaPx = 0.0;
    int j = points.length - 1;

    for (int i = 0; i < points.length; i++) {
      areaPx += (points[j].dx + points[i].dx) * (points[j].dy - points[i].dy);
      j = i;
    }

    final double areaMeters =
        (areaPx.abs() / 2.0) * (metersPerPixel * metersPerPixel);
    return areaMeters;
  }

  /// Filters annotations by active visibility layers (Points, Lines, Polygons, Notes).
  static List<DrawingAnnotationEntity> filterVisibleAnnotations({
    required List<DrawingAnnotationEntity> annotations,
    required bool showPoints,
    required bool showLines,
    required bool showPolygons,
    required bool showNotes,
  }) {
    return annotations.where((ann) {
      if (!ann.isVisible) return false;
      switch (ann.type) {
        case AnnotationType.point:
        case AnnotationType.controlPoint:
          return showPoints;
        case AnnotationType.line:
          return showLines;
        case AnnotationType.polygon:
          return showPolygons;
        case AnnotationType.note:
          return showNotes;
      }
    }).toList();
  }
}
