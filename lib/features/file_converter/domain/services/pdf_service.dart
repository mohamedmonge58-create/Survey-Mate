import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/file_converter_models.dart';

class PDFService {
  /// Generates a structured PDF report document from SurveyPoint[].
  /// Supports pagination, table headers, alternating row colors, page numbers, and optional custom TTF font.
  static Future<Uint8List> generatePDFFromPoints(
    List<SurveyPoint> points, {
    String title = 'Survey Point Coordinate Report',
    Uint8List? customFontBytes,
  }) async {
    final pw.Document pdf = pw.Document();

    final pw.Font font = customFontBytes != null
        ? pw.Font.ttf(customFontBytes.buffer.asByteData())
        : pw.Font.helvetica();

    final pw.Font fontBold = customFontBytes != null
        ? pw.Font.ttf(customFontBytes.buffer.asByteData())
        : pw.Font.helveticaBold();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (pw.Context context) {
          return pw.Container(
            alignment: pw.Alignment.centerRight,
            margin: const pw.EdgeInsets.only(bottom: 12),
            padding: const pw.EdgeInsets.only(bottom: 6),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(color: PdfColors.blue800, width: 1.5),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Survey Mate - Surveyor Companion',
                  style: pw.TextStyle(
                    fontSize: 10,
                    font: font,
                    color: PdfColors.grey700,
                  ),
                ),
                pw.Text(
                  title,
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                    font: fontBold,
                    color: PdfColors.blue900,
                  ),
                ),
              ],
            ),
          );
        },
        footer: (pw.Context context) {
          return pw.Container(
            alignment: pw.Alignment.center,
            margin: const pw.EdgeInsets.only(top: 12),
            padding: const pw.EdgeInsets.only(top: 6),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                top: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
              ),
            ),
            child: pw.Text(
              'Page ${context.pageNumber} of ${context.pagesCount}',
              style: pw.TextStyle(
                fontSize: 9,
                font: font,
                color: PdfColors.grey600,
              ),
            ),
          );
        },
        build: (pw.Context context) {
          return [
            pw.Header(
              level: 0,
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Total Points: ${points.length}',
                    style: pw.TextStyle(
                      fontSize: 11,
                      font: font,
                      color: PdfColors.grey800,
                    ),
                  ),
                  pw.Text(
                    'Date: ${DateTime.now().toString().split(' ')[0]}',
                    style: pw.TextStyle(
                      fontSize: 11,
                      font: font,
                      color: PdfColors.grey800,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 10),
            pw.Table.fromTextArray(
              headers: [
                'Point ID',
                'Northing (N)',
                'Easting (E)',
                'Elevation (Z)',
                'Code'
              ],
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                font: fontBold,
                color: PdfColors.white,
                fontSize: 10,
              ),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColors.blue800,
              ),
              rowDecoration: const pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(color: PdfColors.grey200, width: 0.5),
                ),
              ),
              cellStyle: pw.TextStyle(fontSize: 9, font: font),
              cellAlignment: pw.Alignment.center,
              data: points.map((pt) {
                final String safeId = customFontBytes != null
                    ? pt.id
                    : pt.id.replaceAll(RegExp(r'[^\x00-\x7F]'), '_');
                final String safeCode = customFontBytes != null
                    ? pt.code
                    : pt.code.replaceAll(RegExp(r'[^\x00-\x7F]'), '_');
                return [
                  safeId,
                  pt.northing.toStringAsFixed(4),
                  pt.easting.toStringAsFixed(4),
                  pt.elevation.toStringAsFixed(4),
                  safeCode.isNotEmpty ? safeCode : '-',
                ];
              }).toList(),
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }

  /// Generates PDF from text lines with pagination.
  static Future<Uint8List> generatePDFFromText(
    List<String> textLines, {
    String title = 'Survey Document Report',
    Uint8List? customFontBytes,
  }) async {
    final pw.Document pdf = pw.Document();

    final pw.Font font = customFontBytes != null
        ? pw.Font.ttf(customFontBytes.buffer.asByteData())
        : pw.Font.courier();

    final pw.Font fontBold = customFontBytes != null
        ? pw.Font.ttf(customFontBytes.buffer.asByteData())
        : pw.Font.helveticaBold();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            pw.Text(
              title,
              style: pw.TextStyle(
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
                font: fontBold,
                color: PdfColors.blue900,
              ),
            ),
            pw.SizedBox(height: 12),
            ...textLines.map((line) {
              return pw.Text(
                line,
                style: pw.TextStyle(
                  fontSize: 9,
                  font: font,
                  color: PdfColors.grey900,
                ),
              );
            }),
          ];
        },
      ),
    );

    return pdf.save();
  }
}
