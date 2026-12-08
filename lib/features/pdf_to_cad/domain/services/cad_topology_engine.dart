import 'dart:math' as math;
import '../models/cad_entity_model.dart';
import '../models/cad_feature_model.dart';

class CadTopologyEngine {
  /// Ray-casting algorithm to test if point P is inside 2D polygon vertices.
  static bool isPointInsidePolygon(Vector3D pt, List<Vector3D> polygon) {
    if (polygon.length < 3) return false;
    bool inside = false;
    final int n = polygon.length;

    for (int i = 0, j = n - 1; i < n; j = i++) {
      final xi = polygon[i].x, yi = polygon[i].y;
      final xj = polygon[j].x, yj = polygon[j].y;

      final bool intersect = ((yi > pt.y) != (yj > pt.y)) &&
          (pt.x < (xj - xi) * (pt.y - yi) / (yj - yi + 1e-12) + xi);
      if (intersect) inside = !inside;
    }

    return inside;
  }

  /// Tests if candidate inner polygon is entirely or mostly contained inside outer polygon.
  static bool isPolygonInsidePolygon(
    List<Vector3D> innerPolygon,
    List<Vector3D> outerPolygon,
  ) {
    if (innerPolygon.isEmpty || outerPolygon.length < 3) return false;
    int containedVertices = 0;

    for (final vertex in innerPolygon) {
      if (isPointInsidePolygon(vertex, outerPolygon)) {
        containedVertices++;
      }
    }

    return (containedVertices / innerPolygon.length) >= 0.75;
  }

  /// Identifies shared boundary segment length between two polygons (avoiding double counting).
  static double calculateSharedBoundaryLength(
    List<Vector3D> poly1,
    List<Vector3D> poly2, {
    double distanceTolerance = 0.5,
  }) {
    if (poly1.length < 2 || poly2.length < 2) return 0.0;
    double sharedLength = 0.0;

    for (int i = 0; i < poly1.length; i++) {
      final p1a = poly1[i];
      final p1b = poly1[(i + 1) % poly1.length];

      for (int j = 0; j < poly2.length; j++) {
        final p2a = poly2[j];
        final p2b = poly2[(j + 1) % poly2.length];

        if (_areSegmentsCollinearAndOverlapping(
          p1a,
          p1b,
          p2a,
          p2b,
          tolerance: distanceTolerance,
        )) {
          final segLen = _distance2D(p1a, p1b);
          sharedLength += segLen;
          break;
        }
      }
    }

    return sharedLength;
  }

  /// Calculates road frontage for a land plot relative to nearby road boundaries/centerlines.
  static double calculateRoadFrontage({
    required List<Vector3D> plotVertices,
    required List<CadFeatureModel> roadFeatures,
    required Map<String, CadEntityModel> entities,
    double frontageToleranceMeters = 3.0,
  }) {
    if (plotVertices.length < 2 || roadFeatures.isEmpty) return 0.0;
    double maxFrontage = 0.0;

    for (final road in roadFeatures) {
      final roadEntity = entities[road.primaryHandle];
      if (roadEntity == null || roadEntity.points.length < 2) continue;

      double totalFrontageForThisRoad = 0.0;
      final roadPts = roadEntity.points;

      for (int i = 0; i < plotVertices.length; i++) {
        final ptA = plotVertices[i];
        final ptB = plotVertices[(i + 1) % plotVertices.length];

        for (int r = 0; r < roadPts.length - 1; r++) {
          final rA = roadPts[r];
          final rB = roadPts[r + 1];

          if (_areSegmentsCollinearAndOverlapping(
            ptA,
            ptB,
            rA,
            rB,
            tolerance: frontageToleranceMeters,
          )) {
            totalFrontageForThisRoad += _distance2D(ptA, ptB);
            break;
          }
        }
      }

      if (totalFrontageForThisRoad > maxFrontage) {
        maxFrontage = totalFrontageForThisRoad;
      }
    }

    return maxFrontage;
  }

  static bool _areSegmentsCollinearAndOverlapping(
    Vector3D a1,
    Vector3D a2,
    Vector3D b1,
    Vector3D b2, {
    required double tolerance,
  }) {
    final dist1 = _pointToSegmentDistance2D(a1, b1, b2);
    final dist2 = _pointToSegmentDistance2D(a2, b1, b2);

    if (dist1 <= tolerance && dist2 <= tolerance) {
      return true;
    }

    final dist3 = _pointToSegmentDistance2D(b1, a1, a2);
    final dist4 = _pointToSegmentDistance2D(b2, a1, a2);
    return (dist3 <= tolerance && dist4 <= tolerance);
  }

  static double _pointToSegmentDistance2D(Vector3D p, Vector3D a, Vector3D b) {
    final double dx = b.x - a.x;
    final double dy = b.y - a.y;
    final double l2 = dx * dx + dy * dy;
    if (l2 < 1e-9) return _distance2D(p, a);

    double t = ((p.x - a.x) * dx + (p.y - a.y) * dy) / l2;
    t = t.clamp(0.0, 1.0);
    final Vector3D proj = Vector3D(a.x + t * dx, a.y + t * dy);
    return _distance2D(p, proj);
  }

  static double _distance2D(Vector3D p1, Vector3D p2) {
    return math.sqrt(math.pow(p1.x - p2.x, 2) + math.pow(p1.y - p2.y, 2));
  }
}
