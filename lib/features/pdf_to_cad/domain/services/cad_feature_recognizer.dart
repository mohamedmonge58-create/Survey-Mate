import 'dart:math' as math;
import '../models/cad_document_model.dart';
import '../models/cad_entity_model.dart';
import '../models/cad_feature_document.dart';
import '../models/cad_feature_model.dart';
import 'cad_layer_classifier.dart';
import 'cad_plot_detection_engine.dart';
import 'cad_road_detection_engine.dart';
import 'cad_spatial_index.dart';
import 'cad_text_association_engine.dart';
import 'cad_topology_engine.dart';

class CadFeatureRecognizer {
  /// Computes unit conversion factor from drawing [CadUnits] to meters.
  static double getUnitScaleFactor(CadUnits units) {
    switch (units) {
      case CadUnits.inches:
        return 0.0254;
      case CadUnits.feet:
        return 0.3048;
      case CadUnits.miles:
        return 1609.344;
      case CadUnits.millimeters:
        return 0.001;
      case CadUnits.centimeters:
        return 0.01;
      case CadUnits.meters:
        return 1.0;
      case CadUnits.kilometers:
        return 1000.0;
      case CadUnits.unitless:
      case CadUnits.unknown:
        return 1.0;
    }
  }

  /// Interprets CAD document entities and produces a complete, non-destructive [CadFeatureDocument].
  static CadFeatureDocument analyzeDocument({
    required CadDocumentModel document,
    Map<String, CadFeatureCategory> customLayerMappings = const {},
    Map<String, CadFeatureModel> userOverrides = const {},
  }) {
    final spatialIndex = CadSpatialIndex();
    spatialIndex.buildIndex(document.entities.values);

    final Map<String, CadFeatureModel> features = {};

    // 1. Separate Text and Geometry Entities
    final List<CadEntityModel> textEntities = document.entities.values
        .where((e) => e.type == CadEntityType.text || e.type == CadEntityType.mtext)
        .toList();

    final List<CadEntityModel> linearAndPolyEntities = document.entities.values
        .where((e) =>
            e.type == CadEntityType.line ||
            e.type == CadEntityType.lwpolyline ||
            e.type == CadEntityType.polyline)
        .toList();

    // 2. Run Road Network & Boundary Detection Engine
    final roadCandidates = CadRoadDetectionEngine.detectRoads(
      lineEntities: linearAndPolyEntities,
    );

    final Map<String, RoadFeatureCandidate> roadCandidateMap = {
      for (final r in roadCandidates) r.primaryHandle: r
    };

    // 3. Run Multi-LINE Graph & Polyline Land Parcel Assembly Engine
    final plotCandidates = CadPlotDetectionEngine.assemblePlotPolygons(
      lineAndPolylineEntities: linearAndPolyEntities,
    );

    final Map<String, AssembledPlotCandidate> plotCandidateMap = {
      for (final p in plotCandidates) p.primaryHandle: p
    };

    // 4. Process all CAD entities in Document
    for (final entity in document.entities.values) {
      if (userOverrides.containsKey(entity.handle)) {
        features[entity.handle] = userOverrides[entity.handle]!;
        continue;
      }

      final feature = _interpretEntity(
        entity: entity,
        document: document,
        spatialIndex: spatialIndex,
        textEntities: textEntities,
        roadCandidates: roadCandidateMap,
        plotCandidates: plotCandidateMap,
        customLayerMappings: customLayerMappings,
      );

      features[feature.id] = feature;
    }

    // 5. Post-Pass Spatial Topology: Compute plot road frontage & parent plot containment
    _enrichSpatialTopology(features, document);

    return CadFeatureDocument(
      features: features,
      customLayerMappings: customLayerMappings,
      userOverrides: userOverrides,
    );
  }

