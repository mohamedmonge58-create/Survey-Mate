import 'package:flutter_test/flutter_test.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/models/cad_document_model.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/models/cad_entity_model.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/models/cad_feature_model.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/services/cad_feature_recognizer.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/services/cad_layer_classifier.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/services/cad_plot_detection_engine.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/services/cad_road_detection_engine.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/services/cad_text_association_engine.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/services/cad_topology_engine.dart';

void main() {
  group('Full Intelligent CAD Understanding & Analysis Engine Tests', () {
    test('1. Layer Classifier recognizes Arabic & English engineering names', () {
      final roadArabic = CadLayerClassifier.classifyLayerName('شوارع_رئيسية_15م');
      expect(roadArabic.category, equals(CadFeatureCategory.road));
      expect(roadArabic.confidenceScore, greaterThanOrEqualTo(0.85));

      final plotArabic = CadLayerClassifier.classifyLayerName('قطعة_أرض_تقسيم');
      expect(plotArabic.category, equals(CadFeatureCategory.landPlot));

      final bldgEng = CadLayerClassifier.classifyLayerName('BLDG_FOOTPRINT');
      expect(bldgEng.category, equals(CadFeatureCategory.building));

      final surveyEng = CadLayerClassifier.classifyLayerName('SURVEY_CONTROL_POINTS');
      expect(surveyEng.category, equals(CadFeatureCategory.surveyPoint));
    });

    test('2. Multi-LINE plot assembly reconstructs closed parcel loops', () {
      final lines = [
        const CadEntityModel(handle: 'l1', type: CadEntityType.line, layerName: 'BOUNDARY', points: [Vector3D(0, 0), Vector3D(20, 0)]),
        const CadEntityModel(handle: 'l2', type: CadEntityType.line, layerName: 'BOUNDARY', points: [Vector3D(20, 0), Vector3D(20, 30)]),
        const CadEntityModel(handle: 'l3', type: CadEntityType.line, layerName: 'BOUNDARY', points: [Vector3D(20, 30), Vector3D(0, 30)]),
        const CadEntityModel(handle: 'l4', type: CadEntityType.line, layerName: 'BOUNDARY', points: [Vector3D(0, 30), Vector3D(0, 0)]),
      ];

      final assembled = CadPlotDetectionEngine.assemblePlotPolygons(lineAndPolylineEntities: lines);

      expect(assembled.isNotEmpty, isTrue);
      expect(assembled.first.areaSquareMeters, equals(600.0)); // 20m x 30m
      expect(assembled.first.isClosed, isTrue);
    });

    test('3. Parallel line road engine estimates road width and centerline', () {
      final roadLines = [
        const CadEntityModel(handle: 'b1', type: CadEntityType.line, layerName: 'ROAD_BORDER', points: [Vector3D(0, 0), Vector3D(100, 0)]),
        const CadEntityModel(handle: 'b2', type: CadEntityType.line, layerName: 'ROAD_BORDER', points: [Vector3D(0, 15), Vector3D(100, 15)]),
      ];

      final detectedRoads = CadRoadDetectionEngine.detectRoads(lineEntities: roadLines);

      expect(detectedRoads.isNotEmpty, isTrue);
      final road = detectedRoads.first;
      expect(road.estimatedWidthMeters, equals(15.0)); // 15m road width
      expect(road.centerlinePoints.first.y, equals(7.5)); // Centerline at y = 7.5
    });

    test('4. Text association engine extracts plot numbers & elevations', () {
      const targetEntity = CadEntityModel(
        handle: 'plot_1',
        type: CadEntityType.lwpolyline,
        layerName: 'PARCEL',
        points: [Vector3D(10, 10), Vector3D(50, 10), Vector3D(50, 50), Vector3D(10, 50)],
      );

      final textEntities = [
        const CadEntityModel(handle: 't1', type: CadEntityType.text, layerName: 'LABELS', textContent: 'قطعة 14/B', points: [Vector3D(25, 25)]),
        const CadEntityModel(handle: 't2', type: CadEntityType.text, layerName: 'LABELS', textContent: 'EL: 105.50m', points: [Vector3D(25, 30)]),
      ];

      final res = CadTextAssociationEngine.associateTextWithEntity(
        targetEntity: targetEntity,
        textEntities: textEntities,
      );

      expect(res.plotNumber, equals('14/B'));
      expect(res.associationConfidence, greaterThan(0.90));
    });

    test('5. Topology engine detects Ray-Casting point-in-polygon containment', () {
      final poly = [const Vector3D(0, 0), const Vector3D(100, 0), const Vector3D(100, 100), const Vector3D(0, 100)];

      expect(CadTopologyEngine.isPointInsidePolygon(const Vector3D(50, 50), poly), isTrue);
      expect(CadTopologyEngine.isPointInsidePolygon(const Vector3D(150, 50), poly), isFalse);
    });

    test('6. Full End-to-End Document Analysis produces non-destructive feature AST', () {
      final doc = CadDocumentModel(
        fileName: 'full_drawing.dxf',
        filePath: '/tmp/full.dxf',
        entities: {
          'p1': const CadEntityModel(
            handle: 'p1',
            type: CadEntityType.lwpolyline,
            layerName: 'PARCEL_BOUNDARY',
            points: [Vector3D(0, 0), Vector3D(30, 0), Vector3D(30, 40), Vector3D(0, 40)],
          ),
          't1': const CadEntityModel(
            handle: 't1',
            type: CadEntityType.text,
            layerName: 'TEXT_ANNOTATIONS',
            textContent: 'قطعة 55',
            points: [Vector3D(15, 20)],
          ),
          'pt1': const CadEntityModel(
            handle: 'pt1',
            type: CadEntityType.point,
            layerName: 'SURVEY_CONTROL',
            points: [Vector3D(500100.0, 2700200.0, 120.5)],
          ),
        },
      );

      final featureDoc = CadFeatureRecognizer.analyzeDocument(document: doc);

      expect(featureDoc.features.length, equals(3));
      final plot = featureDoc.features['p1']!;
      expect(plot.category, equals(CadFeatureCategory.landPlot));
      expect(plot.areaSquareMeters, equals(1200.0)); // 30m x 40m
      expect(plot.plotNumber, equals('55'));
      expect(plot.confidenceTier, equals(ConfidenceTier.high));

      final surveyPt = featureDoc.features['pt1']!;
      expect(surveyPt.category, equals(CadFeatureCategory.surveyPoint));
      expect(surveyPt.easting, equals(500100.0));
      expect(surveyPt.elevation, equals(120.5));
    });
  });
}
