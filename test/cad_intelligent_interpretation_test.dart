import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/models/cad_document_model.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/models/cad_entity_model.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/models/cad_feature_model.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/services/cad_feature_recognizer.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/services/cad_spatial_index.dart';

void main() {
  group('Intelligent CAD Interpretation & Spatial Index Unit Tests', () {
    test('1. Classifies Arabic and English layer names accurately', () {
      final doc = CadDocumentModel(
        fileName: 'arabic_layer_test.dxf',
        filePath: '/tmp/test.dxf',
        entities: {
          'h_road': const CadEntityModel(
            handle: 'h_road',
            type: CadEntityType.lwpolyline,
            layerName: 'شارع_رئيسي_20م',
            points: [Vector3D(0, 0, 0), Vector3D(100, 0, 0)],
          ),
          'h_plot': const CadEntityModel(
            handle: 'h_plot',
            type: CadEntityType.lwpolyline,
            layerName: 'قطعة_أرض_14',
            points: [
              Vector3D(0, 0, 0),
              Vector3D(20, 0, 0),
              Vector3D(20, 30, 0),
              Vector3D(0, 30, 0),
            ],
          ),
          'h_bldg': const CadEntityModel(
            handle: 'h_bldg',
            type: CadEntityType.lwpolyline,
            layerName: 'مبنى_سكني',
            points: [
              Vector3D(5, 5, 0),
              Vector3D(15, 5, 0),
              Vector3D(15, 20, 0),
              Vector3D(5, 20, 0),
            ],
          ),
          'h_survey': const CadEntityModel(
            handle: 'h_survey',
            type: CadEntityType.point,
            layerName: 'مساحة_ميدانية',
            points: [Vector3D(500120.5, 2700150.8, 654.32)],
          ),
        },
      );

      final featureDoc = CadFeatureRecognizer.analyzeDocument(document: doc);

      expect(featureDoc.features['h_road']!.category, equals(CadFeatureCategory.road));
      expect(featureDoc.features['h_plot']!.category, equals(CadFeatureCategory.landPlot));
      expect(featureDoc.features['h_bldg']!.category, equals(CadFeatureCategory.building));
      expect(featureDoc.features['h_survey']!.category, equals(CadFeatureCategory.surveyPoint));
    });

    test('2. Calculates Shoelace polygon area (20m x 30m = 600m²)', () {
      final doc = CadDocumentModel(
        fileName: 'shoelace_test.dxf',
        filePath: '/tmp/test.dxf',
        entities: {
          'p1': const CadEntityModel(
            handle: 'p1',
            type: CadEntityType.lwpolyline,
            layerName: 'PARCEL',
            points: [
              Vector3D(0, 0, 0),
              Vector3D(20, 0, 0),
              Vector3D(20, 30, 0),
              Vector3D(0, 30, 0),
            ],
          ),
        },
      );

      final featureDoc = CadFeatureRecognizer.analyzeDocument(document: doc);
      final plotFeature = featureDoc.features['p1']!;

      expect(plotFeature.areaSquareMeters, equals(600.0));
      expect(plotFeature.perimeterMeters, equals(100.0)); // 2*(20+30)
      expect(plotFeature.formattedAreaArabic.contains('600.00 م²'), isTrue);
    });

    test('3. Spatial Index performs fast O(log N) range queries', () {
      final index = CadSpatialIndex(cellSize: 50.0);
      final entities = [
        const CadEntityModel(
          handle: 'e1',
          type: CadEntityType.point,
          layerName: '0',
          points: [Vector3D(10, 10, 0)],
        ),
        const CadEntityModel(
          handle: 'e2',
          type: CadEntityType.point,
          layerName: '0',
          points: [Vector3D(500, 500, 0)],
        ),
      ];

      index.buildIndex(entities);

      final resultsNearOrigin = index.queryRect(const Rect.fromLTWH(0, 0, 100, 100));
      expect(resultsNearOrigin.length, equals(1));
      expect(resultsNearOrigin.first.handle, equals('e1'));

      final nearest = index.queryNearest(const Vector3D(12, 12, 0), 20.0);
      expect(nearest.isNotEmpty, isTrue);
      expect(nearest.first.handle, equals('e1'));
    });

    test('4. Text-to-geometry spatial proximity matches plot number', () {
      final doc = CadDocumentModel(
        fileName: 'text_assoc_test.dxf',
        filePath: '/tmp/test.dxf',
        entities: {
          'plot_a': const CadEntityModel(
            handle: 'plot_a',
            type: CadEntityType.lwpolyline,
            layerName: 'PARCEL_BOUNDARY',
            points: [
              Vector3D(100, 100, 0),
              Vector3D(150, 100, 0),
              Vector3D(150, 150, 0),
              Vector3D(100, 150, 0),
            ],
          ),
          'txt_plot': const CadEntityModel(
            handle: 'txt_plot',
            type: CadEntityType.text,
            layerName: 'TEXT_LABELS',
            textContent: 'قطعة 14/A',
            points: [Vector3D(120, 120, 0)],
          ),
        },
      );

      final featureDoc = CadFeatureRecognizer.analyzeDocument(document: doc);
      final plotFeature = featureDoc.features['plot_a']!;

      expect(plotFeature.plotNumber.isNotEmpty, isTrue);
      expect(plotFeature.plotNumber.contains('14'), isTrue);
    });

    test('5. User classification override is persisted non-destructively', () {
      final doc = CadDocumentModel(
        fileName: 'override_test.dxf',
        filePath: '/tmp/test.dxf',
        entities: {
          'unk_1': const CadEntityModel(
            handle: 'unk_1',
            type: CadEntityType.lwpolyline,
            layerName: 'UNKNOWN_LAYER',
            points: [Vector3D(0, 0, 0), Vector3D(10, 0, 0)],
          ),
        },
      );

      final userOverride = CadFeatureModel(
        id: 'unk_1',
        primaryHandle: 'unk_1',
        category: CadFeatureCategory.roadCenterline,
        nativeLayer: 'UNKNOWN_LAYER',
        confidenceScore: 1.0,
        confidenceTier: ConfidenceTier.high,
        isUserOverridden: true,
        reasons: ['User manually assigned as road centerline'],
      );

      final featureDoc = CadFeatureRecognizer.analyzeDocument(
        document: doc,
        userOverrides: {'unk_1': userOverride},
      );

      final feature = featureDoc.features['unk_1']!;
      expect(feature.category, equals(CadFeatureCategory.roadCenterline));
      expect(feature.isUserOverridden, isTrue);
      expect(feature.confidenceScore, equals(1.0));
      // Verify original CAD entity in document remains untouched
      expect(doc.entities['unk_1']!.layerName, equals('UNKNOWN_LAYER'));
    });
  });
}
