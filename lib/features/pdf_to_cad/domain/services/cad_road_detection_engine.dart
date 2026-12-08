import 'dart:math' as math;
import '../models/cad_entity_model.dart';

class RoadFeatureCandidate {
  final String primaryHandle;
  final List<String> sourceHandles;
  final bool isCenterline;
  final double estimatedWidthMeters;
  final double lengthMeters;
  final List<Vector3D> centerlinePoints;
  final List<Vector3D> boundaryPoints1;
  final List<Vector3D> boundaryPoints2;
  final List<Vector3D> intersectionPoints;

  RoadFeatureCandidate({
    required this.primaryHandle,
    this.sourceHandles = const [],
    required this.isCenterline,
    required this.estimatedWidthMeters,
    required this.lengthMeters,
    required this.centerlinePoints,
    this.boundaryPoints1 = const [],
    this.boundaryPoints2 = const [],
    List<Vector3D>? intersectionPoints,
  }) : intersectionPoints = intersectionPoints != null ? List.from(intersectionPoints) : [];
}

class CadRoadDetectionEngine {
  /// Detects road network candidates, parallel boundaries, width estimates, and intersections.
  static List<RoadFeatureCandidate> detectRoads({
    required List<CadEntityModel> lineEntities,
  }) {
    final List<RoadFeatureCandidate> candidates = [];
    final Set<String> processedHandles = {};

    for (int i = 0; i < lineEntities.length; i++) {
      final e1 = lineEntities[i];
      if (processedHandles.contains(e1.handle) || e1.points.length < 2) continue;

      final String layerUpper = e1.layerName.toUpperCase();
      final bool isCenterlineLayer = layerUpper.contains('CENTER') ||
          layerUpper.contains('AXIS') ||
          layerUpper.contains('محور');

      // 1. Look for matching parallel boundary line entity
      CadEntityModel? parallelPartner;
      double estimatedWidth = 0.0;

      for (int j = i + 1; j < lineEntities.length; j++) {
        final e2 = lineEntities[j];
        if (processedHandles.contains(e2.handle) || e2.points.length < 2) continue;

        if (_areLinesParallelAndMatching(e1, e2, minWidth: 3.0, maxWidth: 60.0)) {
          parallelPartner = e2;
          estimatedWidth = _calculateDistanceBetweenParallelLines(e1, e2);
          break;
        }
      }

      final double length = _calculatePolylineLength(e1.points);

      if (parallelPartner != null) {
        processedHandles.add(e1.handle);
        processedHandles.add(parallelPartner.handle);

        final centerlinePts = _synthesizeCenterline(e1.points, parallelPartner.points);

        candidates.add(RoadFeatureCandidate(
          primaryHandle: e1.handle,
          sourceHandles: [e1.handle, parallelPartner.handle],
          isCenterline: false,
          estimatedWidthMeters: estimatedWidth,
          lengthMeters: length,
          centerlinePoints: centerlinePts,
          boundaryPoints1: e1.points,
          boundaryPoints2: parallelPartner.points,
        ));
      } else {
        processedHandles.add(e1.handle);
        candidates.add(RoadFeatureCandidate(
          primaryHandle: e1.handle,
          sourceHandles: [e1.handle],
          isCenterline: isCenterlineLayer,
          estimatedWidthMeters: isCenterlineLayer ? 12.0 : 8.0,
          lengthMeters: length,
          centerlinePoints: e1.points,
        ));
      }
    }

    // 2. Detect intersections between candidate road centerlines
    _detectRoadIntersections(candidates);

    return candidates;
  }

