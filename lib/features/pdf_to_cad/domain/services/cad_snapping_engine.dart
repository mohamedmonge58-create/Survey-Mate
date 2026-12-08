import 'package:flutter/material.dart';
import '../models/cad_document_model.dart';
import '../models/cad_entity_model.dart';
import 'cad_coordinate_transformer.dart';

enum SnapMode { endpoint, midpoint, center, intersection, nearest, segment }

class SnapResult {
  final SnapMode mode;
  final Vector3D cadPosition;
  final Offset screenPosition;
  final String entityHandle;

  const SnapResult({
    required this.mode,
    required this.cadPosition,
    required this.screenPosition,
    required this.entityHandle,
  });
}

class CadSnappingEngine {
  /// Finds the closest snap candidate within [pixelTolerance] screen pixels.
  static SnapResult? findSnapCandidate({
    required Offset touchScreenPos,
    required CadDocumentModel document,
    required Matrix4 transformMatrix,
    double pixelTolerance = 12.0,
  }) {
    SnapResult? bestSnap;
    double minDistancePx = pixelTolerance;

    for (final entity in document.entities.values) {
      if (!entity.isVisible) continue;

      final layer = document.layers[entity.layerName];
      if (layer != null && !layer.isVisible) continue;

      final mappedPoints = entity.points
          .map((p) => CadCoordinateTransformer.wcsToViewport(
                wcsPoint: p,
                transformMatrix: transformMatrix,
              ))
          .toList();

      // 1. Endpoint Snapping
      for (int i = 0; i < mappedPoints.length; i++) {
        final dist = (mappedPoints[i] - touchScreenPos).distance;
        if (dist < minDistancePx) {
          minDistancePx = dist;
          bestSnap = SnapResult(
            mode: SnapMode.endpoint,
            cadPosition: entity.points[i],
            screenPosition: mappedPoints[i],
            entityHandle: entity.handle,
          );
        }
      }

      // 2. Midpoint Snapping for LINE and POLYLINE
      if (entity.points.length >= 2) {
        for (int i = 0; i < entity.points.length - 1; i++) {
          final p1 = entity.points[i];
          final p2 = entity.points[i + 1];
          final midCad = Vector3D(
            (p1.x + p2.x) / 2.0,
            (p1.y + p2.y) / 2.0,
            (p1.z + p2.z) / 2.0,
          );
          final midScreen = CadCoordinateTransformer.wcsToViewport(
            wcsPoint: midCad,
            transformMatrix: transformMatrix,
          );

          final dist = (midScreen - touchScreenPos).distance;
          if (dist < minDistancePx) {
            minDistancePx = dist;
            bestSnap = SnapResult(
              mode: SnapMode.midpoint,
              cadPosition: midCad,
              screenPosition: midScreen,
              entityHandle: entity.handle,
            );
          }
        }
      }

      // 3. Center Snapping for CIRCLE & ARC
      if ((entity.type == CadEntityType.circle ||
              entity.type == CadEntityType.arc) &&
          entity.points.isNotEmpty) {
        final centerCad = entity.points.first;
        final centerScreen = CadCoordinateTransformer.wcsToViewport(
          wcsPoint: centerCad,
          transformMatrix: transformMatrix,
        );

        final dist = (centerScreen - touchScreenPos).distance;
        if (dist < minDistancePx) {
          minDistancePx = dist;
          bestSnap = SnapResult(
            mode: SnapMode.center,
            cadPosition: centerCad,
            screenPosition: centerScreen,
            entityHandle: entity.handle,
          );
        }
      }
    }

    // 4. Line-Line Geometric Intersection Snapping
    final List<CadEntityModel> lineEntities = document.entities.values
        .where((e) =>
            e.isVisible &&
            (e.type == CadEntityType.line || e.type == CadEntityType.lwpolyline) &&
            e.points.length >= 2)
        .toList();

    for (int i = 0; i < lineEntities.length; i++) {
      for (int j = i + 1; j < lineEntities.length; j++) {
        final e1 = lineEntities[i];
        final e2 = lineEntities[j];

        for (int p1 = 0; p1 < e1.points.length - 1; p1++) {
          for (int p2 = 0; p2 < e2.points.length - 1; p2++) {
            final inter = _calculateLineIntersection(
              e1.points[p1],
              e1.points[p1 + 1],
              e2.points[p2],
              e2.points[p2 + 1],
            );

            if (inter != null) {
              final interScreen = CadCoordinateTransformer.wcsToViewport(
                wcsPoint: inter,
                transformMatrix: transformMatrix,
              );
              final dist = (interScreen - touchScreenPos).distance;
              if (dist < minDistancePx) {
                minDistancePx = dist;
                bestSnap = SnapResult(
                  mode: SnapMode.intersection,
                  cadPosition: inter,
                  screenPosition: interScreen,
                  entityHandle: e1.handle,
                );
              }
            }
          }
        }
      }
    }

    return bestSnap;
  }

  /// Calculates intersection between 2D line segment AB and CD.
  static Vector3D? _calculateLineIntersection(
    Vector3D a,
    Vector3D b,
    Vector3D c,
    Vector3D d,
  ) {
    final double denominator =
        (d.y - c.y) * (b.x - a.x) - (d.x - c.x) * (b.y - a.y);
    if (denominator.abs() < 1e-9) return null; // Parallel

    final double ua =
        ((d.x - c.x) * (a.y - c.y) - (d.y - c.y) * (a.x - c.x)) / denominator;
    final double ub =
        ((b.x - a.x) * (a.y - c.y) - (b.y - a.y) * (a.x - c.x)) / denominator;

    if (ua >= 0.0 && ua <= 1.0 && ub >= 0.0 && ub <= 1.0) {
      final double x = a.x + ua * (b.x - a.x);
      final double y = a.y + ua * (b.y - a.y);
      final double z = a.z + ua * (b.z - a.z);
      return Vector3D(x, y, z);
    }

    return null;
  }
}
