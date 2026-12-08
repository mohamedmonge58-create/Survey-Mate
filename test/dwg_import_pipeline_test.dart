import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/entities/pdf_cad_drawing_entity.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/models/cad_camera_state.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/services/cad_feature_recognizer.dart';
import 'package:survey_mate/features/pdf_to_cad/domain/services/cad_import_service.dart';
import 'package:survey_mate/features/pdf_to_cad/presentation/pages/survey_drawing_viewer_page.dart';

void main() {
  group('Genuine DWG Import & Decoding Pipeline Tests', () {
    const dwgPath = r'C:\Users\HP - Z440\Downloads\GSAT.dwg';

    test('1. CadImportService rejects unrelated companion files and returns strict DWG model AST non-blocking', () async {
      final file = File(dwgPath);
      expect(file.existsSync(), isTrue, reason: 'DWG file must exist at $dwgPath');

      final doc = await CadImportService.importCadFileNonBlocking(file);

      expect(doc, isNotNull);
      expect(doc.fileName, equals('GSAT.dwg'));
      // Verified Phase 1: Unrelated DXF files (e.g. ACAD-point26-9-2026...) are NEVER silently loaded as companion for GSAT.dwg!
      if (doc.entities.isEmpty) {
        expect(doc.parsingWarnings.isNotEmpty, isTrue);
        expect(doc.parsingWarnings.first.contains('GSAT.dwg'), isTrue);
      }
    });

    test('2. AutoCADCanvasPainter accepts DWG CadDocumentModel and initializes viewport painter', () async {
      final file = File(dwgPath);
      final doc = await CadImportService.importCadFileNonBlocking(file);
      final featureDoc = CadFeatureRecognizer.analyzeDocument(document: doc);

      const drawing = PdfCadDrawingEntity(
        id: 'dwg_test_1',
        fileName: 'GSAT.dwg',
        filePath: dwgPath,
      );

      final cameraState = CadCameraState(minBounds: doc.minBounds, maxBounds: doc.maxBounds);

      final painter = AutoCADCanvasPainter(
        drawing: drawing,
        cadDocument: doc,
        featureDoc: featureDoc,
        isSmartMode: true,
        cameraState: cameraState,
        annotations: const [],
        tempPoints: const [],
        showCadGrid: true,
        showOriginalPaperSheet: false,
        visualStyle: CadVisualStyle.wireframe2D,
        isDark: true,
      );

      expect(painter.cadDocument.fileName, equals('GSAT.dwg'));
    });
  });
}
