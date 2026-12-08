import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../../../pdf_to_cad/domain/models/cad_document_model.dart';
import '../../../pdf_to_cad/domain/services/cad_import_service.dart';
import '../models/file_converter_models.dart';
import 'csv_service.dart';
import 'dxf_service.dart';
import 'pdf_service.dart';
import 'sdr33_service.dart';
import 'txt_service.dart';

class FileConverterOrchestrator {
  /// Converts file in background Isolate (`compute`) to prevent UI thread freezing.
  static Future<ConversionProgress> convertFileInIsolate({
    required DetectedFileInfo fileInfo,
    required FileFormat targetFormat,
    required ConverterOptionsConfig options,
    required Function(ConversionProgress) onProgress,
  }) async {
    onProgress(
      ConversionProgress(
        status: ConversionStatus.reading,
        readProgress: 0.3,
        currentStep: 'قراءة محتوى الملف...',
        targetFormat: targetFormat,
      ),
    );

    // Read bytes safely to prevent FormatException on binary files like DWG/PDF
    final List<int> bytes = await fileInfo.file.readAsBytes();
    if (fileInfo.size == 0 || bytes.isEmpty) {
      throw Exception('الملف المحدد فارغ (0 بايت). يرجى اختيار ملف مساحي يحتوي على بيانات.');
    }
    final String content = const Utf8Decoder(allowMalformed: true).convert(bytes);

    onProgress(
      ConversionProgress(
        status: ConversionStatus.parsing,
        readProgress: 1.0,
        conversionProgress: 0.2,
        currentStep: 'معالجة النقاط والإحداثيات...',
        targetFormat: targetFormat,
      ),
    );

    // 1. Extract survey points from source format
    List<SurveyPoint> points = [];
    String jobHeaderName = fileInfo.name.replaceAll(RegExp(r'\.[^/.]+$'), '');
    String? rawDxfForExport;

    if (fileInfo.detectedFormat == FileFormat.dwg || fileInfo.name.toLowerCase().endsWith('.dwg')) {
      rawDxfForExport = await CadImportService.getRawDxfContent(fileInfo.file);
      final cadDoc = await CadImportService.importCadFileNonBlocking(fileInfo.file);
      points = _extractPointsFromCadDoc(cadDoc);
    } else {
      switch (fileInfo.detectedFormat) {
        case FileFormat.sdr:
          final sdrData = SDR33Service.parseSDR33(content);
          points = sdrData.points;
          if (sdrData.header.jobName.isNotEmpty) {
            jobHeaderName = sdrData.header.jobName;
          }
          break;

        case FileFormat.dxf:
          points = DXFService.parseDXF(content);
          rawDxfForExport = content;
          break;

        case FileFormat.csv:
          points = CSVService.parseCSV(content);
          break;

        case FileFormat.txt:
          points = TXTService.parseTXT(content);
          break;

        case FileFormat.pdf:
          points = fileInfo.parsedPointsPreview ?? [];
          break;

        default:
          points = fileInfo.parsedPointsPreview ?? [];
          break;
      }
    }

    onProgress(
      ConversionProgress(
        status: ConversionStatus.converting,
        readProgress: 1.0,
        conversionProgress: 0.6,
        currentStep:
            'تحويل النقاط إلى صيغة ${targetFormat.name.toUpperCase()}...',
        targetFormat: targetFormat,
      ),
    );

    // 2. Prepare output file path
    Directory appDir = Directory.systemTemp;
    try {
      appDir = await getApplicationDocumentsDirectory();
    } catch (e) {
      debugPrint('[ORCHESTRATOR_LOG] Fallback to systemTemp: $e');
      appDir = Directory.systemTemp;
    }
    final String ext = targetFormat.name.toLowerCase();
    final String targetPath =
        '${appDir.path}${Platform.pathSeparator}${jobHeaderName}_converted.$ext';
    final File resultFile = File(targetPath);

    // 3. Export to target format & post-write validation
    switch (targetFormat) {
      case FileFormat.sdr:
        final String sdrStr = SDR33Service.writeSDR33(
          points,
          header: SDRHeader(jobName: jobHeaderName),
        );
        await resultFile.writeAsString(sdrStr);
        // Post-write check: SDR
        if (!resultFile.existsSync() || resultFile.lengthSync() == 0) {
          throw Exception('[WRITER_ERROR] file_converter_orchestrator.dart:120 | SDR output file not written or empty.');
        }
        final sdrRead = SDR33Service.parseSDR33(resultFile.readAsStringSync());
        if (sdrRead.points.length != points.length) {
          throw Exception('[WRITER_ERROR] file_converter_orchestrator.dart:120 | SDR post-write check failed: parsed ${sdrRead.points.length} != source ${points.length}');
        }
        break;

      case FileFormat.dxf:
        if (fileInfo.detectedFormat == FileFormat.dwg || fileInfo.name.toLowerCase().endsWith('.dwg')) {
          if (rawDxfForExport == null || rawDxfForExport.trim().length < 50000) {
            final int rawLen = rawDxfForExport?.trim().length ?? 0;
            debugPrint('[WRITER_LOG] file_converter_orchestrator.dart:125 | DWG->DXF failed: rawDxf length $rawLen bytes');
            throw Exception(
              '[WRITER_ERROR] file_converter_orchestrator.dart:125 | فشل تحويل مخطط DWG: لم ينتج محرك LibreDWG ملف DXF بحجم أصل أكبر من 100 KB (حجم النتيجة: ${(rawLen / 1024).toStringAsFixed(1)} KB). يرجى التأكد من تشغيل محرك LibreDWG.',
            );
          }
          debugPrint('[WRITER_LOG] file_converter_orchestrator.dart:133 | Writing genuine LibreDWG DXF output (${rawDxfForExport.length} bytes)');
          await resultFile.writeAsString(rawDxfForExport);
        } else {
          debugPrint('[WRITER_LOG] file_converter_orchestrator.dart:140 | Writing points DXF (generated from survey points)');
          final String dxfStr = DXFService.writeDXF(
            points,
            includePolyline: true,
            layerName: jobHeaderName,
          );
          await resultFile.writeAsString(dxfStr);
          // Post-write check for points DXF
          if (!resultFile.existsSync() || resultFile.lengthSync() == 0) {
            throw Exception('[WRITER_ERROR] file_converter_orchestrator.dart:140 | Points DXF output file not written or empty.');
          }
          final dxfRead = DXFService.parseDXF(resultFile.readAsStringSync());
          if (dxfRead.length != points.length) {
            throw Exception('[WRITER_ERROR] file_converter_orchestrator.dart:140 | Points DXF post-write check failed: parsed ${dxfRead.length} != source ${points.length}');
          }
        }
        break;

      case FileFormat.csv:
        final String csvStr = CSVService.writeCSV(
          points,
          delimiter: options.csvDelimiter,
          columnOrder: options.csvColumnOrder,
          distanceUnit: options.distanceUnit,
        );
        await resultFile.writeAsString(csvStr);
        // Post-write check: CSV with value verification
        if (!resultFile.existsSync() || resultFile.lengthSync() == 0) {
          throw Exception('[WRITER_ERROR] file_converter_orchestrator.dart:151 | CSV output file not written or empty.');
        }
        final csvRead = CSVService.parseCSV(resultFile.readAsStringSync(), columnOrder: options.csvColumnOrder);
        _verifyPointListValues('CSV', points, csvRead);
        break;

      case FileFormat.txt:
        final String txtStr =
            TXTService.writeTXT(points, style: options.txtColumnStyle);
        await resultFile.writeAsString(txtStr);
        // Post-write check: TXT with value verification
        if (!resultFile.existsSync() || resultFile.lengthSync() == 0) {
          throw Exception('[WRITER_ERROR] file_converter_orchestrator.dart:157 | TXT output file not written or empty.');
        }
        final txtRead = TXTService.parseTXT(resultFile.readAsStringSync(), columnOrder: options.csvColumnOrder);
        _verifyPointListValues('TXT', points, txtRead);
        break;

      case FileFormat.pdf:
        final Uint8List pdfBytes = points.isNotEmpty
            ? await PDFService.generatePDFFromPoints(points, title: jobHeaderName)
            : await PDFService.generatePDFFromText(
                content.split(RegExp(r'\r?\n')),
                title: jobHeaderName,
              );
        await resultFile.writeAsBytes(pdfBytes);
        // Post-write check: PDF
        if (!resultFile.existsSync() || resultFile.lengthSync() < 500) {
          throw Exception('[WRITER_ERROR] file_converter_orchestrator.dart:167 | PDF output file not written or below minimum 500 bytes threshold.');
        }
        break;

      default:
        throw Exception('صيغة التصدير غير مدعومة: ${targetFormat.name}');
    }

    final int length = await resultFile.length();
    debugPrint('[WRITER_LOG] file_converter_orchestrator.dart:170 | Final file written to disk: $targetPath | Size: $length bytes | Points in memory: ${points.length}');

    // HARD GUARD: DWG -> DXF must produce output >= 100 KB for source > 500 KB
    if ((fileInfo.detectedFormat == FileFormat.dwg || fileInfo.name.toLowerCase().endsWith('.dwg')) &&
        targetFormat == FileFormat.dxf) {
      if (fileInfo.size > 500 * 1024 && length < 100 * 1024) {
        throw Exception(
          '[VALIDATION_ERROR] file_converter_orchestrator.dart:175 | FAILED: DWG source (${(fileInfo.size / 1024).toStringAsFixed(1)} KB) produced DXF output of only ${(length / 1024).toStringAsFixed(1)} KB (< 100 KB). Result rejected to prevent invalid output.',
        );
      }
    }

    return ConversionProgress(
      status: ConversionStatus.completed,
      readProgress: 1.0,
      conversionProgress: 1.0,
      saveProgress: 1.0,
      currentStep: 'تم تحويل الملف وحفظه بنجاح!',
      resultFile: resultFile,
      resultPath: targetPath,
      resultSize: length,
      targetFormat: targetFormat,
    );
  }

