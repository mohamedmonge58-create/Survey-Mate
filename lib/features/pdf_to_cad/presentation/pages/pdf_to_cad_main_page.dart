import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../../../core/widgets/header_widget.dart';
import '../../../file_converter/domain/models/file_converter_models.dart';
import '../../../file_converter/domain/services/csv_service.dart';
import '../../../file_converter/domain/services/dxf_service.dart';
import '../../../file_converter/domain/services/sdr33_service.dart';
import '../../../file_converter/domain/services/txt_service.dart';
import '../../domain/entities/pdf_cad_drawing_entity.dart';
import '../../domain/models/cad_document_model.dart';
import '../../domain/models/cad_entity_model.dart';
import '../../domain/models/cad_feature_model.dart';
import '../../domain/services/cad_encoding_utils.dart';
import '../../domain/services/cad_feature_recognizer.dart';
import '../../domain/services/cad_import_service.dart';
import '../../domain/services/pdf_cad_converter_service.dart';
import 'calibration_screen.dart';
import 'map_projection_screen.dart';
import 'pdf_viewer_canvas_page.dart';
import 'survey_drawing_viewer_page.dart';

class PdfToCadMainPage extends StatefulWidget {
  const PdfToCadMainPage({super.key});

  @override
  State<PdfToCadMainPage> createState() => _PdfToCadMainPageState();
}

class _PdfToCadMainPageState extends State<PdfToCadMainPage> {
  File? _selectedFile;
  PdfCadDrawingEntity? _currentDrawing;
  CadDocumentModel? _cadDocument;
  List<SurveyPoint> _extractedSurveyPoints = [];

  Future<void> _pickDrawingFile() async {
    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.any,
      );

