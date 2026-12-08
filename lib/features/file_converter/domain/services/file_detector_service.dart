import 'dart:io';
import 'package:flutter/foundation.dart';
import '../../../pdf_to_cad/domain/models/cad_document_model.dart';
import '../../../pdf_to_cad/domain/services/cad_import_service.dart';
import '../models/file_converter_models.dart';
import 'csv_service.dart';
import 'dxf_service.dart';
import 'sdr33_service.dart';
import 'txt_service.dart';

class FileDetectorService {
  /// Detects file type from extension AND content inspection (magic bytes / headers).
  /// Extracts preview points & header if applicable.
  static Future<DetectedFileInfo> detectFile(File file) async {
    final String name = file.path.split(Platform.pathSeparator).last;
    final String ext = name.contains('.') ? name.split('.').last.toLowerCase() : '';
    final int size = await file.length();

    FileFormat detectedFormat = FileFormat.unknown;
    List<SurveyPoint>? parsedPointsPreview;
    List<String>? textPreview;
    SDRHeader? sdrHeader;

    // Read first 4KB of file for magic bytes / header inspection
    List<int> bytes = [];
    String headerSlice = '';
    try {
      final RandomAccessFile raf = await file.open(mode: FileMode.read);
      bytes = await raf.read(4096);
      await raf.close();
      headerSlice = String.fromCharCodes(bytes);
    } catch (e) {
      debugPrint('[DETECTOR_ERROR] Failed reading header bytes for $name: $e');
    }

    final bool startsWithAC10 = bytes.length >= 4 &&
        bytes[0] == 0x41 && // 'A'
        bytes[1] == 0x43 && // 'C'
        bytes[2] == 0x31 && // '1'
        bytes[3] == 0x30;   // '0'

    // 1. DWG Inspection (Binary AutoCAD)
    if (ext == 'dwg' || startsWithAC10) {
      detectedFormat = FileFormat.dwg;
      try {
        final rawDxf = await CadImportService.getRawDxfContent(file);
        if (rawDxf != null && rawDxf.isNotEmpty) {
          final List<SurveyPoint> dxfPoints = DXFService.parseDXF(rawDxf);
          if (dxfPoints.isNotEmpty) {
            parsedPointsPreview = dxfPoints;
          }
        }
        if (parsedPointsPreview == null || parsedPointsPreview.isEmpty) {
          final cadDoc = await CadImportService.importCadFileNonBlocking(file);
          final points = _extractPointsFromCadDoc(cadDoc);
          if (points.isNotEmpty) {
            parsedPointsPreview = points;
          }
        }
      } catch (e) {
        debugPrint('[DETECTOR_ERROR] DWG point extraction error for $name: $e');
      }
    }
    // 2. PDF Inspection
    else if (headerSlice.startsWith('%PDF-') || ext == 'pdf') {
      detectedFormat = FileFormat.pdf;
    }
    // 3. SDR33 Inspection
    else if (headerSlice.startsWith('00NM') ||
        headerSlice.contains('08KI') ||
        ['sdr', 'sdr33', 'job'].contains(ext)) {
      detectedFormat = FileFormat.sdr;
      try {
        final String fullText = await file.readAsString();
        final ParsedSurveyData sdrData = SDR33Service.parseSDR33(fullText);
        sdrHeader = sdrData.header;
        parsedPointsPreview = sdrData.points;
      } catch (e) {
        debugPrint('[DETECTOR_ERROR] SDR33 parsing error for $name: $e');
      }
    }
    // 4. DXF Inspection
    else if ((headerSlice.contains('SECTION') &&
            (headerSlice.contains('HEADER') ||
                headerSlice.contains('ENTITIES'))) ||
        ext == 'dxf') {
      detectedFormat = FileFormat.dxf;
      try {
        final String fullText = await file.readAsString();
        final List<SurveyPoint> dxfPoints = DXFService.parseDXF(fullText);
        parsedPointsPreview = dxfPoints;
      } catch (e) {
        debugPrint('[DETECTOR_ERROR] DXF parsing error for $name: $e');
      }
    }
    // 5. CSV Inspection
    else if (ext == 'csv' ||
        (headerSlice.contains(',') && headerSlice.contains('\n'))) {
      detectedFormat = FileFormat.csv;
      try {
        final String fullText = await file.readAsString();
        final List<SurveyPoint> csvPoints = CSVService.parseCSV(fullText);
        if (csvPoints.isNotEmpty) {
          parsedPointsPreview = csvPoints;
        }
      } catch (e) {
        debugPrint('[DETECTOR_ERROR] CSV parsing error for $name: $e');
      }
    }
    // 6. TXT Inspection
    else if (['txt', 'asc', 'dat', 'xyz'].contains(ext) ||
        (headerSlice.contains(' ') || headerSlice.contains('\t'))) {
      detectedFormat = FileFormat.txt;
      try {
        final String fullText = await file.readAsString();
        final List<SurveyPoint> txtPoints = TXTService.parseTXT(fullText);
        if (txtPoints.isNotEmpty) {
          parsedPointsPreview = txtPoints;
        }
        textPreview = fullText.split(RegExp(r'\r?\n')).take(10).toList();
      } catch (e) {
        debugPrint('[DETECTOR_ERROR] TXT parsing error for $name: $e');
      }
    }

    // Smart fallback content inspection if extension was unknown
    if (detectedFormat == FileFormat.unknown) {
      try {
        final String fullText = await file.readAsString();
        final sdr = SDR33Service.parseSDR33(fullText);
        if (sdr.points.isNotEmpty) {
          detectedFormat = FileFormat.sdr;
          sdrHeader = sdr.header;
          parsedPointsPreview = sdr.points;
        } else {
          final csv = CSVService.parseCSV(fullText);
          if (csv.isNotEmpty) {
            detectedFormat = FileFormat.csv;
            parsedPointsPreview = csv;
          } else {
            final txt = TXTService.parseTXT(fullText);
            if (txt.isNotEmpty) {
              detectedFormat = FileFormat.txt;
              parsedPointsPreview = txt;
            }
          }
        }
      } catch (e) {
        debugPrint('[DETECTOR_ERROR] Smart content inspection error for $name: $e');
      }
    }

    return DetectedFileInfo(
      file: file,
      name: name,
      size: size,
      extension: ext,
      detectedFormat: detectedFormat,
      parsedPointsPreview: parsedPointsPreview,
      textPreview: textPreview,
      sdrHeader: sdrHeader,
    );
  }

