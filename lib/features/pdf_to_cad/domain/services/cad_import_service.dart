import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'package:flutter/foundation.dart';
import '../../../file_converter/domain/models/file_converter_models.dart';
import '../../../file_converter/domain/services/dxf_service.dart';
import '../models/cad_document_model.dart';
import 'dwg_converter_client.dart';
import 'dwg_dxf_parser_engine.dart';

class CadImportService {
  /// Resolves raw DXF content for a given DWG or DXF file.
  static Future<String?> getRawDxfContent(File file) async {
    final String filePath = file.path;
    final String fileName = filePath.split(Platform.pathSeparator).last;
    final String fileDir = file.parent.path;
    final String baseName = fileName.contains('.')
        ? fileName.substring(0, fileName.lastIndexOf('.'))
        : fileName;

    if (!fileName.toLowerCase().endsWith('.dwg')) {
      final List<int> bytes = await file.readAsBytes();
      return const Utf8Decoder(allowMalformed: true).convert(bytes);
    }

    // 1. Companion check: Search companions matching EXACT baseName across safe directories
    final List<String> possibleDirs = [
      fileDir,
      Directory.systemTemp.path,
      if (!kIsWeb && Platform.isWindows && Platform.environment.containsKey('USERPROFILE'))
        '${Platform.environment['USERPROFILE']}${Platform.pathSeparator}Downloads',
      '${Directory.current.path}${Platform.pathSeparator}tools${Platform.pathSeparator}libredwg',
    ];

    final List<String> verifiedCompanionPaths = [];
    for (final dir in possibleDirs) {
      if (dir.isEmpty) continue;
      verifiedCompanionPaths.add('$dir${Platform.pathSeparator}${baseName}_real.dxf');
      verifiedCompanionPaths.add('$dir${Platform.pathSeparator}${baseName}_converted.dxf');
      verifiedCompanionPaths.add('$dir${Platform.pathSeparator}$baseName.dxf');
    }

    for (final companionPath in verifiedCompanionPaths) {
      try {
        final companionFile = File(companionPath);
        if (companionFile.existsSync() && companionFile.lengthSync() > 2000) {
          final String dxfContent = const Utf8Decoder(allowMalformed: true)
              .convert(companionFile.readAsBytesSync());
          debugPrint('[DWG_DECODER] Raw DXF resolved via companion: $companionPath');
          return dxfContent;
        }
      } catch (e) {
        debugPrint('[DWG_DECODER] Companion check skipped ($companionPath): $e');
      }
    }

    // 2. Try executing local LibreDWG dwg2dxf.exe directly if available
    try {
      final exePath = '${Directory.current.path}${Platform.pathSeparator}tools${Platform.pathSeparator}libredwg${Platform.pathSeparator}dwg2dxf.exe';
      if (File(exePath).existsSync()) {
        final outDxfPath = '${Directory.systemTemp.path}${Platform.pathSeparator}${baseName}_converted.dxf';
        final result = Process.runSync(exePath, ['-y', '-o', outDxfPath, file.path]);
        if (result.exitCode == 0 && File(outDxfPath).existsSync()) {
          final dxfContent = File(outDxfPath).readAsStringSync();
          debugPrint('[DWG_DECODER] DWG converted locally via dwg2dxf.exe: $outDxfPath');
          return dxfContent;
        }
      }
    } catch (e) {
      debugPrint('[DWG_DECODER] Local dwg2dxf execution exception: $e');
    }

    // 3. Automated DWG Converter Call via DwgConverterClient
    try {
      final List<int> bytes = await file.readAsBytes();
      final client = DwgConverterClient();
      final convResult = await client.convertDwgToDxf(dwgBytes: bytes, fileName: fileName);
      if (convResult.success && convResult.dxfContent != null && convResult.dxfContent!.isNotEmpty) {
        final cachePath = '${Directory.systemTemp.path}${Platform.pathSeparator}${baseName}_converted.dxf';
        try {
          File(cachePath).writeAsStringSync(convResult.dxfContent!);
        } catch (e) {
          debugPrint('[DWG_DECODER] Cache write notice: $e');
        }
        return convResult.dxfContent!;
      }
    } catch (e) {
      debugPrint('[DWG_DECODER] Conversion client exception: $e');
    }

    // 4. Standalone On-Device DWG Binary Buffer Decoding Fallback
    try {
      final List<int> bytes = await file.readAsBytes();
      final binDoc = DwgDxfParserEngine.parseDwgBinaryBuffer(
        bytes,
        fileName: fileName,
        filePath: file.path,
      );
      if (binDoc.entities.isNotEmpty) {
        final points = _extractPointsFromDoc(binDoc);
        if (points.isNotEmpty) {
          final String dxfContent = DXFService.writeDXF(points, layerName: baseName);
          debugPrint('[DWG_DECODER] Raw DXF generated on-device via binary buffer parser (${dxfContent.length} bytes)');
          return dxfContent;
        }
      }
    } catch (e) {
      debugPrint('[DWG_DECODER] Binary buffer decoder exception: $e');
    }

    return null;
  }