      if (result != null && result.files.single.path != null) {
        final File file = File(result.files.single.path!);
        final String name = file.path.split(Platform.pathSeparator).last;
        final String ext =
            name.contains('.') ? name.split('.').last.toLowerCase() : '';

        final List<int> bytes = await file.readAsBytes();
        final CadFileFormat detectedFormat = CadEncodingUtils.detectCadFormat(bytes);

        if (detectedFormat == CadFileFormat.dwgBinary || ext == 'dwg') {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(color: AppColors.goldAccent, strokeWidth: 2),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'جاري معالجة وفك تشفير مخطط DWG لاستعراض اللوحة أوفلاين...',
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ],
              ),
              backgroundColor: AppColors.primaryNavy,
              duration: Duration(seconds: 3),
            ),
          );
        }

        // Extract CAD Document Model non-blocking via DwgDxfParserEngine
        CadDocumentModel? cadDoc;
        try {
          cadDoc = await CadImportService.importCadFileNonBlocking(file);
        } catch (e) {
          debugPrint('[CAD_IMPORT_ERROR] Failed to import CAD file: $e');
        }

        List<SurveyPoint> points = [];
        List<ExtractedVectorElement> elements = [];

        if (cadDoc != null && !cadDoc.isEmpty) {
          _cadDocument = cadDoc;
          points = _extractPointsFromCadDoc(cadDoc);
          elements = _extractVectorElementsFromCadDoc(cadDoc, name);
        } else {
          // Fallback legacy parser for SDR/CSV/TXT points
          try {
            final text = const Utf8Decoder(allowMalformed: true).convert(bytes);
            if (ext == 'dxf') {
              points = DXFService.parseDXF(text);
            } else if (ext == 'sdr') {
              points = SDR33Service.parseSDR33(text).points;
            } else if (ext == 'csv') {
              points = CSVService.parseCSV(text);
            } else if (ext == 'txt') {
              points = TXTService.parseTXT(text);
            }
          } catch (e) {
            debugPrint('[CAD_PAGE_ERROR] Legacy point extraction error for $name: $e');
          }

          elements = PdfCadConverterService.extractVectorElementsFromSurveyPoints(
            points,
            drawingFileName: name,
          );
        }

        setState(() {
          _selectedFile = file;
          _extractedSurveyPoints = points;
          _cadDocument = cadDoc;
          _currentDrawing = PdfCadDrawingEntity(
            id: 'dwg_${DateTime.now().millisecondsSinceEpoch}',
            fileName: name,
            filePath: file.path,
            pageCount: 1,
            currentPage: 1,
            isVectorPdf: false,
            isCalibrated: false,
            extractedElements: elements,
          );
        });

        if (!mounted) return;
        final int totalElementsCount = cadDoc?.totalEntityCount ?? points.length;

        if (totalElementsCount > 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  'تم استيراد وتحليل المخطط بنجاح لـ "$name" ($totalElementsCount عناصر)!'),
              backgroundColor: AppColors.success,
            ),
          );
        } else {
          final String warnMsg = (cadDoc?.parsingWarnings.isNotEmpty == true)
              ? cadDoc!.parsingWarnings.first
              : 'ملف DWG ثنائي يتطلب توفير ملف DXF بنفس الاسم أو تفعيل خدمة تحويل DWG.';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: AppColors.warning),
                  const SizedBox(width: 8),
                  Expanded(child: Text(warnMsg)),
                ],
              ),
              backgroundColor: AppColors.primaryNavy,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ في تحديد اللوحة: $e')),
      );
    }
  }

  void _ensureFileSelectedThenRun(VoidCallback action) {
    if (_selectedFile == null || _currentDrawing == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: AppColors.warning),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'يرجى رفع أو اختيار ملف اللوحة المساحية (DXF) أولاً للبدء بالمعايرة والتفاعل مع الخريطة واستخراج الإحداثيات!',
                ),
              ),
            ],
          ),
          backgroundColor: AppColors.primaryNavy,
          duration: Duration(seconds: 3),
        ),
      );
      _pickDrawingFile();
    } else {
      action();
    }
  }

  Future<void> _convertAndDownloadDXF() async {
    if (_currentDrawing == null) return;

    try {
      final dxfString = PdfCadConverterService.generateDxfFormat(
        drawing: _currentDrawing!,
      );

      final Directory downloadDir = Directory('/storage/emulated/0/Download');
      final String savePath =
          '${downloadDir.path}${Platform.pathSeparator}${_currentDrawing!.fileName.split('.').first}_CAD_Plan.dxf';
      final File file = File(savePath);

      await file.writeAsString(dxfString);

      // Post-write check: file exists, size > 0, re-opened by DXF parser
      if (!file.existsSync() || file.lengthSync() == 0) {
        throw Exception('[WRITER_ERROR] pdf_to_cad_main_page.dart:210 | Exported DXF file is missing or empty on disk.');
      }
      final parsedCheck = DXFService.parseDXF(file.readAsStringSync());
      if (parsedCheck.isEmpty && _extractedSurveyPoints.isNotEmpty) {
        throw Exception('[WRITER_ERROR] pdf_to_cad_main_page.dart:210 | Post-write validation failed: re-opened DXF returned 0 points.');
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'تم تحويل اللوحة وتنزيل ملف CAD DXF في مجلد Downloads:\n$savePath'),
          backgroundColor: AppColors.success,
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ في تحويل وتنزيل DXF: $e')),
      );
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

  static List<ExtractedVectorElement> _extractVectorElementsFromCadDoc(CadDocumentModel doc, String fileName) {
    final List<ExtractedVectorElement> elements = [];

    for (final entity in doc.entities.values) {
      PdfVectorType vecType = PdfVectorType.point;
      if (entity.type == CadEntityType.line) {
        vecType = PdfVectorType.line;
      } else if (entity.type == CadEntityType.lwpolyline || entity.type == CadEntityType.polyline) {
        vecType = entity.points.length >= 3 ? PdfVectorType.polygon : PdfVectorType.line;
      } else if (entity.type == CadEntityType.text || entity.type == CadEntityType.mtext) {
        vecType = PdfVectorType.textLabel;
      }

      final List<Offset> offsets = entity.points.map((p) => Offset(p.x, p.y)).toList();
      final double easting = entity.points.isNotEmpty ? entity.points.first.x : 0.0;
      final double northing = entity.points.isNotEmpty ? entity.points.first.y : 0.0;
      final double elevation = entity.points.isNotEmpty ? entity.points.first.z : 0.0;

      elements.add(
        ExtractedVectorElement(
          id: entity.handle,
          type: vecType,
          label: entity.textContent.isNotEmpty ? entity.textContent : '${entity.type.name.toUpperCase()} (${entity.layerName})',
          points: offsets,
          easting: easting,
          northing: northing,
          elevation: elevation,
        ),
      );
    }

    return elements;
  }

  void _onDrawingCalibrated(CalibrationResult result) {
    if (_currentDrawing == null) return;

    final updatedElements = _currentDrawing!.extractedElements.map((el) {
      if (el.points.isNotEmpty) {
        final px = el.points.first.dx;
        final py = el.points.first.dy;

        final e = PdfCadConverterService.transformPixelToEasting(
          px: px,
          py: py,
          scale: result.scaleFactor,
          theta: result.rotationAngleRad,
          tE: result.translationX,
          tN: result.translationY,
        );
        final n = PdfCadConverterService.transformPixelToNorthing(
          px: px,
          py: py,
          scale: result.scaleFactor,
          theta: result.rotationAngleRad,
          tE: result.translationX,
          tN: result.translationY,
        );

        return el.copyWith(easting: e, northing: n);
      }
      return el;
    }).toList();

    setState(() {
      _currentDrawing = _currentDrawing!.copyWith(
        isCalibrated: true,
        scaleFactor: result.scaleFactor,
        rotationAngleRad: result.rotationAngleRad,
        translationX: result.translationX,
        translationY: result.translationY,
        rmsError: result.rmsError,
        controlPoints: result.calibratedControlPoints,
        extractedElements: updatedElements,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final areaCalc = PdfCadConverterService.calculateLandArea(
      _extractedSurveyPoints,
    );

    String realAreaText = 'غير محدد بتبويب اللوحة';
    String realPerimeterText = 'غير محدد بتبويب اللوحة';

    if (_cadDocument != null && !_cadDocument!.isEmpty) {
      final featureDoc = CadFeatureRecognizer.analyzeDocument(document: _cadDocument!);
      final plotsAndBuildings = featureDoc.features.values
          .where((f) => f.category == CadFeatureCategory.landPlot || f.category == CadFeatureCategory.building || f.category == CadFeatureCategory.surveyAlignment)
          .toList();

      if (plotsAndBuildings.isNotEmpty) {
        final double sumArea = plotsAndBuildings.fold(0.0, (sum, f) => sum + f.areaSquareMeters);
        final double sumPerimeter = plotsAndBuildings.fold(0.0, (sum, f) => sum + f.perimeterMeters);
        final firstFeature = plotsAndBuildings.first;

        if (sumArea > 0) {
          realAreaText = firstFeature.isUnitless
              ? 'المساحة المستنتجة: ${sumArea.toStringAsFixed(2)} وحدة رسم²'
              : 'المساحة الإجمالية: ${firstFeature.formattedAreaArabic}';
        } else {
          final double unitFactor = CadFeatureRecognizer.getUnitScaleFactor(_cadDocument!.insUnits);
          final double deltaX = (_cadDocument!.maxBounds.x - _cadDocument!.minBounds.x).abs() * unitFactor;
          final double deltaY = (_cadDocument!.maxBounds.y - _cadDocument!.minBounds.y).abs() * unitFactor;
          final double boundsArea = deltaX * deltaY;
          realAreaText = firstFeature.isUnitless
              ? 'مساحة نطاق اللوحة: ${boundsArea.toStringAsFixed(2)} وحدة رسم²'
              : 'مساحة نطاق اللوحة: ${CadFeatureModel(id: "t", primaryHandle: "t", category: CadFeatureCategory.landPlot, nativeLayer: "0", areaSquareMeters: boundsArea).formattedAreaArabic}';
        }

        realPerimeterText = firstFeature.isUnitless
            ? 'المحيط المستنتج: ${(sumPerimeter > 0 ? sumPerimeter : (2 * ((_cadDocument!.maxBounds.x - _cadDocument!.minBounds.x).abs() + (_cadDocument!.maxBounds.y - _cadDocument!.minBounds.y).abs()))).toStringAsFixed(2)} وحدة رسم'
            : 'المحيط الإجمالي للمنشأة: ${(sumPerimeter > 0 ? sumPerimeter : (2 * ((_cadDocument!.maxBounds.x - _cadDocument!.minBounds.x).abs() + (_cadDocument!.maxBounds.y - _cadDocument!.minBounds.y).abs())) * CadFeatureRecognizer.getUnitScaleFactor(_cadDocument!.insUnits)).toStringAsFixed(2)} متر طولي';
      } else {
        final double unitFactor = CadFeatureRecognizer.getUnitScaleFactor(_cadDocument!.insUnits);
        final double deltaX = (_cadDocument!.maxBounds.x - _cadDocument!.minBounds.x).abs() * unitFactor;
        final double deltaY = (_cadDocument!.maxBounds.y - _cadDocument!.minBounds.y).abs() * unitFactor;
        final double boundsArea = deltaX * deltaY;
        final double boundsPerimeter = 2 * (deltaX + deltaY);

        if (_cadDocument!.insUnits == CadUnits.unitless || _cadDocument!.insUnits == CadUnits.unknown) {
          realAreaText = 'مساحة نطاق اللوحة: ${boundsArea.toStringAsFixed(2)} وحدة رسم²';
          realPerimeterText = 'محيط نطاق اللوحة: ${boundsPerimeter.toStringAsFixed(2)} وحدة رسم';
        } else {
          final tempModel = CadFeatureModel(
            id: 'temp',
            primaryHandle: 'temp',
            category: CadFeatureCategory.landPlot,
            nativeLayer: '0',
            areaSquareMeters: boundsArea,
          );
          realAreaText = 'مساحة نطاق اللوحة: ${tempModel.formattedAreaArabic}';
          realPerimeterText = 'محيط نطاق اللوحة: ${boundsPerimeter.toStringAsFixed(2)} متر طولي';
        }
      }
    } else if (areaCalc.areaSquareMeters > 0) {
      realAreaText = 'المساحة الإجمالية: ${areaCalc.formattedArabic}';
      realPerimeterText = 'المحيط الإجمالي للمنشأة: ${areaCalc.perimeterMeters.toStringAsFixed(2)} متر طولي';
    }

    return Scaffold(
      appBar: CustomAppBar(
        title: 'Survey Drawing & PDF to CAD',
        subtitle: 'تحويل ومعايرة اللوحات المساحية PDF إلى إحداثيات و CAD',
        actions: [
          IconButton(
            icon: const Icon(
              Icons.file_upload_rounded,
              color: AppColors.goldAccent,
            ),
            tooltip: 'رفع لوحة مساحية جديدة',
            onPressed: _pickDrawingFile,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // If no drawing file uploaded yet, show Upload Drawing Requirement Card
          if (_selectedFile == null || _currentDrawing == null) ...[
            AppCard(
              hasGoldBorder: true,
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.goldAccent.withOpacity(0.12),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.goldAccent.withOpacity(0.4),
                        width: 1.5,
                      ),
                    ),
                    child: const Icon(
                      Icons.cloud_upload_rounded,
                      color: AppColors.goldAccent,
                      size: 48,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'رفع واختيار اللوحة المساحية',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.goldDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'يرجى رفع ملف الرسم الميداني أو اللوحة المساحية (DXF, SDR33, CSV, TXT) لتفعيل أدوات المعايرة، التفاعل مع الخريطة، والتوقيع المساحي وإستخراج الشكل الهندسي والمساحات.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.secondaryText,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 20),
                  AppButton(
                    text: 'رفع واختيار اللوحة المساحية (DXF)',
                    icon: Icons.file_open_rounded,
                    onPressed: _pickDrawingFile,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],

          // Active Selected File Header & Land Area Calculation Card
          if (_selectedFile != null && _currentDrawing != null) ...[
            AppCard(
              hasGoldBorder: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.electricBlue.withOpacity(0.18),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.insert_drive_file_rounded,
                          color: AppColors.electricBlue,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _currentDrawing!.fileName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _currentDrawing!.isCalibrated
                                        ? AppColors.success.withOpacity(0.2)
                                        : AppColors.warning.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    _currentDrawing!.isCalibrated
                                        ? 'معايرة معتمدة (RMS: ${_currentDrawing!.rmsError.toStringAsFixed(3)}m)'
                                        : 'غير معايرة ميدانياً',
                                    style: TextStyle(
                                      color: _currentDrawing!.isCalibrated
                                          ? AppColors.success
                                          : AppColors.warning,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${_cadDocument?.totalEntityCount ?? _currentDrawing!.extractedElements.length} عناصر مستخرجة',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.secondaryText,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.published_with_changes_rounded,
                          color: AppColors.goldAccent,
                        ),
                        tooltip: 'تغيير الملف المرفوع',
                        onPressed: _pickDrawingFile,
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  // Inferred Land Area & Dimensions Card Section
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primaryNavy.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.goldAccent.withOpacity(0.3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.square_foot_rounded,
                                color: AppColors.goldDark, size: 18),
                            SizedBox(width: 6),
                            Text(
                              'المساحة والأبعاد المستنتجة من اللوحة:',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: AppColors.goldDark,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          realAreaText,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryNavy,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          realPerimeterText,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.secondaryText,
                          ),
                        ),
                        const SizedBox(height: 10),
                        // Quick Convert to DXF Button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryNavy,
                              foregroundColor: AppColors.goldAccent,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                            ),
                            icon: const Icon(Icons.transform_rounded, size: 18),
                            label: const Text(
                              'تحويل فوري إلى DXF / CAD للرسم المباشر والتوقيع',
                              style: TextStyle(fontSize: 12),
                            ),
                            onPressed: _convertAndDownloadDXF,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
          ],

          // Actions List Header
          const SectionHeaderWidget(
            title: 'أدوات تحويل ومعايرة وتوقيع اللوحات',
            subtitle:
                'حدد الإجراء المطلوب لتنفيذه على ملف اللوحة المساحية المرفوع',
            icon: Icons.grid_view_rounded,
          ),

          // Action 1: Interactive Drawing & AutoCAD Viewport Viewer
          AppCard(
            child: Material(
              color: Colors.transparent,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.goldAccent.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.architecture_rounded,
                    color: AppColors.goldAccent,
                    size: 24,
                  ),
                ),
                title: const Text(
                  '1. عارض اللوحة المساحية واستخراج الإحداثيات',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                subtitle: const Text(
                  'مساحة رسم تفاعلية بحجم أوتوكاد مع شعيرات صليب وإمكانية تحديد واستخراج الإحداثيات والشكل الهندسي للمنشأة',
                  style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
                ),
                trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                onTap: () => _ensureFileSelectedThenRun(() {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (ctx) => SurveyDrawingViewerPage(
                        drawing: _currentDrawing!,
                        cadDocument: _cadDocument,
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Action 2: Helmert 2D Affine Calibration Screen
          AppCard(
            child: Material(
              color: Colors.transparent,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.electricBlue.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.center_focus_strong_rounded,
                    color: AppColors.electricBlue,
                    size: 24,
                  ),
                ),
                title: const Text(
                  '2. معايرة الإحداثيات (2D Helmert Transformation)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                subtitle: const Text(
                  'ربط نقاط التحكم باللوحة مع الإحداثيات الميدانية لحساب الدوران والمقياس والإزاحة',
                  style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
                ),
                trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                onTap: () => _ensureFileSelectedThenRun(() async {
                  final CalibrationResult? result =
                      await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (ctx) =>
                          CalibrationScreen(drawing: _currentDrawing!),
                    ),
                  );
                  if (result != null) {
                    _onDrawingCalibrated(result);
                  }
                }),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Action 3: GIS Map Projection & CAD Overlay Screen
          AppCard(
            child: Material(
              color: Colors.transparent,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.accentGreen.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.map_rounded,
                    color: AppColors.accentGreen,
                    size: 24,
                  ),
                ),
                title: const Text(
                  '3. إسقاط اللوحة على الخريطة الميدانية',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                subtitle: const Text(
                  'تسيير ومسح اللوحة فوق خرائط الأقمار الصناعية GPS وتحديد الموقع الميداني الحي',
                  style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
                ),
                trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                onTap: () => _ensureFileSelectedThenRun(() {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (ctx) =>
                          MapProjectionScreen(drawing: _currentDrawing!),
                    ),
                  );
                }),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Action 4: Vector PDF Zoom Canvas View
          AppCard(
            child: Material(
              color: Colors.transparent,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.accentOrange.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.zoom_in_rounded,
                    color: AppColors.accentOrange,
                    size: 24,
                  ),
                ),
                title: const Text(
                  'تكبير ومعاينة اللوحة المتجهية 3D',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                subtitle: const Text(
                  'عرض مكبر بدقة عالية لطبقات PDF وحساب المسافات السريعة',
                  style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
                ),
                trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                onTap: () => _ensureFileSelectedThenRun(() {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (ctx) =>
                          PdfViewerCanvasPage(drawing: _currentDrawing!),
                    ),
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
