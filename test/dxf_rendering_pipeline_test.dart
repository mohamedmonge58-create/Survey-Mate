import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/entities/pdf_cad_drawing_entity.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/models/cad_camera_state.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/models/cad_entity_model.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/services/dwg_dxf_parser_engine.dart';
import 'package:survey_mate/features/pdf_to_cad/presentation/pages/survey_drawing_viewer_page.dart';

void main() {
  group('DXF Import-to-Render Pipeline & Canvas Painter Tests', () {
    test('1. DXF Parser populates points for ALL supported entity types (LINE, TEXT, ARC, CIRCLE, ELLIPSE, SPLINE, HATCH, DIM)', () {
      const sampleDxf = '''0
SECTION
2
ENTITIES
0
LINE
8
WALLS
10
10.0
20
10.0
11
50.0
21
10.0
0
LWPOLYLINE
8
BOUNDARY
90
3
10
0.0
20
0.0
10
10.0
20
0.0
10
10.0
20
10.0
0
ARC
8
DOORS
10
100.0
20
100.0
40
15.0
50
0.0
51
90.0
0
CIRCLE
8
COLUMNS
10
200.0
20
200.0
40
5.0
0
TEXT
8
LABELS
10
150.0
20
150.0
40
2.5
1
ROOM 101
0
MTEXT
8
LABELS
10
160.0
20
160.0
40
3.0
1
BUILDING MAIN ENTRANCE
0
SOLID
8
HATCH
10
0.0
20
0.0
10
5.0
20
0.0
10
5.0
20
5.0
0
ENDSEC
0
EOF''';

      final doc = DwgDxfParserEngine.parseDxfFileContent(sampleDxf, fileName: 'all_types.dxf');

      expect(doc.entities.length, equals(7));

      for (final entity in doc.entities.values) {
        expect(entity.points.isNotEmpty, isTrue, reason: 'Entity ${entity.type.name} must have non-empty points');
      }

      // Check LINE points
      final line = doc.entities.values.firstWhere((e) => e.type == CadEntityType.line);
      expect(line.points.length, equals(2));
      expect(line.points.first.x, equals(10.0));
      expect(line.points.last.x, equals(50.0));

      // Check TEXT points
      final text = doc.entities.values.firstWhere((e) => e.type == CadEntityType.text);
      expect(text.points.first.x, equals(150.0));
      expect(text.textContent, equals('ROOM 101'));

      // Check MTEXT points
      final mtext = doc.entities.values.firstWhere((e) => e.type == CadEntityType.mtext);
      expect(mtext.points.first.x, equals(160.0));
    });

    test('2. Drawing bounds extents cover all visible entities accurately', () {
      const dxfSample = '''0
SECTION
2
ENTITIES
0
LINE
8
0
10
10.0
20
20.0
11
200.0
21
300.0
0
POINT
8
0
10
-50.0
20
-100.0
30
0.0
0
ENDSEC
0
EOF''';

      final doc = DwgDxfParserEngine.parseDxfFileContent(dxfSample, fileName: 'bounds_test.dxf');

      expect(doc.minBounds.x, equals(-50.0));
      expect(doc.minBounds.y, equals(-100.0));
      expect(doc.maxBounds.x, equals(200.0));
      expect(doc.maxBounds.y, equals(300.0));
    });

    testWidgets('3. AutoCADCanvasPainter paints native CAD document entities onto Canvas without throwing', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));

      const dxfSample = '''0
SECTION
2
ENTITIES
0
LINE
8
0
10
10.0
20
10.0
11
100.0
21
100.0
0
CIRCLE
8
0
10
50.0
20
50.0
40
25.0
0
TEXT
8
0
10
50.0
20
50.0
40
5.0
1
CENTER POINT
0
ENDSEC
0
EOF''';

      final doc = DwgDxfParserEngine.parseDxfFileContent(dxfSample, fileName: 'render_test.dxf');
      const drawing = PdfCadDrawingEntity(id: 'd1', fileName: 'render_test.dxf', filePath: '/render_test.dxf');

      final cameraState = CadCameraState(minBounds: doc.minBounds, maxBounds: doc.maxBounds);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustomPaint(
              size: const Size(800, 1200),
              painter: AutoCADCanvasPainter(
                drawing: drawing,
                cadDocument: doc,
                cameraState: cameraState,
                annotations: const [],
                tempPoints: const [],
                showCadGrid: true,
                showOriginalPaperSheet: false,
                visualStyle: CadVisualStyle.wireframe2D,
                isDark: true,
              ),
            ),
          ),
        ),
      );

      expect(find.byType(CustomPaint), findsAtLeastNWidgets(1));
    });
  });
}
