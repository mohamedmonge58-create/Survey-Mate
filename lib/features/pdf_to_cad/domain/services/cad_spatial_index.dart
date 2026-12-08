import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/cad_entity_model.dart';

/// Fast O(log N) Spatial Grid Index for entity containment, intersection, and proximity queries.
class CadSpatialIndex {
  final double cellSize;
  final Map<String, List<CadEntityModel>> _grid = {};

  CadSpatialIndex({this.cellSize = 50.0});

  String _getCellKey(int cx, int cy) => '$cx:$cy';

  /// Clears and builds spatial index for all document entities.
  void buildIndex(Iterable<CadEntityModel> entities) {
    _grid.clear();
    for (final entity in entities) {
      insert(entity);
    }
  }

  /// Inserts a single CAD entity into the spatial grid cells it overlaps.
  void insert(CadEntityModel entity) {
    if (entity.points.isEmpty) return;

    double minX = double.infinity, minY = double.infinity;
    double maxX = -double.infinity, maxY = -double.infinity;

    for (final pt in entity.points) {
      if (pt.x < minX) minX = pt.x;
      if (pt.x > maxX) maxX = pt.x;
      if (pt.y < minY) minY = pt.y;
      if (pt.y > maxY) maxY = pt.y;
    }

    final int minCx = (minX / cellSize).floor();
    final int maxCx = (maxX / cellSize).floor();
    final int minCy = (minY / cellSize).floor();
    final int maxCy = (maxY / cellSize).floor();

    for (int cx = minCx; cx <= maxCx; cx++) {
      for (int cy = minCy; cy <= maxCy; cy++) {
        final key = _getCellKey(cx, cy);
        _grid.putIfAbsent(key, () => []).add(entity);
      }
    }
  }

  /// Queries all entities overlapping the specified bounding box rectangle.
  List<CadEntityModel> queryRect(Rect rect) {
    final int minCx = (rect.left / cellSize).floor();
    final int maxCx = (rect.right / cellSize).floor();
    final int minCy = (rect.top / cellSize).floor();
    final int maxCy = (rect.bottom / cellSize).floor();

    final Set<String> visitedHandles = {};
    final List<CadEntityModel> result = [];

    for (int cx = minCx; cx <= maxCx; cx++) {
      for (int cy = minCy; cy <= maxCy; cy++) {
        final key = _getCellKey(cx, cy);
        final cellEntities = _grid[key];
        if (cellEntities != null) {
          for (final entity in cellEntities) {
            if (!visitedHandles.contains(entity.handle)) {
              visitedHandles.add(entity.handle);
              result.add(entity);
            }
          }
        }
      }
    }

    return result;
  }

  /// Finds the nearest entities within [maxDistance] of a point.
  List<CadEntityModel> queryNearest(Vector3D point, double maxDistance) {
    final queryEnvelope = Rect.fromCircle(
      center: Offset(point.x, point.y),
      radius: maxDistance,
    );
    final candidates = queryRect(queryEnvelope);

    candidates.sort((a, b) {
      final distA = a.points.isEmpty
          ? double.infinity
          : a.points
              .map((p) => math.sqrt(math.pow(p.x - point.x, 2) + math.pow(p.y - point.y, 2)))
              .reduce(math.min);
      final distB = b.points.isEmpty
          ? double.infinity
          : b.points
              .map((p) => math.sqrt(math.pow(p.x - point.x, 2) + math.pow(p.y - point.y, 2)))
              .reduce(math.min);
      return distA.compareTo(distB);
    });

    return candidates;
  }
}
