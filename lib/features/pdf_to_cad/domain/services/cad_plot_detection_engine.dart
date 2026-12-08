import 'dart:math' as math;
import '../models/cad_entity_model.dart';
import 'cad_feature_recognizer.dart';

class AssembledPlotCandidate {
  final String primaryHandle;
  final List<String> sourceHandles;
  final List<Vector3D> vertices;
  final double areaSquareMeters;
  final double perimeterMeters;
  final bool isClosed;

  const AssembledPlotCandidate({
    required this.primaryHandle,
    this.sourceHandles = const [],
    required this.vertices,
    required this.areaSquareMeters,
    required this.perimeterMeters,
    required this.isClosed,
  });
}

class CadPlotDetectionEngine {
  /// Assembles closed parcel polygons from both closed LWPOLYLINE entities and graph networks of LINE entities.
  static List<AssembledPlotCandidate> assemblePlotPolygons({
    required List<CadEntityModel> lineAndPolylineEntities,
  }) {
    final List<AssembledPlotCandidate> candidates = [];
    final List<CadEntityModel> lineSegments = [];

    for (final entity in lineAndPolylineEntities) {
      if (entity.points.length < 2) continue;

      // 1. Process explicit closed polyline entities
      if ((entity.type == CadEntityType.lwpolyline || entity.type == CadEntityType.polyline) &&
          entity.points.length >= 3) {
        final area = CadFeatureRecognizer.calculateShoelaceArea(entity.points);
        final perimeter = CadFeatureRecognizer.calculatePolylineLength(entity.points);

        if (area > 5.0) { // Sane minimum area for land parcel or building
          candidates.add(AssembledPlotCandidate(
            primaryHandle: entity.handle,
            sourceHandles: [entity.handle],
            vertices: entity.points,
            areaSquareMeters: area,
            perimeterMeters: perimeter,
            isClosed: true,
          ));
          continue;
        }
      }

      if (entity.type == CadEntityType.line ||
          (entity.type == CadEntityType.lwpolyline && entity.points.length == 2)) {
        lineSegments.add(entity);
      }
    }

    // 2. Assemble closed cycles from disconnected individual LINE entities using spatial graph adjacency
    if (lineSegments.isNotEmpty) {
      final assembledFromLines = _assembleGraphCyclesFromLines(lineSegments);
      candidates.addAll(assembledFromLines);
    }

    return candidates;
  }

  static List<AssembledPlotCandidate> _assembleGraphCyclesFromLines(
    List<CadEntityModel> lines, {
    double toleranceMeters = 0.1,
  }) {
    final List<AssembledPlotCandidate> assembled = [];
    final List<CadEntityModel> remainingLines = List.from(lines);

    while (remainingLines.isNotEmpty) {
      final startEntity = remainingLines.removeAt(0);
      final List<Vector3D> chain = List.from(startEntity.points);
      final List<String> usedHandles = [startEntity.handle];

      bool addedNew = true;
      while (addedNew && chain.length < 100) {
        addedNew = false;
        final tail = chain.last;

        for (int i = 0; i < remainingLines.length; i++) {
          final cand = remainingLines[i];
          final p1 = cand.points.first;
          final p2 = cand.points.last;

          if (_distance2D(tail, p1) <= toleranceMeters) {
            chain.add(p2);
            usedHandles.add(cand.handle);
            remainingLines.removeAt(i);
            addedNew = true;
            break;
          } else if (_distance2D(tail, p2) <= toleranceMeters) {
            chain.add(p1);
            usedHandles.add(cand.handle);
            remainingLines.removeAt(i);
            addedNew = true;
            break;
          }
        }
      }

      // Test topological closure of chain
      if (chain.length >= 4 && _distance2D(chain.first, chain.last) <= toleranceMeters) {
        final area = CadFeatureRecognizer.calculateShoelaceArea(chain);
        final perimeter = CadFeatureRecognizer.calculatePolylineLength(chain);

        if (area > 5.0) {
          assembled.add(AssembledPlotCandidate(
            primaryHandle: startEntity.handle,
            sourceHandles: usedHandles,
            vertices: chain,
            areaSquareMeters: area,
            perimeterMeters: perimeter,
            isClosed: true,
          ));
        }
      }
    }

    return assembled;
  }

  static double _distance2D(Vector3D p1, Vector3D p2) {
    return math.sqrt(math.pow(p1.x - p2.x, 2) + math.pow(p1.y - p2.y, 2));
  }
}
