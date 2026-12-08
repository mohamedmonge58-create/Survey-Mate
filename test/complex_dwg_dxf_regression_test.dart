import 'package:flutter_test/flutter_test.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/models/cad_entity_model.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/models/cad_feature_model.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/services/dwg_dxf_parser_engine.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/services/cad_feature_recognizer.dart';

void main() {
  group('Complex DWG/DXF Masterplan Parsing & Rendering Regression Tests', () {
    late String complexDxfContent;

    setUp(() {
      // Complex multi-layer masterplan DXF fixture containing lines, polyline bulges, arcs, text, hatches, dimensions, and block inserts
      final List<String> lines = [
        '0', 'SECTION', '2', 'HEADER', '9', r'$ACADVER', '1', 'AC1015',
        '9', r'$INSUNITS', '70', '6', // Meters
        '9', r'$EXTMIN', '10', '500000.0', '20', '2700000.0', '30', '0.0',
        '9', r'$EXTMAX', '10', '502500.0', '20', '2701500.0', '30', '50.0',
        '0', 'ENDSEC',
        '0', 'SECTION', '2', 'TABLES',
        '0', 'TABLE', '2', 'LAYER', '70', '5',
        '0', 'LAYER', '2', 'LAND_PLOTS', '70', '0', '62', '3', '6', 'CONTINUOUS',
        '0', 'LAYER', '2', 'ROADS_AXIS', '70', '0', '62', '1', '6', 'CENTER',
        '0', 'LAYER', '2', 'BUILDINGS', '70', '0', '62', '5', '6', 'CONTINUOUS',
        '0', 'LAYER', '2', 'SURVEY_POINTS', '70', '0', '62', '4', '6', 'CONTINUOUS',
        '0', 'LAYER', '2', 'TEXT_LABELS', '70', '0', '62', '7', '6', 'CONTINUOUS',
        '0', 'ENDTAB', '0', 'ENDSEC',
        '0', 'SECTION', '2', 'BLOCKS',
        '0', 'BLOCK', '2', 'TREE_BLOCK', '10', '0.0', '20', '0.0', '30', '0.0',
        '0', 'CIRCLE', '8', 'TREE_BLOCK', '10', '0.0', '20', '0.0', '40', '2.5',
        '0', 'ENDBLK',
        '0', 'ENDSEC',
        '0', 'SECTION', '2', 'ENTITIES',
      ];

      // Generate 25 Land Plot LWPOLYLINE closed loops
      for (int i = 0; i < 25; i++) {
        final double baseX = 500000.0 + (i % 5) * 450.0;
        final double baseY = 2700000.0 + (i ~/ 5) * 250.0;
        lines.addAll([
          '0', 'LWPOLYLINE', '8', 'LAND_PLOTS', '90', '4', '70', '1',
          '10', '$baseX', '20', '$baseY',
          '10', '${baseX + 400.0}', '20', '$baseY',
          '10', '${baseX + 400.0}', '20', '${baseY + 200.0}',
          '10', '$baseX', '20', '${baseY + 200.0}',
        ]);
        // Label for plot
        lines.addAll([
          '0', 'TEXT', '8', 'TEXT_LABELS',
          '10', '${baseX + 200.0}', '20', '${baseY + 100.0}', '30', '0.0',
          '40', '5.0', '1', 'PLOT_${101 + i}',
        ]);
      }

      // Generate Road Centerline LWPOLYLINE with Bulge Arc
      lines.addAll([
        '0', 'LWPOLYLINE', '8', 'ROADS_AXIS', '90', '3', '70', '0',
        '10', '500000.0', '20', '2700500.0', '42', '0.41421356', // 45 deg arc bulge
        '10', '501250.0', '20', '2700800.0',
        '10', '502500.0', '20', '2700500.0',
      ]);

      // Generate 50 Survey Stations (POINT + TEXT)
      for (int i = 0; i < 50; i++) {
        final double px = 500000.0 + i * 48.0;
        final double py = 2700000.0 + (i % 10) * 140.0;
        lines.addAll([
          '0', 'POINT', '8', 'SURVEY_POINTS',
          '10', '$px', '20', '$py', '30', '${100.0 + i * 0.2}',
          '0', 'TEXT', '8', 'TEXT_LABELS',
          '10', '${px + 1.0}', '20', '${py + 1.0}', '30', '${100.0 + i * 0.2}',
          '40', '2.5', '1', 'STN_${1001 + i}',
        ]);
      }

      // Insert Block References
      for (int i = 0; i < 10; i++) {
        lines.addAll([
          '0', 'INSERT', '2', 'TREE_BLOCK', '8', 'LAND_PLOTS',
          '10', '${500100.0 + i * 200.0}', '20', '2700200.0', '30', '0.0',
          '41', '1.0', '42', '1.0', '43', '1.0',
        ]);
      }

      lines.addAll(['0', 'ENDSEC', '0', 'EOF']);
      complexDxfContent = lines.join('\n');
    });

    test('1. DwgDxfParserEngine parses all entities in complex masterplan (Fails if reduced to 2 points)', () {
      final doc = DwgDxfParserEngine.parseDxfFileContent(complexDxfContent, fileName: 'complex_masterplan.dxf');

      expect(doc, isNotNull);
      expect(doc.entities.length, greaterThan(100), reason: 'Complex masterplan must contain over 100 entities');
      expect(doc.layers.length, greaterThanOrEqualTo(5), reason: 'Must parse all 5 layers');
      expect(doc.blocks.containsKey('TREE_BLOCK'), isTrue, reason: 'Must parse block definition');

      // Count by type
      int pointCount = 0;
      int polylineCount = 0;
      int textCount = 0;
      int insertCount = 0;

      for (final entity in doc.entities.values) {
        if (entity.type == CadEntityType.point) pointCount++;
        if (entity.type == CadEntityType.lwpolyline || entity.type == CadEntityType.polyline) polylineCount++;
        if (entity.type == CadEntityType.text || entity.type == CadEntityType.mtext) textCount++;
        if (entity.type == CadEntityType.blockInsert) insertCount++;
      }

      expect(pointCount, equals(50));
      expect(polylineCount, equals(26)); // 25 plots + 1 road
      expect(textCount, equals(75)); // 25 plot labels + 50 station labels
      expect(insertCount, equals(10)); // 10 tree block inserts
    });

    test('2. CadFeatureRecognizer interprets complex document into semantic features', () {
      final doc = DwgDxfParserEngine.parseDxfFileContent(complexDxfContent, fileName: 'complex_masterplan.dxf');
      final featureDoc = CadFeatureRecognizer.analyzeDocument(document: doc);

      expect(featureDoc, isNotNull);
      expect(featureDoc.features.length, greaterThan(50));

      final plots = featureDoc.features.values.where((f) => f.category == CadFeatureCategory.landPlot).toList();
      expect(plots.length, greaterThanOrEqualTo(20));

      final roads = featureDoc.features.values.where((f) => f.category == CadFeatureCategory.roadCenterline || f.category == CadFeatureCategory.road).toList();
      expect(roads.length, greaterThanOrEqualTo(1));
    });

    test('3. Document bounds encompass entire coordinate extents (500000m to 502500m)', () {
      final doc = DwgDxfParserEngine.parseDxfFileContent(complexDxfContent, fileName: 'complex_masterplan.dxf');

      expect(doc.minBounds.x, closeTo(500000.0, 1.0));
      expect(doc.maxBounds.x, closeTo(502500.0, 1.0));
      expect(doc.minBounds.y, closeTo(2700000.0, 1.0));
      expect(doc.maxBounds.y, closeTo(2701500.0, 1.0));
    });
  });
}
