import 'dart:math' as math;
import '../models/cad_entity_model.dart';
import 'cad_topology_engine.dart';

class TextAssociationResult {
  final String associatedLabel;
  final String plotNumber;
  final String roadName;
  final double? elevation;
  final double associationConfidence;
  final String reasoning;

  const TextAssociationResult({
    this.associatedLabel = '',
    this.plotNumber = '',
    this.roadName = '',
    this.elevation,
    this.associationConfidence = 0.0,
    this.reasoning = '',
  });
}

class CadTextAssociationEngine {
  /// Associates nearby or contained text entities with a given target geometry.
  static TextAssociationResult associateTextWithEntity({
    required CadEntityModel targetEntity,
    required List<CadEntityModel> textEntities,
    double maxDistanceMeters = 30.0,
  }) {
    if (textEntities.isEmpty || targetEntity.points.isEmpty) {
      return const TextAssociationResult();
    }

    final targetPts = targetEntity.points;

    CadEntityModel? bestTextEntity;
    double bestDistance = double.infinity;
    bool isInside = false;

    for (final textEnt in textEntities) {
      if (textEnt.points.isEmpty || textEnt.textContent.trim().isEmpty) continue;
      final txtPt = textEnt.points.first;

      // 1. Check if text point is strictly inside polygon
      final insidePolygon = targetPts.length >= 3 &&
          CadTopologyEngine.isPointInsidePolygon(txtPt, targetPts);

      final dist = _minDistanceToPoints(txtPt, targetPts);

      if (insidePolygon) {
        // High priority for text contained inside polygon
        if (!isInside || dist < bestDistance) {
          isInside = true;
          bestDistance = dist;
          bestTextEntity = textEnt;
        }
      } else if (!isInside && dist <= maxDistanceMeters && dist < bestDistance) {
        bestDistance = dist;
        bestTextEntity = textEnt;
      }
    }

    if (bestTextEntity == null) {
      return const TextAssociationResult();
    }

    final String rawText = bestTextEntity.textContent.trim();
    final String plotNum = extractPlotNumber(rawText);
    final String roadName = extractRoadName(rawText);
    final double? elev = extractElevation(rawText);

    final double confidence = isInside ? 0.95 : (1.0 - (bestDistance / maxDistanceMeters).clamp(0.0, 0.8));
    final String reasoning = isInside
        ? 'Text string "$rawText" is contained directly inside polygon boundary'
        : 'Text string "$rawText" is spatially adjacent (${bestDistance.toStringAsFixed(1)}m away)';

    return TextAssociationResult(
      associatedLabel: rawText,
      plotNumber: plotNum,
      roadName: roadName,
      elevation: elev,
      associationConfidence: confidence,
      reasoning: reasoning,
    );
  }

  /// Extracts numeric plot identifier from text string (e.g. "قطعة 14/أ", "Plot #102", "14").
  static String extractPlotNumber(String text) {
    if (text.isEmpty) return '';

    // Arabic pattern
    final arabicMatch = RegExp(r'(?:قطعة|أرض|رقم)\s*([0-9\u0660-\u0669]+[a-zA-Z\u0621-\u064A/\-]*)').firstMatch(text);
    if (arabicMatch != null) {
      return arabicMatch.group(1)!;
    }

    // English pattern
    final englishMatch = RegExp(r'(?:PLOT|PARCEL|LOT)\s*#?\s*([0-9]+[a-zA-Z/\-]*)', caseSensitive: false).firstMatch(text);
    if (englishMatch != null) {
      return englishMatch.group(1)!;
    }

    // Pure number
    final numMatch = RegExp(r'^([0-9]+[a-zA-Z/\-]*)').firstMatch(text);
    if (numMatch != null) {
      return numMatch.group(1)!;
    }

    return text;
  }

  /// Extracts road name from text string.
  static String extractRoadName(String text) {
    if (text.isEmpty) return '';

    final arabicMatch = RegExp(r'(شارع|طريق|طريق_رئيسي|حارة)\s+([\u0621-\u064A0-9\s]+)').firstMatch(text);
    if (arabicMatch != null) {
      return arabicMatch.group(0)!;
    }

    final englishMatch = RegExp(r'(?:ROAD|STREET|AVENUE|HWY)\s+([A-Za-z0-9\s]+)', caseSensitive: false).firstMatch(text);
    if (englishMatch != null) {
      return englishMatch.group(0)!;
    }

    return '';
  }

  /// Extracts numeric elevation value (e.g. "EL: 105.42", "105.42m").
  static double? extractElevation(String text) {
    if (text.isEmpty) return null;

    final match = RegExp(r'(?:EL|ELEV|منسوب)?\s*:?\s*([+-]?[0-9]+\.?[0-9]*)\s*m?', caseSensitive: false).firstMatch(text);
    if (match != null) {
      return double.tryParse(match.group(1)!);
    }
    return null;
  }

  static double _minDistanceToPoints(Vector3D pt, List<Vector3D> targetPts) {
    if (targetPts.isEmpty) return double.infinity;
    double minDist = double.infinity;

    for (final tPt in targetPts) {
      final d = math.sqrt(math.pow(pt.x - tPt.x, 2) + math.pow(pt.y - tPt.y, 2));
      if (d < minDist) minDist = d;
    }

    return minDist;
  }
}
