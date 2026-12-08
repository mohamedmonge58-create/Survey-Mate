import 'package:flutter_test/flutter_test.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/services/cad_encoding_utils.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/services/dwg_dxf_parser_engine.dart';

void main() {
  group('Generic CAD Engine & Encoding Unit Tests', () {
    test('1. Detects DWG binary magic header bytes (AC10xx)', () {
      final dwgBytes = [0x41, 0x43, 0x31, 0x30, 0x32, 0x37]; // AC1027
      final format = CadEncodingUtils.detectCadFormat(dwgBytes);
      expect(format, equals(CadFileFormat.dwgBinary));
    });

    test('2. Decodes AutoCAD special escapes (%%c, %%d, %%p, \\U+XXXX)', () {
      const raw = r'%%c200mm \U+0623\U+062D\U+0645\U+062F %%d45 %%p0.05';
      final decoded = CadEncodingUtils.decodeDxfText(raw);

      expect(decoded.contains('Ø200mm'), isTrue);
      expect(decoded.contains('أحمد'), isTrue);
      expect(decoded.contains('°45'), isTrue);
      expect(decoded.contains('±0.05'), isTrue);
    });

    test('3. Block definitions are isolated and not added to WCS entity list or bounds', () {
      const dxfSample = '''0
SECTION
2
HEADER
9
\$EXTMIN
10
500.0
20
500.0
30
0.0
9
\$EXTMAX
10
600.0
20
600.0
30
0.0
0
ENDSEC
0
SECTION
2
BLOCKS
0
BLOCK
2
LOCAL_BLOCK
10
5.0
20
5.0
0
LINE
8
0
10
0.0
20
0.0
11
10.0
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
0
10
500.0
20
500.0
11
600.0
21
600.0
0
ENDSEC
0
EOF''';

      final doc = DwgDxfParserEngine.parseDxfFileContent(dxfSample, fileName: 'test.dxf');

      expect(doc.blocks.containsKey('LOCAL_BLOCK'), isTrue);
      expect(doc.minBounds.x, equals(500.0)); // Block entity at (0,0) did NOT pull minBounds to 0!
      expect(doc.entities.length, equals(1)); // Only top-level WCS line in entities!
    });

    test('4. INSERT block reference expansion subtracts base point B and applies scale/rotation', () {
      const dxfSample = '''0
SECTION
2
BLOCKS
0
BLOCK
2
RECT_BLOCK
10
10.0
20
10.0
30
0.0
0
LINE
8
0
10
10.0
20
10.0
11
20.0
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
INSERT
8
0
2
RECT_BLOCK
10
500.0
20
500.0
41
2.0
42
2.0
50
0.0
0
ENDSEC
0
EOF''';

      final doc = DwgDxfParserEngine.parseDxfFileContent(dxfSample, fileName: 'insert_test.dxf');

      final expandedEntities = doc.entities.values.where((e) => e.handle.contains('_exp_')).toList();
      expect(expandedEntities.length, equals(1));

      final expLine = expandedEntities.first;
      // Local start (10,10) - Base (10,10) = (0,0) -> Transformed = (500, 500)
      expect(expLine.points.first.x, equals(500.0));
      expect(expLine.points.first.y, equals(500.0));
      // Local end (20,10) - Base (10,10) = (10,0) * 2.0 = (20,0) -> Transformed = (520, 500)
      expect(expLine.points.last.x, equals(520.0));
      expect(expLine.points.last.y, equals(500.0));
    });
  });
}