  static CadFeatureModel _interpretEntity({
    required CadEntityModel entity,
    required CadDocumentModel document,
    required CadSpatialIndex spatialIndex,
    required List<CadEntityModel> textEntities,
    required Map<String, RoadFeatureCandidate> roadCandidates,
    required Map<String, AssembledPlotCandidate> plotCandidates,
    required Map<String, CadFeatureCategory> customLayerMappings,
  }) {
    final double unitScaleFactor = getUnitScaleFactor(document.insUnits);

    // 1. Layer Name Understanding Result
    final layerResult = CadLayerClassifier.classifyLayerName(
      entity.layerName,
      customMappings: customLayerMappings,
    );

    // 2. Text Association Result
    final textResult = CadTextAssociationEngine.associateTextWithEntity(
      targetEntity: entity,
      textEntities: textEntities,
    );

    // 3. Category Determination & Multi-Evidence Confidence Scoring
    CadFeatureCategory category = layerResult.category;
    double layerScore = layerResult.confidenceScore;
    double geomScore = 0.5;
    double textScore = textResult.associationConfidence;
    double topoScore = 0.5;

    final String layerUpper = entity.layerName.toUpperCase();
    final List<String> reasons = [layerResult.reasoning];
    final List<String> evidence = [
      'Layer: ${entity.layerName}',
      layerResult.matchedPattern,
      'Units: ${document.insUnits.name.toUpperCase()} (scale: $unitScaleFactor)',
    ];

    double rawArea = 0.0;
    double rawPerimeter = 0.0;
    double rawLength = 0.0;
    double rawWidth = 0.0;
    List<Vector3D> corners = entity.points;

    // Check Survey Alignment Linework
    final bool isSurveyLayer = layerUpper.contains('SURVEY') ||
        layerUpper.contains('STATION') ||
        layerUpper.contains('مساحة') ||
        layerUpper.contains('POINT');

    if (isSurveyLayer &&
        (entity.type == CadEntityType.line ||
            entity.type == CadEntityType.lwpolyline ||
            entity.type == CadEntityType.polyline)) {
      if (category == CadFeatureCategory.road || category == CadFeatureCategory.unknown) {
        category = CadFeatureCategory.surveyAlignment;
        reasons.add('Linework on survey station layer connecting control points');
      }
    }

    // Check Road Candidate Evidence
    final roadCand = roadCandidates[entity.handle];
    if (roadCand != null && category != CadFeatureCategory.surveyAlignment) {
      if (category == CadFeatureCategory.unknown || category == CadFeatureCategory.road) {
        category = roadCand.isCenterline ? CadFeatureCategory.roadCenterline : CadFeatureCategory.road;
      }
      geomScore = 0.90;
      rawLength = roadCand.lengthMeters;
      rawWidth = roadCand.estimatedWidthMeters;
      reasons.add('Parallel boundary / road centerline network detected');
      evidence.add('Raw Length: ${rawLength.toStringAsFixed(1)}, Width: ${rawWidth.toStringAsFixed(1)}');
    }

    // Check Plot/Building Candidate Evidence
    final plotCand = plotCandidates[entity.handle];
    if (plotCand != null && category != CadFeatureCategory.surveyAlignment) {
      rawArea = plotCand.areaSquareMeters;
      rawPerimeter = plotCand.perimeterMeters;
      corners = plotCand.vertices;

      if (category == CadFeatureCategory.unknown) {
        category = (rawArea * unitScaleFactor * unitScaleFactor) > 120.0 ? CadFeatureCategory.landPlot : CadFeatureCategory.building;
      }
      geomScore = 0.92;
      reasons.add('Closed polygon loop structure (${plotCand.vertices.length} vertices)');
      evidence.add('Raw Area: ${rawArea.toStringAsFixed(2)}, Perimeter: ${rawPerimeter.toStringAsFixed(2)}');
    }

    // Handle Survey Point Entities
    if (entity.type == CadEntityType.point) {
      category = CadFeatureCategory.surveyPoint;
      geomScore = 0.95;
      final pt = entity.points.isNotEmpty ? entity.points.first : const Vector3D(0, 0, 0);
      return CadFeatureModel(
        id: entity.handle,
        primaryHandle: entity.handle,
        sourceHandles: [entity.handle],
        category: category,
        nativeLayer: entity.layerName,
        confidenceScore: 0.95,
        confidenceTier: ConfidenceTier.high,
        reasons: ['Entity is POINT or layer matched survey station keyword'],
        evidence: ['Type: POINT', 'Layer: ${entity.layerName}'],
        easting: pt.x,
        northing: pt.y,
        elevation: pt.z,
        associatedLabel: textResult.associatedLabel,
        sourceUnits: document.insUnits,
        isUnitless: document.insUnits == CadUnits.unitless || document.insUnits == CadUnits.unknown,
      );
    }

    // Handle Text Entities
    if (entity.type == CadEntityType.text || entity.type == CadEntityType.mtext) {
      final pt = entity.points.isNotEmpty ? entity.points.first : const Vector3D(0, 0, 0);
      return CadFeatureModel(
        id: entity.handle,
        primaryHandle: entity.handle,
        sourceHandles: [entity.handle],
        category: CadFeatureCategory.textLabel,
        nativeLayer: entity.layerName,
        confidenceScore: 0.98,
        confidenceTier: ConfidenceTier.high,
        reasons: ['Entity type is TEXT/MTEXT'],
        evidence: ['Content: "${entity.textContent}"'],
        easting: pt.x,
        northing: pt.y,
        associatedLabel: entity.textContent,
        sourceUnits: document.insUnits,
        isUnitless: document.insUnits == CadUnits.unitless || document.insUnits == CadUnits.unknown,
      );
    }

    final double calcRawLength = rawLength > 0 ? rawLength : calculatePolylineLength(entity.points);
    final double scaledLength = calcRawLength * unitScaleFactor;
    final double scaledPerimeter = rawPerimeter * unitScaleFactor;
    final double scaledWidth = rawWidth * unitScaleFactor;
    final double scaledArea = rawArea * unitScaleFactor * unitScaleFactor;

    final double compositeScore = (layerScore * 0.40) + (geomScore * 0.30) + (textScore * 0.20) + (topoScore * 0.10);
    final ConfidenceTier tier = _scoreToTier(compositeScore);

    return CadFeatureModel(
      id: entity.handle,
      primaryHandle: entity.handle,
      sourceHandles: plotCand?.sourceHandles ?? roadCand?.sourceHandles ?? [entity.handle],
      category: category,
      nativeLayer: entity.layerName,
      confidenceScore: compositeScore,
      confidenceTier: tier,
      reasons: reasons,
      evidence: evidence,
      sourceUnits: document.insUnits,
      isUnitless: document.insUnits == CadUnits.unitless || document.insUnits == CadUnits.unknown,
      rawArea: rawArea,
      rawPerimeter: rawPerimeter,
      rawLength: calcRawLength,
      areaSquareMeters: scaledArea,
      perimeterMeters: scaledPerimeter,
      lengthMeters: scaledLength,
      estimatedWidthMeters: scaledWidth,
      cornerCoordinates: corners,
      associatedLabel: textResult.associatedLabel,
      plotNumber: textResult.plotNumber,
      roadName: textResult.roadName,
    );
  }