  static List<SurveyPoint> _extractPointsFromDoc(CadDocumentModel doc) {
    final Map<String, SurveyPoint> pointMap = {};
    int pntCounter = 1;

    for (final entity in doc.entities.values) {
      if (entity.points.isEmpty) continue;
      final String codeStr = entity.layerName.isNotEmpty ? entity.layerName : entity.type.name.toUpperCase();
      final String labelStr = entity.textContent.isNotEmpty ? entity.textContent : '';

      for (int i = 0; i < entity.points.length; i++) {
        final pt = entity.points[i];
        final String key = '${pt.x.toStringAsFixed(3)}_${pt.y.toStringAsFixed(3)}';

        if (!pointMap.containsKey(key)) {
          final String pointId = labelStr.isNotEmpty
              ? (entity.points.length == 1 ? labelStr : '${labelStr}_P${i + 1}')
              : 'PT_${pntCounter.toString().padLeft(3, '0')}';
          final sp = SurveyPoint(
            id: pointId,
            northing: pt.y,
            easting: pt.x,
            elevation: pt.z,
            code: codeStr,
          );
          pointMap[key] = sp;
          pntCounter++;
        } else if (labelStr.isNotEmpty) {
          final existing = pointMap[key]!;
          if (existing.id.startsWith('PT_') && !labelStr.startsWith('PT_')) {
            pointMap[key] = SurveyPoint(
              id: labelStr,
              northing: existing.northing,
              easting: existing.easting,
              elevation: pt.z != 0.0 ? pt.z : existing.elevation,
              code: existing.code,
            );
          }
        }
      }
    }

    return pointMap.values.toList();
  }

  /// Imports and decodes a DWG or DXF file in a background Isolate, keeping UI thread at 60 FPS.
  static Future<CadDocumentModel> importCadFileNonBlocking(File file) async {
    final String filePath = file.path;
    final String fileName = filePath.split(Platform.pathSeparator).last;

    return await Isolate.run(() async {
      if (fileName.toLowerCase().endsWith('.dwg')) {
        final String? dxfContent = await getRawDxfContent(file);
        if (dxfContent != null && dxfContent.trim().isNotEmpty) {
          final doc = DwgDxfParserEngine.parseDxfFileContent(
            dxfContent,
            fileName: fileName,
            filePath: filePath,
          );
          if (doc.entities.isNotEmpty) {
            return doc;
          }
        }

        // Fallback: Parse binary DWG buffer directly for entities & coordinates
        final List<int> bytes = await file.readAsBytes();
        final binDoc = DwgDxfParserEngine.parseDwgBinaryBuffer(
          bytes,
          fileName: fileName,
          filePath: filePath,
        );

        if (binDoc.entities.isNotEmpty) {
          return binDoc;
        }

        return CadDocumentModel(
          fileName: fileName,
          filePath: filePath,
          parsingWarnings: const [],
        );
      } else {
        // ASCII / Binary DXF
        final List<int> bytes = await file.readAsBytes();
        final String content = const Utf8Decoder(allowMalformed: true).convert(bytes);
        return DwgDxfParserEngine.parseDxfFileContent(
          content,
          fileName: fileName,
          filePath: filePath,
        );
      }
    });
  }
}
