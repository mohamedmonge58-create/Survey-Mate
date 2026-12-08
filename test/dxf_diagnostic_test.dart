import 'package:flutter_test/flutter_test.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/models/cad_entity_model.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/services/dwg_dxf_parser_engine.dart';

void main() {
  test('DXF Diagnostic Test: Inspect entity counts, bounds, layers, and INSERT expansion', () {
    const dxfSample = '''0
SECTION
2
HEADER
9
\$ACADVER
1
AC1015
9
\$EXTMIN
10
500120.50
20
2700140.20
30
0.0
9
\$EXTMAX
10
500850.00
20
2700980.50
30
45.25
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
ROAD_CENTERLINE
70
0
62
4
0
LAYER
2
HIDDEN_LAYER
70
0
62
-3
0
ENDTAB
0
ENDSEC
0
SECTION
2
BLOCKS
0
BLOCK
2
TREE_BLOCK
10
10.0
20
10.0
30
0.0
0
CIRCLE
8
0
10
10.0
20
10.0
40
5.0
0
LINE
8
0
10
5.0
20
10.0
11
15.0
21
10.0
0
ENDBLK
0
ENDSEC
0
SECTION
2
ENTITIES
0
LINE
8
ROAD_CENTERLINE
10
500150.00
20
2700200.00
11
500350.00
21
2700400.00
0
LWPOLYLINE
8
PLOT_BOUNDARIES
90
4
70
1
10
500200.00
20
2700300.00
42
0.5
10
500300.00
20
2700300.00
10
500300.00
20
2700400.00
10
500200.00
20
2700400.00
0
ARC
8
ROAD_CENTERLINE
10
500400.00
20
2700500.00
40
50.0
50
0.0
51
90.0
0
CIRCLE
8
0
10
500500.00
20
2700600.00
40
25.0
0
TEXT
8
STATION_TEXT
10
500160.00
20
2700210.00
40
2.5
1
ST-101
0
INSERT
8
0
2
TREE_BLOCK
10
500600.00
20
2700700.00
41
1.0
42
1.0
50
0.0
0
ENDSEC
0
EOF''';

    final doc = DwgDxfParserEngine.parseDxfFileContent(
      dxfSample,
      fileName: 'diagnostic_sample.dxf',
    );

    expect(doc.acadVersion, equals('AC1015'));
    expect(doc.minBounds.x, equals(500120.50));
    expect(doc.maxBounds.x, equals(500850.00));
    expect(doc.layers.length, equals(5));

    expect(doc.layers['ROAD_CENTERLINE']!.isVisible, isTrue);
    expect(doc.layers['HIDDEN_LAYER']!.isVisible, isFalse);

    expect(doc.blocks.length, equals(1));
    expect(doc.entities.values.where((e) => e.type == CadEntityType.line).length, equals(2));
    expect(doc.entities.values.where((e) => e.type == CadEntityType.circle).length, equals(2));
  });
}
