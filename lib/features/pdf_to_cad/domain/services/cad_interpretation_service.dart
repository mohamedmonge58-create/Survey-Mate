import '../models/cad_classification_model.dart';
import '../models/cad_document_model.dart';
import '../models/cad_entity_model.dart';

class CadInterpretationService {
  /// Classifies document entities into engineering feature types non-destructively.
  static Map<String, EntityClassification> classifyDocumentEntities(
    CadDocumentModel document,
  ) {
    final Map<String, EntityClassification> classifications = {};

    for (final entity in document.entities.values) {
      final classification = classifyEntity(entity);
      classifications[entity.handle] = classification;
    }

    return classifications;
  }

  static EntityClassification classifyEntity(CadEntityModel entity) {
    final String layerUpper = entity.layerName.toUpperCase();
    final String labelUpper = entity.textContent.toUpperCase();

    // 1. Roads & Road Boundaries
    if (layerUpper.contains('ROAD') ||
        layerUpper.contains('STREET') ||
        layerUpper.contains('AVENUE') ||
        layerUpper.contains('HWY')) {
      return EntityClassification(
        entityHandle: entity.handle,
        featureType: CadFeatureType.road,
        confidence: ConfidenceLevel.high,
        reason: 'Layer name contains ROAD/STREET keyword',
        evidence: 'Layer: ${entity.layerName}',
      );
    }

    // 2. Land Plots & Plot Boundaries
    if (layerUpper.contains('PARCEL') ||
        layerUpper.contains('PLOT') ||
        layerUpper.contains('LOT') ||
        layerUpper.contains('BOUNDARY')) {
      final isClosed = (entity.type == CadEntityType.lwpolyline || entity.type == CadEntityType.polyline) && entity.points.length >= 3;
      return EntityClassification(
        entityHandle: entity.handle,
        featureType: isClosed ? CadFeatureType.landPlot : CadFeatureType.plotBoundary,
        confidence: ConfidenceLevel.high,
        reason: 'Layer name contains PARCEL/PLOT keyword',
        evidence: 'Layer: ${entity.layerName}',
      );
    }

    // 3. Buildings & Footprints
    if (layerUpper.contains('BLDG') ||
        layerUpper.contains('BUILDING') ||
        layerUpper.contains('HOUSE') ||
        layerUpper.contains('STRUCTURE')) {
      return EntityClassification(
        entityHandle: entity.handle,
        featureType: CadFeatureType.building,
        confidence: ConfidenceLevel.high,
        reason: 'Layer name contains BLDG/BUILDING keyword',
        evidence: 'Layer: ${entity.layerName}',
      );
    }

    // 4. Survey Points & Station Markers
    if (entity.type == CadEntityType.point ||
        layerUpper.contains('SURVEY') ||
        layerUpper.contains('STATION') ||
        layerUpper.contains('BM') ||
        layerUpper.contains('BENCHMARK')) {
      return EntityClassification(
        entityHandle: entity.handle,
        featureType: CadFeatureType.surveyPoint,
        confidence: ConfidenceLevel.high,
        reason: 'Entity type is POINT or layer contains SURVEY keyword',
        evidence: 'Type: ${entity.type.name}, Layer: ${entity.layerName}',
      );
    }

    // 5. Text Labels & Annotations
    if (entity.type == CadEntityType.text || entity.type == CadEntityType.mtext) {
      return EntityClassification(
        entityHandle: entity.handle,
        featureType: CadFeatureType.textLabel,
        confidence: ConfidenceLevel.high,
        reason: 'Entity type is TEXT/MTEXT',
        evidence: 'Content: "${entity.textContent}"',
      );
    }

    // 6. Dimensions
    if (entity.type == CadEntityType.dimension || labelUpper.contains('DIM')) {
      return EntityClassification(
        entityHandle: entity.handle,
        featureType: CadFeatureType.dimension,
        confidence: ConfidenceLevel.high,
        reason: 'Entity type is DIMENSION',
        evidence: 'Type: DIMENSION',
      );
    }

    // 7. Heuristic classification based on closed polyline geometry
    if ((entity.type == CadEntityType.lwpolyline || entity.type == CadEntityType.polyline) &&
        entity.points.length >= 4) {
      return EntityClassification(
        entityHandle: entity.handle,
        featureType: CadFeatureType.building,
        confidence: ConfidenceLevel.low,
        reason: 'Closed polyline structure with 4+ vertices',
        evidence: 'Geometry: ${entity.points.length} vertices',
      );
    }

    return EntityClassification(
      entityHandle: entity.handle,
      featureType: CadFeatureType.unknown,
      confidence: ConfidenceLevel.unknown,
      reason: 'No matching engineering layer or keyword pattern',
      evidence: 'Layer: ${entity.layerName}, Type: ${entity.type.name}',
    );
  }
}