  static bool _areLinesParallelAndMatching(
    CadEntityModel e1,
    CadEntityModel e2, {
    required double minWidth,
    required double maxWidth,
  }) {
    if (e1.points.length != e2.points.length) return false;
    final p1a = e1.points.first;
    final p1b = e1.points.last;
    final p2a = e2.points.first;
    final p2b = e2.points.last;

    final v1 = Vector3D(p1b.x - p1a.x, p1b.y - p1a.y);
    final v2 = Vector3D(p2b.x - p2a.x, p2b.y - p2a.y);

    final len1 = math.sqrt(v1.x * v1.x + v1.y * v1.y);
    final len2 = math.sqrt(v2.x * v2.x + v2.y * v2.y);
    if (len1 < 1e-4 || len2 < 1e-4) return false;

    // Dot product angle check
    final dot = (v1.x * v2.x + v1.y * v2.y) / (len1 * len2);
    if (dot.abs() < 0.95) return false; // Not parallel

    final dist = _calculateDistanceBetweenParallelLines(e1, e2);
    return (dist >= minWidth && dist <= maxWidth);
  }

  static double _calculateDistanceBetweenParallelLines(CadEntityModel e1, CadEntityModel e2) {
    if (e1.points.isEmpty || e2.points.isEmpty) return 0.0;
    final pt1 = e1.points.first;
    return _pointToLineDistance(pt1, e2.points.first, e2.points.last);
  }

  static List<Vector3D> _synthesizeCenterline(List<Vector3D> b1, List<Vector3D> b2) {
    final List<Vector3D> centerline = [];
    final int count = math.min(b1.length, b2.length);

    for (int i = 0; i < count; i++) {
      centerline.add(Vector3D(
        (b1[i].x + b2[i].x) / 2.0,
        (b1[i].y + b2[i].y) / 2.0,
        (b1[i].z + b2[i].z) / 2.0,
      ));
    }

    return centerline;
  }

  static void _detectRoadIntersections(List<RoadFeatureCandidate> roads) {
    for (int i = 0; i < roads.length; i++) {
      for (int j = i + 1; j < roads.length; j++) {
        final r1 = roads[i];
        final r2 = roads[j];

        for (int p1 = 0; p1 < r1.centerlinePoints.length - 1; p1++) {
          for (int p2 = 0; p2 < r2.centerlinePoints.length - 1; p2++) {
            final inter = _calculateSegmentIntersection(
              r1.centerlinePoints[p1],
              r1.centerlinePoints[p1 + 1],
              r2.centerlinePoints[p2],
              r2.centerlinePoints[p2 + 1],
            );
            if (inter != null) {
              r1.intersectionPoints.add(inter);
              r2.intersectionPoints.add(inter);
            }
          }
        }
      }
    }
  }

  static Vector3D? _calculateSegmentIntersection(
    Vector3D a,
    Vector3D b,
    Vector3D c,
    Vector3D d,
  ) {
    final double denominator = (d.y - c.y) * (b.x - a.x) - (d.x - c.x) * (b.y - a.y);
    if (denominator.abs() < 1e-9) return null;

    final double ua = ((d.x - c.x) * (a.y - c.y) - (d.y - c.y) * (a.x - c.x)) / denominator;
    final double ub = ((b.x - a.x) * (a.y - c.y) - (b.y - a.y) * (a.x - c.x)) / denominator;

    if (ua >= 0.0 && ua <= 1.0 && ub >= 0.0 && ub <= 1.0) {
      return Vector3D(
        a.x + ua * (b.x - a.x),
        a.y + ua * (b.y - a.y),
        a.z + ua * (b.z - a.z),
      );
    }

    return null;
  }

  static double _pointToLineDistance(Vector3D p, Vector3D a, Vector3D b) {
    final double num = ((b.y - a.y) * p.x - (b.x - a.x) * p.y + b.x * a.y - b.y * a.x).abs();
    final double den = math.sqrt(math.pow(b.y - a.y, 2) + math.pow(b.x - a.x, 2));
    if (den < 1e-9) return 0.0;
    return num / den;
  }

  static double _calculatePolylineLength(List<Vector3D> points) {
    if (points.length < 2) return 0.0;
    double len = 0.0;
    for (int i = 0; i < points.length - 1; i++) {
      len += math.sqrt(math.pow(points[i + 1].x - points[i].x, 2) +
          math.pow(points[i + 1].y - points[i].y, 2));
    }
    return len;
  }
}