  static List<SurveyPoint> _extractPointsFromCadDoc(CadDocumentModel doc) {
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

  static void _verifyPointListValues(String formatName, List<SurveyPoint> source, List<SurveyPoint> reparsed) {
    if (source.length != reparsed.length) {
      throw Exception('[WRITER_ERROR] file_converter_orchestrator.dart: $formatName post-write check failed: parsed count (${reparsed.length}) != source (${source.length})');
    }
    if (source.isEmpty) return;

    // Per-point max coordinate difference & min/max bounds check over ALL points
    double minSrcE = source.first.easting, maxSrcE = minSrcE;
    double minSrcN = source.first.northing, maxSrcN = minSrcN;
    double minSrcZ = source.first.elevation, maxSrcZ = minSrcZ;

    double minRepE = reparsed.first.easting, maxRepE = minRepE;
    double minRepN = reparsed.first.northing, maxRepN = minRepN;
    double minRepZ = reparsed.first.elevation, maxRepZ = minRepZ;

    double checksumSrc = 0.0;
    double checksumRep = 0.0;

    for (int i = 0; i < source.length; i++) {
      final s = source[i];
      final r = reparsed[i];

      final double sZ = s.elevation;
      final double rZ = r.elevation;

      // Track bounds
      if (s.easting < minSrcE) minSrcE = s.easting;
      if (s.easting > maxSrcE) maxSrcE = s.easting;
      if (s.northing < minSrcN) minSrcN = s.northing;
      if (s.northing > maxSrcN) maxSrcN = s.northing;
      if (sZ != 0.0) {
        if (sZ < minSrcZ) minSrcZ = sZ;
        if (sZ > maxSrcZ) maxSrcZ = sZ;
      }

      if (r.easting < minRepE) minRepE = r.easting;
      if (r.easting > maxRepE) maxRepE = r.easting;
      if (r.northing < minRepN) minRepN = r.northing;
      if (r.northing > maxRepN) maxRepN = r.northing;
      if (rZ != 0.0) {
        if (rZ < minRepZ) minRepZ = rZ;
        if (rZ > maxRepZ) maxRepZ = rZ;
      }

      checksumSrc += s.easting + s.northing + sZ;
      checksumRep += r.easting + r.northing + rZ;

      // Per-point max abs difference check (< 0.001)
      final dE = (s.easting - r.easting).abs();
      final dN = (s.northing - r.northing).abs();
      final dZ = (sZ - rZ).abs();

      if (dE > 0.001 || dN > 0.001 || (sZ != 0.0 && rZ != 0.0 && dZ > 0.001)) {
        throw Exception('[WRITER_ERROR] file_converter_orchestrator.dart: $formatName post-write check failed at point index $i (ID: ${s.id}): max diff E:$dE N:$dN Z:$dZ > 0.001');
      }
    }
    }

    // Verify bounds match
    if ((minSrcE - minRepE).abs() > 0.001 || (maxSrcE - maxRepE).abs() > 0.001 ||
        (minSrcN - minRepN).abs() > 0.001 || (maxSrcN - maxRepN).abs() > 0.001 ||
        (minSrcZ - minRepZ).abs() > 0.001 || (maxSrcZ - maxRepZ).abs() > 0.001) {
      throw Exception('[WRITER_ERROR] file_converter_orchestrator.dart: $formatName post-write check failed: min/max bounds mismatch.');
    }

    // Checksum match
    if ((checksumSrc - checksumRep).abs() > 0.01) {
      throw Exception('[WRITER_ERROR] file_converter_orchestrator.dart: $formatName post-write checksum mismatch (src: $checksumSrc vs rep: $checksumRep).');
    }
  }
}
