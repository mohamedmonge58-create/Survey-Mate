import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/models/cad_color_resolver.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/models/cad_entity_model.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/services/dwg_dxf_parser_engine.dart';

void main() {
  group('DWG/DXF Parser Engine Suite Unit Tests', () {
    test('1. Parses ASCII DXF file and extracts entities and layers', () {
      const dxfContent = '''0
SECTION
2
HEADER
9
\$ACADVER
1
AC1015
9
\$INSUNITS
70
6
0
ENDSEC
0
SECTION
2
TABLES
0
TABLE
2
LAYER
0
LAYER
2
ROAD_LAYER
70
0
62
4
0
ENDTAB
0
ENDSEC
0
SECTION
2
ENTITIES
0
POINT
8
ROAD_LAYER
10
500123.45
20
2700456.78
30
15.50
0
TEXT
8
ROAD_LAYER
10
500123.45
20
2700456.78
40
2.5
1
BM-101
0
ENDSEC
0
EOF''';

      final doc = DwgDxfParserEngine.parseDxfFileContent(
        dxfContent,
        fileName: 'sample_test.dxf',
      );

      expect(doc.entities.length, equals(2));
      expect(doc.layers.containsKey('ROAD_LAYER'), isTrue);
      expect(doc.layers['ROAD_LAYER']!.color.aciIndex, equals(4)); // Cyan

      final pointEntity = doc.entities.values
          .firstWhere((e) => e.type == CadEntityType.point);
      expect(pointEntity.points.first.x, equals(500123.45));
      expect(pointEntity.points.first.y, equals(2700456.78));
      expect(pointEntity.points.first.z, equals(15.50));
    });

    test('2. ACI and TrueColor inheritance resolver works correctly', () {
      const redColor = CadColor.aci(1);
      const yellowColor = CadColor.aci(2);
      const cyanColor = CadColor.aci(4);

      expect(redColor.toFlutterColor(layerColor: yellowColor),
          equals(const Color(0xFFFF0000)));

      const byLayerColor = CadColor.byLayer();
      expect(byLayerColor.toFlutterColor(layerColor: cyanColor),
          equals(const Color(0xFF00FFFF)));

      const byBlockColor = CadColor.byBlock();
      expect(
          byBlockColor.toFlutterColor(
              layerColor: cyanColor, blockColor: redColor),
          equals(const Color(0xFFFF0000)));
    });

    test('3. Parses Polyline with bulge values accurately', () {
      const polyDxf = '''0
SECTION
2
ENTITIES
0
LWPOLYLINE
8
BOUNDARY
90
3
70
1
10
0.0
20
0.0
42
1.0
10
10.0
20
0.0
10
5.0
20
10.0
0
ENDSEC
0
EOF''';

      final doc = DwgDxfParserEngine.parseDxfFileContent(
        polyDxf,
        fileName: 'poly_test.dxf',
      );

      expect(doc.entities.length, equals(1));
      final poly = doc.entities.values.first;
      expect(poly.type, equals(CadEntityType.lwpolyline));
      expect(poly.points.length, equals(3));
      expect(poly.bulges.isNotEmpty, isTrue);
      expect(poly.bulges.first, equals(1.0));
    });
  });
}
