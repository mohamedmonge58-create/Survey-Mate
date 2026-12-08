import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/models/cad_entity_model.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/services/dwg_dxf_parser_engine.dart';

void main() {
  test('Parse real user converted DXF file from downloads', () {
    final file = File(r'C:\Users\HP - Z440\Downloads\ACAD-point26-9-2026 - Copy-Model_converted.dxf');
    expect(file.existsSync(), isTrue);

    final content = file.readAsStringSync();
    final doc = DwgDxfParserEngine.parseDxfFileContent(content, fileName: file.path);

    expect(doc.entities.length, equals(9));

    final Map<CadEntityType, int> counts = {};
    for (final e in doc.entities.values) {
      counts[e.type] = (counts[e.type] ?? 0) + 1;
    }

    expect(counts[CadEntityType.point], equals(2));
    expect(counts[CadEntityType.text], equals(6));
    expect(counts[CadEntityType.lwpolyline], equals(1));
  });
}