  static void _enrichSpatialTopology(
    Map<String, CadFeatureModel> features,
    CadDocumentModel document,
  ) {
    final roadFeatures = features.values.where((f) => f.category == CadFeatureCategory.road || f.category == CadFeatureCategory.roadBoundary || f.category == CadFeatureCategory.roadCenterline).toList();

    for (final featKey in features.keys.toList()) {
      final feat = features[featKey]!;
      if (feat.category == CadFeatureCategory.landPlot && feat.cornerCoordinates.length >= 3) {
        final frontage = CadTopologyEngine.calculateRoadFrontage(
          plotVertices: feat.cornerCoordinates,
          roadFeatures: roadFeatures,
          entities: document.entities,
        );

        if (frontage > 0) {
          features[featKey] = feat.copyWith(roadFrontageMeters: frontage);
        }
      }
    }
  }

  static ConfidenceTier _scoreToTier(double score) {
    if (score >= 0.80) return ConfidenceTier.high;
    if (score >= 0.50) return ConfidenceTier.medium;
    if (score >= 0.20) return ConfidenceTier.low;
    return ConfidenceTier.unknown;
  }

  /// Calculates Shoelace Area for 2D polygon vertices.
  static double calculateShoelaceArea(List<Vector3D> points) {
    if (points.length < 3) return 0.0;
    double areaSum = 0.0;
    final int n = points.length;

    for (int i = 0; i < n; i++) {
      final j = (i + 1) % n;
      areaSum += points[i].x * points[j].y;
      areaSum -= points[j].x * points[i].y;
    }

    return (areaSum.abs() / 2.0);
  }

  /// Calculates total 2D length or closed perimeter of polyline vertex sequence.
  static double calculatePolylineLength(List<Vector3D> points, {bool isClosed = true}) {
    if (points.length < 2) return 0.0;
    double lengthSum = 0.0;

    for (int i = 0; i < points.length - 1; i++) {
      final dx = points[i + 1].x - points[i].x;
      final dy = points[i + 1].y - points[i].y;
      lengthSum += math.sqrt(dx * dx + dy * dy);
    }

    // Include closing segment if closed polygon and last point != first point
    if (isClosed && points.length >= 3) {
      final dx = points.first.x - points.last.x;
      final dy = points.first.y - points.last.y;
      if (dx.abs() > 1e-6 || dy.abs() > 1e-6) {
        lengthSum += math.sqrt(dx * dx + dy * dy);
      }
    }

    return lengthSum;
  }
}