  /// Returns allowed target conversions based on detected FileFormat.
  static List<Map<String, dynamic>> getAvailableConversions(
      FileFormat sourceFormat) {
    switch (sourceFormat) {
      case FileFormat.sdr:
        return [
          {
            'target': FileFormat.dxf,
            'label': 'SDR → points DXF (generated from survey points)',
            'isServerOnly': false,
          },
          {
            'target': FileFormat.csv,
            'label': 'SDR → CSV (Excel Spreadsheet)',
            'isServerOnly': false,
          },
          {
            'target': FileFormat.txt,
            'label': 'SDR → TXT (Formatted Text Table)',
            'isServerOnly': false,
          },
          {
            'target': FileFormat.pdf,
            'label': 'SDR → PDF (Printable Survey Report)',
            'isServerOnly': false,
          },
        ];
      case FileFormat.dwg:
        return [
          {
            'target': FileFormat.dxf,
            'label': 'DWG → DXF (LibreDWG Vector Drawing)',
            'isServerOnly': false,
          },
          {
            'target': FileFormat.sdr,
            'label': 'DWG → SDR (Sokkia SDR33)',
            'isServerOnly': false,
          },
          {
            'target': FileFormat.csv,
            'label': 'DWG → CSV (Excel Spreadsheet)',
            'isServerOnly': false,
          },
          {
            'target': FileFormat.txt,
            'label': 'DWG → TXT (Formatted Text Table)',
            'isServerOnly': false,
          },
          {
            'target': FileFormat.pdf,
            'label': 'DWG → PDF (Printable Survey Report)',
            'isServerOnly': false,
          },
        ];
      case FileFormat.dxf:
        return [
          {
            'target': FileFormat.sdr,
            'label': 'DXF → SDR (Sokkia SDR33)',
            'isServerOnly': false,
          },
          {
            'target': FileFormat.csv,
            'label': 'DXF → CSV (Excel Spreadsheet)',
            'isServerOnly': false,
          },
          {
            'target': FileFormat.txt,
            'label': 'DXF → TXT (Formatted Text Table)',
            'isServerOnly': false,
          },
          {
            'target': FileFormat.pdf,
            'label': 'DXF → PDF (Printable Survey Report)',
            'isServerOnly': false,
          },
        ];
      case FileFormat.csv:
        return [
          {
            'target': FileFormat.sdr,
            'label': 'CSV → SDR (Sokkia SDR33)',
            'isServerOnly': false,
          },
          {
            'target': FileFormat.dxf,
            'label': 'CSV → points DXF (generated from survey points)',
            'isServerOnly': false,
          },
          {
            'target': FileFormat.txt,
            'label': 'CSV → TXT (Formatted Text Table)',
            'isServerOnly': false,
          },
          {
            'target': FileFormat.pdf,
            'label': 'CSV → PDF (Printable Survey Report)',
            'isServerOnly': false,
          },
        ];
      case FileFormat.txt:
        return [
          {
            'target': FileFormat.sdr,
            'label': 'TXT → SDR (Sokkia SDR33)',
            'isServerOnly': false,
          },
          {
            'target': FileFormat.dxf,
            'label': 'TXT → points DXF (generated from survey points)',
            'isServerOnly': false,
          },
          {
            'target': FileFormat.csv,
            'label': 'TXT → CSV (Excel Spreadsheet)',
            'isServerOnly': false,
          },
          {
            'target': FileFormat.pdf,
            'label': 'TXT → PDF (Printable Survey Report)',
            'isServerOnly': false,
          },
        ];
      case FileFormat.pdf:
        return [
          {
            'target': FileFormat.dxf,
            'label': 'PDF → points DXF (generated from survey points)',
            'isServerOnly': false,
          },
          {
            'target': FileFormat.csv,
            'label': 'PDF → CSV (Excel Spreadsheet)',
            'isServerOnly': false,
          },
          {
            'target': FileFormat.sdr,
            'label': 'PDF → SDR (Sokkia SDR33)',
            'isServerOnly': false,
          },
          {
            'target': FileFormat.txt,
            'label': 'PDF → TXT (Formatted Text Table)',
            'isServerOnly': false,
          },
        ];
      default:
        return [];
    }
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
}
