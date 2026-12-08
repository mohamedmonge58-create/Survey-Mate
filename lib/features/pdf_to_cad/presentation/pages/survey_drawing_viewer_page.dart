import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../domain/entities/drawing_annotation_entity.dart';
import '../../domain/entities/pdf_cad_drawing_entity.dart';
import '../../domain/models/cad_camera_state.dart';
import '../../domain/models/cad_classification_model.dart';
import '../../domain/models/cad_color_resolver.dart';
import '../../domain/models/cad_document_model.dart';
import '../../domain/models/cad_entity_model.dart';
import '../../domain/models/cad_feature_document.dart';
import '../../domain/models/cad_feature_model.dart';
import '../../domain/models/cad_layer_model.dart';
import '../../domain/services/cad_coordinate_transformer.dart';
import '../../domain/services/cad_feature_recognizer.dart';
import '../../domain/services/cad_interpretation_service.dart';
import '../../domain/services/cad_snapping_engine.dart';
import '../../domain/services/survey_drawing_viewer_service.dart';
import '../widgets/cad_feature_inspector_sheet.dart';
import '../widgets/cad_layer_mapping_dialog.dart';
import '../widgets/web_cad_viewer_widget.dart';

enum DrawingInteractionMode {
  panZoom,
  addPoint,
  drawLine,
  drawPolygon,
  ruler,
  addNote,
}

enum CadVisualStyle {
  wireframe2D,
  conceptual3D,
  realistic3D,
}

class SurveyDrawingViewerPage extends StatefulWidget {
  final PdfCadDrawingEntity drawing;
  final CadDocumentModel? cadDocument;

  const SurveyDrawingViewerPage({
    super.key,
    required this.drawing,
    this.cadDocument,
  });

  @override
  State<SurveyDrawingViewerPage> createState() =>
      _SurveyDrawingViewerPageState();
}

class _SurveyDrawingViewerPageState extends State<SurveyDrawingViewerPage> {
  final UndoRedoStackManager<DrawingAnnotationEntity> _undoRedoManager =
      UndoRedoStackManager<DrawingAnnotationEntity>();
  final GlobalKey<WebCadViewerWidgetState> _webViewerKey =
      GlobalKey<WebCadViewerWidgetState>();

  DrawingInteractionMode _currentMode = DrawingInteractionMode.panZoom;
  CadVisualStyle _visualStyle = CadVisualStyle.wireframe2D;

  // View Mode: False = Pure Mobile CAD Viewport (Default), True = Paper Plan Sheet
  bool _showOriginalPaperSheet = false;
  bool _isSmartMode = true; // Intelligent CAD Interpretation Mode Toggle

  // Category Filters for Intelligent Mode
  bool _showRoads = true;
  bool _showPlots = true;
  bool _showBuildings = true;
  bool _showSurveyPoints = true;
  bool _showContours = true;
  bool _showUtilities = true;
  bool _showDimensions = true;
  bool _showLabels = true;

  // CAD Controls & Camera Architecture
  late CadCameraState _cameraState;
  Offset? _lastFocalPoint;
  bool _showCadGrid = true;
  bool _orthoMode = true;
  bool _osnapMode = true;
  Offset? _crosshairPosition;
  SnapResult? _activeSnapResult;

  // Active CAD Document & Layer Management State
  late CadDocumentModel _cadDoc;
  late Map<String, EntityClassification> _classifications;
  late CadFeatureDocument _featureDoc;
  CadEntityModel? _selectedCadEntity;
  CadFeatureModel? _selectedFeature;
  String _dxfTextContent = '';

  // Scale calibration factor (meters per pixel)
  double _metersPerPixel = 0.05; // Default 1px = 5cm

  // Active annotations list
  late List<DrawingAnnotationEntity> _annotations;
  DrawingAnnotationEntity? _selectedAnnotation;

  // Temporary points for drawing line/polygon/ruler
  final List<Offset> _tempPoints = [];

  @override
  void initState() {
    super.initState();
    _crosshairPosition = const Offset(260, 240);

    // Initialize CAD Document Model
    _cadDoc = widget.cadDocument ??
        CadDocumentModel(
          fileName: widget.drawing.fileName,
          filePath: widget.drawing.filePath,
        );

    final file = File(widget.drawing.filePath);
    if (file.existsSync()) {
      try {
        _dxfTextContent = file.readAsStringSync();
      } catch (e) {
        debugPrint('[CAD_VIEWER_LOG] DXF text read notice: $e');
        _dxfTextContent = '';
      }
    }

    _cameraState = CadCameraState(
      minBounds: _cadDoc.minBounds,
      maxBounds: _cadDoc.maxBounds,
    );

    _classifications = CadInterpretationService.classifyDocumentEntities(_cadDoc);
    _featureDoc = CadFeatureRecognizer.analyzeDocument(document: _cadDoc);

    debugPrint('[CAD_ENGINE_LOG] Parser used: DwgDxfParserEngine | WebGL Engine: WebCadViewerWidget | Features Interpreted: ${_featureDoc.features.length}');

    // Populate annotations from actual extracted elements of the uploaded drawing
    if (widget.drawing.extractedElements.isNotEmpty) {
      _annotations = widget.drawing.extractedElements.map((el) {
        AnnotationType annType = AnnotationType.point;
        Color col = const Color(0xFF00E5FF); // Cyan

        if (el.type == PdfVectorType.line || el.type == PdfVectorType.dimension) {
          annType = AnnotationType.line;
          col = const Color(0xFFFFD166); // Yellow
        } else if (el.type == PdfVectorType.polygon) {
          annType = AnnotationType.polygon;
          col = const Color(0xFF00FF88); // Green
        } else if (el.type == PdfVectorType.textLabel) {
          annType = AnnotationType.note;
          col = const Color(0xFFFF5722); // Orange
        }

        return DrawingAnnotationEntity(
          id: el.id,
          type: annType,
          title: el.label,
          code: el.type.name.toUpperCase(),
          pixelPoints: el.points.isNotEmpty ? el.points : [const Offset(150, 150)],
          easting: el.easting,
          northing: el.northing,
          elevation: el.elevation ?? 100.0,
          color: col,
        );
      }).toList();
    } else {
      _annotations = [
        const DrawingAnnotationEntity(
          id: 'ann_1',
          type: AnnotationType.point,
          title: 'P-101 (ركن المبنى الرئيسي)',
          code: 'BLDG',
          pixelPoints: [Offset(120, 150)],
          easting: 500120.500,
          northing: 2700150.800,
          elevation: 654.320,
          color: Color(0xFF00E5FF),
        ),
      ];
    }
  }

  void _saveStateForUndo() {
    _undoRedoManager.pushState(_annotations);
  }

  void _undo() {
    final previousState = _undoRedoManager.undo(_annotations);
    if (previousState != null) {
      setState(() {
        _annotations = previousState;
        _selectedAnnotation = null;
      });
    }
  }

  void _redo() {
    final nextState = _undoRedoManager.redo(_annotations);
    if (nextState != null) {
      setState(() {
        _annotations = nextState;
        _selectedAnnotation = null;
      });
    }
  }

  void _fitToScreen() {
    final Size canvasSize = MediaQuery.of(context).size;
    _webViewerKey.currentState?.zoomExtents();
    setState(() {
      _cameraState = _cameraState.fitExtents(canvasSize);
      _selectedAnnotation = null;
      _selectedCadEntity = null;
      _selectedFeature = null;
      _tempPoints.clear();
      _crosshairPosition = const Offset(260, 240);
    });
  }

  void _zoomIn() {
    final Size canvasSize = MediaQuery.of(context).size;
    final Offset center = Offset(canvasSize.width / 2, canvasSize.height / 2);
    setState(() {
      _cameraState = _cameraState.zoomAroundFocalPoint(1.4, center);
    });
  }

  void _zoomOut() {
    final Size canvasSize = MediaQuery.of(context).size;
    final Offset center = Offset(canvasSize.width / 2, canvasSize.height / 2);
    setState(() {
      _cameraState = _cameraState.zoomAroundFocalPoint(0.7, center);
    });
  }

  void _resetView() {
    final Size canvasSize = MediaQuery.of(context).size;
    _webViewerKey.currentState?.zoomExtents();
    setState(() {
      _cameraState = _cameraState.resetView(canvasSize);
    });
  }

  void _fitWidth() {
    final Size canvasSize = MediaQuery.of(context).size;
    setState(() {
      _cameraState = _cameraState.fitWidth(canvasSize);
    });
  }

  void _fitHeight() {
    final Size canvasSize = MediaQuery.of(context).size;
    setState(() {
      _cameraState = _cameraState.fitHeight(canvasSize);
    });
  }

  void _onDoubleTapZoom(TapDownDetails details) {
    if (_cameraState.scale > 1.5) {
      _fitToScreen();
    } else {
      final tapPos = details.localPosition;
      setState(() {
        _cameraState = _cameraState.zoomAroundFocalPoint(2.5, tapPos);
      });
    }
  }

  double _initialGestureScale = 1.0;

  void _onScaleStart(ScaleStartDetails details) {
    _lastFocalPoint = details.focalPoint;
    _initialGestureScale = _cameraState.scale;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    if (_lastFocalPoint == null) return;

    final Offset delta = details.focalPoint - _lastFocalPoint!;
    _lastFocalPoint = details.focalPoint;

    if (details.pointerCount > 1) {
      // 2-Finger Smooth Pinch Zoom & Pan
      final double targetScale = _initialGestureScale * details.scale;
      setState(() {
        _cameraState = _cameraState
            .setAbsoluteScaleAroundFocalPoint(targetScale, details.focalPoint)
            .panBy(delta);
      });
    } else if (_currentMode == DrawingInteractionMode.panZoom) {
      // 1-Finger Smooth Pan
      setState(() {
        _cameraState = _cameraState.panBy(delta);
      });
    }
  }

  void _onScaleEnd(ScaleEndDetails details) {
    _lastFocalPoint = null;
  }

  void _toggleLayerVisibility(String layerName) {
    setState(() {
      final layer = _cadDoc.layers[layerName];
      if (layer != null) {
        final updatedLayer = layer.copyWith(isVisible: !layer.isVisible);
        final updatedLayers = Map<String, CadLayerModel>.from(_cadDoc.layers);
        updatedLayers[layerName] = updatedLayer;
        _cadDoc = _cadDoc.copyWith(layers: updatedLayers);
        _webViewerKey.currentState?.setLayerVisibility(layerName, updatedLayer.isVisible);
      }
    });
  }

  void _showReclassifyFeatureDialog(CadFeatureModel feature) {
    CadFeatureCategory selectedCategory = feature.category;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.primaryNavy,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.goldAccent, width: 1.5),
        ),
        title: const Row(
          children: [
            Icon(Icons.edit_note_rounded, color: AppColors.goldAccent),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'تعديل وإعادة تصنيف العنصر الهندسي',
                style: TextStyle(color: Colors.white, fontSize: 15),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: StatefulBuilder(
          builder: (context, setDialogState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'عنصر Handle ID: ${feature.primaryHandle}  |  الطبقة: ${feature.nativeLayer}',
                style: const TextStyle(color: Colors.white70, fontSize: 11),
              ),
              const SizedBox(height: 12),
              const Text(
                'اختر التصنيف الهندسي الصحيح:',
                style: TextStyle(color: AppColors.goldAccent, fontWeight: FontWeight.bold, fontSize: 12),
              ),
              const SizedBox(height: 8),
              DropdownButton<CadFeatureCategory>(
                value: selectedCategory,
                dropdownColor: AppColors.primaryNavy,
                isExpanded: true,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                items: CadFeatureCategory.values.map((cat) {
                  return DropdownMenuItem(
                    value: cat,
                    child: Text(cat.name.toUpperCase()),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) {
                    setDialogState(() => selectedCategory = val);
                  }
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('إلغاء', style: TextStyle(color: Colors.white60)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.goldAccent,
              foregroundColor: Colors.black,
            ),
            onPressed: () {
              final updatedFeature = feature.copyWith(
                category: selectedCategory,
                confidenceScore: 1.0,
                confidenceTier: ConfidenceTier.high,
                isUserOverridden: true,
                reasons: ['User manually overridden in Survey Mate'],
              );
              final updatedOverrides = Map<String, CadFeatureModel>.from(_featureDoc.userOverrides)
                ..[feature.primaryHandle] = updatedFeature;
              final updatedFeatures = Map<String, CadFeatureModel>.from(_featureDoc.features)
                ..[feature.primaryHandle] = updatedFeature;

              setState(() {
                _featureDoc = _featureDoc.copyWith(
                  features: updatedFeatures,
                  userOverrides: updatedOverrides,
                );
                _selectedFeature = updatedFeature;
              });

              Navigator.of(ctx).pop();
              _showCadNotice('تم حفظ التصنيف المعدل للعنصر بنجاح!');
            },
            child: const Text('حفظ التعديل'),
          ),
        ],
      ),
    );
  }

  void _showFeatureInspectorSheet(CadFeatureModel feature) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => CadFeatureInspectorSheet(
        feature: feature,
        nativeEntity: _cadDoc.entities[feature.primaryHandle],
        onReclassifyRequested: () {
          Navigator.of(ctx).pop();
          _showReclassifyFeatureDialog(feature);
        },
      ),
    );
  }

  void _showLayerMappingDialog() {
    showDialog(
      context: context,
      builder: (ctx) => CadLayerMappingDialog(
        cadDocument: _cadDoc,
        currentCustomMappings: _featureDoc.customLayerMappings,
        onSaveCustomMappings: (updatedMappings) {
          setState(() {
            _featureDoc = CadFeatureRecognizer.analyzeDocument(
              document: _cadDoc,
              customLayerMappings: updatedMappings,
              userOverrides: _featureDoc.userOverrides,
            );
          });
          _showCadNotice('تم إعادة تحليل وتصنيف طبقات اللوحة وفق القواعد المخصصة بنجاح!');
        },
      ),
    );
  }

  bool _isFeatureCategoryVisible(CadFeatureCategory cat) {
    switch (cat) {
      case CadFeatureCategory.road:
      case CadFeatureCategory.roadCenterline:
      case CadFeatureCategory.roadBoundary:
        return _showRoads;
      case CadFeatureCategory.landPlot:
      case CadFeatureCategory.plotBoundary:
        return _showPlots;
      case CadFeatureCategory.building:
        return _showBuildings;
      case CadFeatureCategory.surveyPoint:
      case CadFeatureCategory.controlPoint:
        return _showSurveyPoints;
      case CadFeatureCategory.contour:
        return _showContours;
      case CadFeatureCategory.utilityWater:
      case CadFeatureCategory.utilityElectric:
        return _showUtilities;
      case CadFeatureCategory.dimension:
        return _showDimensions;
      case CadFeatureCategory.textLabel:
        return _showLabels;
      default:
        return true;
    }
  }

  void _showLayerManagerBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) => Container(
          height: MediaQuery.of(context).size.height * 0.65,
          padding: const EdgeInsets.all(18),
          decoration: const BoxDecoration(
            color: AppColors.primaryNavy,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(top: BorderSide(color: AppColors.goldAccent, width: 1.5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.layers_rounded, color: AppColors.goldAccent, size: 22),
                      SizedBox(width: 8),
                      Text(
                        'إدارة طبقات اللوحة المساحية (CAD Layers)',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
              const Divider(color: Colors.white24, height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.goldAccent,
                    side: const BorderSide(color: AppColors.goldAccent),
                  ),
                  icon: const Icon(Icons.tune_rounded, size: 18),
                  label: const Text('تخصيص تصنيف الطبقات (Custom Layer Mapping Rules)'),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _showLayerMappingDialog();
                  },
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView.builder(
                  itemCount: _cadDoc.layers.length,
                  itemBuilder: (c, idx) {
                    final layer = _cadDoc.layers.values.elementAt(idx);
                    final color = layer.color.toFlutterColor(
                      layerColor: const CadColor.aci(7),
                      isBackgroundDark: true,
                    );

                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: ListTile(
                        leading: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1),
                          ),
                        ),
                        title: Text(
                          layer.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          '${layer.entityHandles.length} عناصر  |  LineWeight: ${layer.lineWeight}mm',
                          style: const TextStyle(color: Colors.white60, fontSize: 11),
                        ),
                        trailing: Checkbox(
                          value: layer.isVisible,
                          activeColor: AppColors.goldAccent,
                          checkColor: Colors.black,
                          onChanged: (val) {
                            _toggleLayerVisibility(layer.name);
                            setSheetState(() {});
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showImportReportDialog() {
    final int supportedCount = _cadDoc.entities.length;
    final int unsupportedCount = _cadDoc.unsupportedEntities.values.fold(0, (a, b) => a + b);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.primaryNavy,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.goldAccent, width: 1.5),
        ),
        title: const Row(
          children: [
            Icon(Icons.assessment_rounded, color: AppColors.goldAccent),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'تقرير استيراد وتحليل ملف CAD/DWG',
                style: TextStyle(color: Colors.white, fontSize: 15),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'اسم الملف: ${_cadDoc.fileName}',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
              ),
              const SizedBox(height: 4),
              Text(
                'إصدار AutoCAD: ${_cadDoc.acadVersion}  |  الوحدة: ${_cadDoc.insUnits.name.toUpperCase()}',
                style: const TextStyle(color: Colors.white70, fontSize: 11),
              ),
              const Divider(color: Colors.white24, height: 16),

              const Text(
                'إحصائيات الكيانات المستخرجة:',
                style: TextStyle(color: AppColors.goldAccent, fontWeight: FontWeight.bold, fontSize: 12),
              ),
              const SizedBox(height: 6),
              Text('• إجمالي الطبقات (Layers): ${_cadDoc.layers.length}', style: const TextStyle(color: Colors.white, fontSize: 12)),
              Text('• العناصر المدعومة المستخرجة: $supportedCount', style: const TextStyle(color: AppColors.success, fontSize: 12, fontWeight: FontWeight.bold)),
              Text('• العناصر غير المدعومة: $unsupportedCount', style: const TextStyle(color: AppColors.warning, fontSize: 12)),

              if (_cadDoc.unsupportedEntities.isNotEmpty) ...[
                const SizedBox(height: 10),
                const Text(
                  'تفاصيل الكيانات المستبعدة:',
                  style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 11),
                ),
                ..._cadDoc.unsupportedEntities.entries.map(
                  (e) => Text('   - ${e.key}: ${e.value} عناصر', style: const TextStyle(color: Colors.white54, fontSize: 11)),
                ),
              ],

              const SizedBox(height: 10),
              const Text(
                'حدود المخطط (Extents Bounds):',
                style: TextStyle(color: AppColors.goldAccent, fontWeight: FontWeight.bold, fontSize: 12),
              ),
              const SizedBox(height: 4),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  'Min: (${_cadDoc.minBounds.x.toStringAsFixed(2)}, ${_cadDoc.minBounds.y.toStringAsFixed(2)})\nMax: (${_cadDoc.maxBounds.x.toStringAsFixed(2)}, ${_cadDoc.maxBounds.y.toStringAsFixed(2)})',
                  style: const TextStyle(color: Color(0xFF00E5FF), fontFamily: 'monospace', fontSize: 11),
                ),
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.electricBlue,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.copy_rounded, size: 16),
            label: const Text('نسخ التقرير التشخيصي (Copy Diagnostics)'),
            onPressed: () {
              Navigator.of(ctx).pop();
              _copyDiagnosticsToClipboard();
            },
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.goldAccent,
              foregroundColor: Colors.black,
            ),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('حسناً'),
          ),
        ],
      ),
    );
  }

  void _copyDiagnosticsToClipboard() {
    final buffer = StringBuffer();
    buffer.writeln('========================================');
    buffer.writeln('SURVEY MATE CAD DIAGNOSTICS REPORT');
    buffer.writeln('========================================');
    buffer.writeln('File Name: ${_cadDoc.fileName}');
    buffer.writeln('File Path: ${_cadDoc.filePath}');
    buffer.writeln('AutoCAD Version: ${_cadDoc.acadVersion}');
    buffer.writeln('Units: ${_cadDoc.insUnits.name.toUpperCase()}');
    buffer.writeln('Computed Min Bounds: (${_cadDoc.minBounds.x.toStringAsFixed(4)}, ${_cadDoc.minBounds.y.toStringAsFixed(4)}, ${_cadDoc.minBounds.z.toStringAsFixed(4)})');
    buffer.writeln('Computed Max Bounds: (${_cadDoc.maxBounds.x.toStringAsFixed(4)}, ${_cadDoc.maxBounds.y.toStringAsFixed(4)}, ${_cadDoc.maxBounds.z.toStringAsFixed(4)})');
    buffer.writeln('Current Camera Zoom: ${_cameraState.zoomPercentageString} (scale: ${_cameraState.scale.toStringAsFixed(4)})');
    buffer.writeln('Interpreted Features: ${_featureDoc.features.length}');
    buffer.writeln('');

    buffer.writeln('--- LAYER STATISTICS (${_cadDoc.layers.length} Total Layers) ---');
    int visibleLayers = 0;
    int hiddenLayers = 0;
    int frozenLayers = 0;
    for (final layer in _cadDoc.layers.values) {
      if (layer.isFrozen) frozenLayers++;
      if (!layer.isVisible) hiddenLayers++;
      if (layer.isVisible) visibleLayers++;
      buffer.writeln('Layer "${layer.name}": Visible=${layer.isVisible}, Frozen=${layer.isFrozen}, ACI=${layer.color.aciIndex}, Entities=${layer.entityHandles.length}');
    }
    buffer.writeln('Summary: Visible Layers: $visibleLayers | Hidden (Off): $hiddenLayers | Frozen: $frozenLayers');
    buffer.writeln('');

    buffer.writeln('--- ENTITY COUNTS BY TYPE (${_cadDoc.entities.length} Total Entities) ---');
    final Map<CadEntityType, int> counts = {};
    final Map<CadEntityType, List<CadEntityModel>> entityGroups = {};
    for (final entity in _cadDoc.entities.values) {
      counts[entity.type] = (counts[entity.type] ?? 0) + 1;
      entityGroups.putIfAbsent(entity.type, () => []).add(entity);
    }
    counts.forEach((type, count) {
      buffer.writeln('   ${type.name.toUpperCase()}: $count');
    });
    buffer.writeln('');

    buffer.writeln('--- SAMPLE ENTITIES (First 20 per Type with WCS Coordinates) ---');
    entityGroups.forEach((type, list) {
      buffer.writeln('\n[${type.name.toUpperCase()} Samples (Total ${list.length})]');
      final int sampleCount = math.min(20, list.length);
      for (int i = 0; i < sampleCount; i++) {
        final e = list[i];
        final ptsStr = e.points.map((p) => '(${p.x.toStringAsFixed(3)}, ${p.y.toStringAsFixed(3)}, ${p.z.toStringAsFixed(3)})').join(', ');
        final String textDetail = e.textContent.isNotEmpty ? ' | Text: "${e.textContent}"' : '';
        buffer.writeln('   Handle: ${e.handle} | Layer: ${e.layerName} | Color: ${e.color.mode.name} | Pts: [$ptsStr]$textDetail');
      }
    });
    buffer.writeln('========================================');

    Clipboard.setData(ClipboardData(text: buffer.toString()));
    _showCadNotice('تم نسخ التقرير التشخيصي الشامل إلى الحافظة بنجاح!');
  }

  void _showCadNotice(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: AppColors.primaryNavy,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showPointCoordinatesDialog(Vector3D pt, {String? pointName, SnapMode? snapMode}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AppCard(
        hasGoldBorder: true,
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00E5FF).withOpacity(0.18),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.location_on_rounded, color: Color(0xFF00E5FF), size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pointName != null && pointName.isNotEmpty ? 'النقطة: $pointName' : 'إحداثيات النقطة المحددة',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.goldDark),
                      ),
                      if (snapMode != null)
                        Text(
                          'التقاط ذكي: ${snapMode.name.toUpperCase()} (OSNAP)',
                          style: const TextStyle(fontSize: 11, color: Color(0xFF00FF88), fontWeight: FontWeight.bold),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: Colors.white54),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
            const Divider(color: Colors.white24, height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF05080E),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white12),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('الشرقية (Easting - X):', style: TextStyle(color: Colors.white70, fontSize: 12)),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text('${pt.x.toStringAsFixed(3)} m', style: const TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.bold, fontFamily: 'monospace', fontSize: 13)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('الشمالية (Northing - Y):', style: TextStyle(color: Colors.white70, fontSize: 12)),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text('${pt.y.toStringAsFixed(3)} m', style: const TextStyle(color: Color(0xFF00E5FF), fontWeight: FontWeight.bold, fontFamily: 'monospace', fontSize: 13)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('المنسوب (Elevation - Z):', style: TextStyle(color: Colors.white70, fontSize: 12)),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text('${pt.z.toStringAsFixed(3)} m', style: const TextStyle(color: AppColors.goldDark, fontWeight: FontWeight.bold, fontFamily: 'monospace', fontSize: 13)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.goldAccent,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: const Text('نسخ الإحداثيات (Copy E, N, Z)', style: TextStyle(fontWeight: FontWeight.bold)),
                onPressed: () {
                  Clipboard.setData(ClipboardData(
                    text: 'E: ${pt.x.toStringAsFixed(3)}, N: ${pt.y.toStringAsFixed(3)}, Z: ${pt.z.toStringAsFixed(3)}',
                  ));
                  Navigator.of(ctx).pop();
                  _showCadNotice('تم نسخ إحداثيات النقطة إلى الحافظة!');
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onCanvasTapDown(TapDownDetails details) {
    final tapPos = details.localPosition;

    if (_osnapMode) {
      final snap = CadSnappingEngine.findSnapCandidate(
        touchScreenPos: tapPos,
        document: _cadDoc,
        transformMatrix: _cameraState.transformMatrix,
      );
      setState(() {
        _activeSnapResult = snap;
        _crosshairPosition = snap?.screenPosition ?? tapPos;
      });
    } else {
      setState(() {
        _crosshairPosition = tapPos;
        _activeSnapResult = null;
      });
    }

    final Vector3D cadWcsPt = CadCoordinateTransformer.viewportToWcs(
      screenPoint: _crosshairPosition ?? tapPos,
      transformMatrix: _cameraState.transformMatrix,
    );

    // 1. Ruler / Distance Measurement Tool
    if (_currentMode == DrawingInteractionMode.ruler) {
      setState(() {
        _tempPoints.add(_crosshairPosition ?? tapPos);
      });
      if (_tempPoints.length >= 2) {
        final p1Wcs = CadCoordinateTransformer.viewportToWcs(screenPoint: _tempPoints[_tempPoints.length - 2], transformMatrix: _cameraState.transformMatrix);
        final p2Wcs = CadCoordinateTransformer.viewportToWcs(screenPoint: _tempPoints.last, transformMatrix: _cameraState.transformMatrix);
        final dx = p2Wcs.x - p1Wcs.x;
        final dy = p2Wcs.y - p1Wcs.y;
        final distMeters = math.sqrt(dx * dx + dy * dy);
        _showCadNotice('المسافة بين النقطتين: ${distMeters.toStringAsFixed(3)} متر طولي');
      }
      return;
    }

    // 2. Polygon Area Measurement Tool
    if (_currentMode == DrawingInteractionMode.drawPolygon) {
      setState(() {
        _tempPoints.add(_crosshairPosition ?? tapPos);
      });
      if (_tempPoints.length >= 3) {
        final wcsPoly = _tempPoints.map((pt) => CadCoordinateTransformer.viewportToWcs(screenPoint: pt, transformMatrix: _cameraState.transformMatrix)).toList();
        final area = CadFeatureRecognizer.calculateShoelaceArea(wcsPoly);
        _showCadNotice('المساحة المحددة: ${area.toStringAsFixed(2)} م² (${(area / 4200.83).toStringAsFixed(3)} فدان)');
      }
      return;
    }

    // 3. Point Inspection Tool & Direct Point Tap
    CadEntityModel? tappedEntity;
    String? pointLabel;
    for (final entity in _cadDoc.entities.values) {
      if (entity.points.isEmpty) continue;
      for (final p in entity.points) {
        final screenPx = CadCoordinateTransformer.wcsToViewport(
          wcsPoint: p,
          transformMatrix: _cameraState.transformMatrix,
        );
        if ((screenPx - tapPos).distance < 35) {
          tappedEntity = entity;
          if (entity.textContent.isNotEmpty) {
            pointLabel = entity.textContent;
          }
          break;
        }
      }
      if (tappedEntity != null) break;
    }

    // 4. Feature Selection & Inspection
    bool featureInspected = false;
    if (_featureDoc.features.isNotEmpty) {
      for (final feat in _featureDoc.features.values) {
        if (!_isFeatureCategoryVisible(feat.category)) continue;

        if (_cadDoc.entities.containsKey(feat.primaryHandle)) {
          final entity = _cadDoc.entities[feat.primaryHandle]!;
          if (entity.points.isNotEmpty) {
            final firstPx = CadCoordinateTransformer.wcsToViewport(
              wcsPoint: entity.points.first,
              transformMatrix: _cameraState.transformMatrix,
            );
            if ((firstPx - tapPos).distance < 35) {
              setState(() {
                _selectedFeature = feat;
                _selectedCadEntity = entity;
              });
              _showFeatureInspectorSheet(feat);
              featureInspected = true;
              break;
            }
          }
        }
      }
    }

    if (!featureInspected) {
      _showPointCoordinatesDialog(
        cadWcsPt,
        pointName: pointLabel ?? (tappedEntity?.handle != null ? 'Handle: ${tappedEntity!.handle}' : null),
        snapMode: _activeSnapResult?.mode,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final double liveEasting = 500000.0 +
        ((_crosshairPosition?.dx ?? 260) * _metersPerPixel);
    final double liveNorthing = 2700000.0 +
        ((500 - (_crosshairPosition?.dy ?? 240)) * _metersPerPixel);

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                // Top Mobile CAD Navigation Bar with Smart Mode Toggle
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  color: const Color(0xFF161D26),
                  child: Row(
                    children: [
                      ActionChip(
                        avatar: Icon(
                          _isSmartMode ? Icons.psychology_rounded : Icons.architecture_rounded,
                          color: _isSmartMode ? AppColors.goldAccent : Colors.white,
                          size: 16,
                        ),
                        label: Text(
                          _isSmartMode ? 'النمط الذكي 🧠' : 'أوتوكاد 📐',
                          style: TextStyle(
                            color: _isSmartMode ? AppColors.goldAccent : Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        backgroundColor: _isSmartMode ? AppColors.primaryNavy : Colors.black45,
                        onPressed: () {
                          setState(() {
                            _isSmartMode = !_isSmartMode;
                          });
                          _showCadNotice(_isSmartMode
                              ? 'تم تفعيل التفسير الذكي والتحليل الهندسي للوحة'
                              : 'تم تفعيل العرض الهندسي المباشر لأوتوكاد');
                        },
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.assessment_rounded, color: AppColors.goldAccent, size: 20),
                                tooltip: 'تقرير التفسير الذكي للوحة',
                                onPressed: _showImportReportDialog,
                              ),
                              IconButton(
                                icon: const Icon(Icons.zoom_in_map_rounded, color: Colors.white, size: 20),
                                tooltip: 'Zoom Extents (ZE)',
                                onPressed: _fitToScreen,
                              ),
                              IconButton(
                                icon: const Icon(Icons.layers_rounded, color: AppColors.goldAccent, size: 20),
                                tooltip: 'إدارة الطبقات',
                                onPressed: _showLayerManagerBottomSheet,
                              ),
                            ],
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.of(context).maybePop(),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: Color(0xFF00E5FF),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close_rounded, color: Colors.black, size: 18),
                        ),
                      ),
                    ],
                  ),
                ),

                // Category Filter Bar for Smart Mode
                if (_isSmartMode)
                  Container(
                    color: const Color(0xFF0A0F18),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          FilterChip(
                            label: const Text('شوارع 🛣', style: TextStyle(fontSize: 10)),
                            selected: _showRoads,
                            selectedColor: const Color(0xFFFF9800).withOpacity(0.3),
                            onSelected: (val) => setState(() => _showRoads = val),
                          ),
                          const SizedBox(width: 4),
                          FilterChip(
                            label: const Text('قطع أراضي 🏗', style: TextStyle(fontSize: 10)),
                            selected: _showPlots,
                            selectedColor: const Color(0xFF00FF88).withOpacity(0.3),
                            onSelected: (val) => setState(() => _showPlots = val),
                          ),
                          const SizedBox(width: 4),
                          FilterChip(
                            label: const Text('مباني 🏢', style: TextStyle(fontSize: 10)),
                            selected: _showBuildings,
                            selectedColor: const Color(0xFFFF5252).withOpacity(0.3),
                            onSelected: (val) => setState(() => _showBuildings = val),
                          ),
                          const SizedBox(width: 4),
                          FilterChip(
                            label: const Text('نقاط مساحية 📍', style: TextStyle(fontSize: 10)),
                            selected: _showSurveyPoints,
                            selectedColor: const Color(0xFF00E5FF).withOpacity(0.3),
                            onSelected: (val) => setState(() => _showSurveyPoints = val),
                          ),
                          const SizedBox(width: 4),
                          FilterChip(
                            label: const Text('خطوط كنتور ⛰', style: TextStyle(fontSize: 10)),
                            selected: _showContours,
                            selectedColor: const Color(0xFFFFD166).withOpacity(0.3),
                            onSelected: (val) => setState(() => _showContours = val),
                          ),
                          const SizedBox(width: 4),
                          FilterChip(
                            label: const Text('شبكات مرافق ⚡', style: TextStyle(fontSize: 10)),
                            selected: _showUtilities,
                            selectedColor: const Color(0xFFE040FB).withOpacity(0.3),
                            onSelected: (val) => setState(() => _showUtilities = val),
                          ),
                          const SizedBox(width: 4),
                          FilterChip(
                            label: const Text('أبعاد 📏', style: TextStyle(fontSize: 10)),
                            selected: _showDimensions,
                            selectedColor: Colors.white24,
                            onSelected: (val) => setState(() => _showDimensions = val),
                          ),
                          const SizedBox(width: 4),
                          FilterChip(
                            label: const Text('نصوص 🏷', style: TextStyle(fontSize: 10)),
                            selected: _showLabels,
                            selectedColor: Colors.white24,
                            onSelected: (val) => setState(() => _showLabels = val),
                          ),
                          const SizedBox(width: 6),
                          ActionChip(
                            avatar: const Icon(Icons.tune_rounded, color: AppColors.goldAccent, size: 14),
                            label: const Text('قواعد التصنيف ⚙', style: TextStyle(fontSize: 10, color: AppColors.goldAccent)),
                            backgroundColor: AppColors.primaryNavy,
                            onPressed: _showLayerMappingDialog,
                          ),
                        ],
                      ),
                    ),
                  ),

                // Main Viewport Container
                Expanded(
                  child: Container(
                    color: const Color(0xFF05080E),
                    child: GestureDetector(
                      onScaleStart: _onScaleStart,
                      onScaleUpdate: _onScaleUpdate,
                      onScaleEnd: _onScaleEnd,
                      onDoubleTapDown: _onDoubleTapZoom,
                      onTapDown: _onCanvasTapDown,
                      child: CustomPaint(
                        size: Size.infinite,
                        painter: AutoCADCanvasPainter(
                          drawing: widget.drawing,
                          cadDocument: _cadDoc,
                          featureDoc: _featureDoc,
                          isSmartMode: _isSmartMode,
                          showRoads: _showRoads,
                          showPlots: _showPlots,
                          showBuildings: _showBuildings,
                          showSurveyPoints: _showSurveyPoints,
                          showContours: _showContours,
                          showUtilities: _showUtilities,
                          showDimensions: _showDimensions,
                          showLabels: _showLabels,
                          cameraState: _cameraState,
                          annotations: _annotations,
                          tempPoints: _tempPoints,
                          selectedAnnotation: _selectedAnnotation,
                          crosshairPos: _crosshairPosition,
                          activeSnapResult: _activeSnapResult,
                          showCadGrid: _showCadGrid,
                          showOriginalPaperSheet: _showOriginalPaperSheet,
                          visualStyle: _visualStyle,
                          isDark: isDark,
                        ),
                      ),
                    ),
                  ),
                ),

                // Status Bar
                InkWell(
                  onTap: _showImportReportDialog,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    color: const Color(0xFF090D14),
                    child: Row(
                      children: [
                        const Icon(Icons.psychology_rounded, color: Color(0xFF00E5FF), size: 14),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              'SmartMode: $_isSmartMode  |  Features: ${_featureDoc.features.length}  |  Zoom: ${_cameraState.zoomPercentageString}  |  X: ${liveEasting.toStringAsFixed(3)} m  |  Y: ${liveNorthing.toStringAsFixed(3)} m',
                              style: const TextStyle(
                                color: Color(0xFF00E5FF),
                                fontSize: 10,
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Floating Interaction Toolbar (Pan/Zoom, Ruler, Area, Points, Fit)
            Positioned(
              right: 12,
              top: 100,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryNavy.withOpacity(0.90),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.goldAccent.withOpacity(0.6), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.5),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: Icon(
                        Icons.pan_tool_rounded,
                        color: _currentMode == DrawingInteractionMode.panZoom ? AppColors.goldAccent : Colors.white70,
                        size: 20,
                      ),
                      tooltip: 'التحرك والتكبير (Pan & Zoom)',
                      onPressed: () => setState(() {
                        _currentMode = DrawingInteractionMode.panZoom;
                        _tempPoints.clear();
                        _showCadNotice('تفعيل وضع التحرك والتكبير');
                      }),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.straighten_rounded,
                        color: _currentMode == DrawingInteractionMode.ruler ? AppColors.goldAccent : Colors.white70,
                        size: 20,
                      ),
                      tooltip: 'قياس المسافات بين النقاط',
                      onPressed: () => setState(() {
                        _currentMode = DrawingInteractionMode.ruler;
                        _tempPoints.clear();
                        _showCadNotice('تفعيل أداة قياس المسافات - انقر على النقاط لحساب المسافة');
                      }),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.square_foot_rounded,
                        color: _currentMode == DrawingInteractionMode.drawPolygon ? AppColors.goldAccent : Colors.white70,
                        size: 20,
                      ),
                      tooltip: 'حساب المساحة الميدانية',
                      onPressed: () => setState(() {
                        _currentMode = DrawingInteractionMode.drawPolygon;
                        _tempPoints.clear();
                        _showCadNotice('تفعيل أداة حساب المساحة - انقر على أركان الشكل لحساب المساحة');
                      }),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.add_location_alt_rounded,
                        color: _currentMode == DrawingInteractionMode.addPoint ? AppColors.goldAccent : Colors.white70,
                        size: 20,
                      ),
                      tooltip: 'استخراج إحداثيات نقطة',
                      onPressed: () => setState(() {
                        _currentMode = DrawingInteractionMode.addPoint;
                        _tempPoints.clear();
                        _showCadNotice('تفعيل أداة تحديد النقطة - انقر على أي مكان لاستخراج إحداثياته');
                      }),
                    ),
                    const Divider(color: Colors.white24, height: 12),
                    IconButton(
                      icon: const Icon(Icons.zoom_in_map_rounded, color: Color(0xFF00E5FF), size: 20),
                      tooltip: 'Zoom Extents (إعادة ضبط الشاشة)',
                      onPressed: _fitToScreen,
                    ),
                  ],
                ),
              ),
            ),

            // Interactive Feature Inspector Sheet
            if (_selectedFeature != null)
              Positioned(
                left: 14,
                right: 14,
                bottom: 20,
                child: AppCard(
                  hasGoldBorder: true,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.goldAccent.withOpacity(0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.psychology_rounded, color: AppColors.goldAccent, size: 20),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'التصنيف: ${_selectedFeature!.category.name.toUpperCase()} (ثقة: ${(_selectedFeature!.confidenceScore * 100).toInt()}%)',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.goldDark),
                                ),
                                Text(
                                  'Handle: ${_selectedFeature!.primaryHandle}  |  الطبقة: ${_selectedFeature!.nativeLayer}',
                                  style: const TextStyle(fontSize: 11, color: Colors.white70),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit_note_rounded, color: AppColors.goldAccent),
                            tooltip: 'تعديل وتصحيح التصنيف',
                            onPressed: () => _showReclassifyFeatureDialog(_selectedFeature!),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded, color: Colors.white54),
                            onPressed: () => setState(() => _selectedFeature = null),
                          ),
                        ],
                      ),
                      const Divider(color: Colors.white24, height: 12),
                      if (_selectedFeature!.areaSquareMeters > 0)
                        Text(
                          '• المساحة المحسوبة: ${_selectedFeature!.formattedAreaArabic}',
                          style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      if (_selectedFeature!.perimeterMeters > 0)
                        Text(
                          '• المحيط الهيكلي: ${_selectedFeature!.perimeterMeters.toStringAsFixed(2)} متر طولي',
                          style: const TextStyle(fontSize: 11, color: Colors.white70),
                        ),
                      if (_selectedFeature!.plotNumber.isNotEmpty)
                        Text(
                          '• رقم القطعة المقترن: ${_selectedFeature!.plotNumber}',
                          style: const TextStyle(fontSize: 11, color: Color(0xFF00FF88), fontWeight: FontWeight.bold),
                        ),
                      if (_selectedFeature!.roadName.isNotEmpty)
                        Text(
                          '• اسم الشارع المقترن: ${_selectedFeature!.roadName}',
                          style: const TextStyle(fontSize: 11, color: Color(0xFF00E5FF), fontWeight: FontWeight.bold),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCmdChip(String label, String code, BuildContext ctx, TextEditingController controller) {
    return ActionChip(
      label: Text(label, style: const TextStyle(fontSize: 10)),
      backgroundColor: AppColors.primaryNavy.withOpacity(0.12),
      onPressed: () {
        controller.text = code;
        Navigator.of(ctx).pop();
      },
    );
  }
}

class AutoCADCanvasPainter extends CustomPainter {
  final PdfCadDrawingEntity drawing;
  final CadDocumentModel cadDocument;
  final CadFeatureDocument? featureDoc;
  final bool isSmartMode;
  final bool showRoads;
  final bool showPlots;
  final bool showBuildings;
  final bool showSurveyPoints;
  final bool showContours;
  final bool showUtilities;
  final bool showDimensions;
  final bool showLabels;
  final CadCameraState cameraState;
  final List<DrawingAnnotationEntity> annotations;
  final List<Offset> tempPoints;
  final DrawingAnnotationEntity? selectedAnnotation;
  final Offset? crosshairPos;
  final SnapResult? activeSnapResult;
  final bool showCadGrid;
  final bool showOriginalPaperSheet;
  final CadVisualStyle visualStyle;
  final bool isDark;

  AutoCADCanvasPainter({
    required this.drawing,
    required this.cadDocument,
    this.featureDoc,
    this.isSmartMode = true,
    this.showRoads = true,
    this.showPlots = true,
    this.showBuildings = true,
    this.showSurveyPoints = true,
    this.showContours = true,
    this.showUtilities = true,
    this.showDimensions = true,
    this.showLabels = true,
    required this.cameraState,
    required this.annotations,
    required this.tempPoints,
    this.selectedAnnotation,
    this.crosshairPos,
    this.activeSnapResult,
    required this.showCadGrid,
    required this.showOriginalPaperSheet,
    required this.visualStyle,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final sheetWidth = size.width * 0.95;
    final sheetHeight = size.height * 0.90;
    final sheetRect = Rect.fromLTWH(
      (size.width - sheetWidth) / 2,
      (size.height - sheetHeight) / 2,
      sheetWidth,
      sheetHeight,
    );

    final bounds = CadCoordinateTransformer.calculateCenteredBounds(
      minBounds: cadDocument.minBounds,
      maxBounds: cadDocument.maxBounds,
      viewportRect: sheetRect,
    );

    Offset mapPointToScreen(Offset raw) {
      if (cameraState.scale != 1.0 || cameraState.translation != Offset.zero) {
        return cameraState.wcsToScreen(Vector3D(raw.dx, raw.dy, 0));
      }
      final double mappedX = bounds.offsetX + (raw.dx - cadDocument.minBounds.x) * bounds.scale;
      final double mappedY = bounds.offsetY + (cadDocument.maxBounds.y - raw.dy) * bounds.scale;
      return Offset(mappedX, mappedY);
    }

    // 1. Render Native CAD Document Entities from cadDocument.entities
    for (final entity in cadDocument.entities.values) {
      if (!entity.isVisible) continue;

      final layer = cadDocument.layers[entity.layerName];
      if (layer != null && !layer.isVisible) continue;

      final Color entityColor = entity.color.toFlutterColor(
        layerColor: layer?.color ?? const CadColor.aci(7),
        isBackgroundDark: !showOriginalPaperSheet,
      );

      final double lw = math.max(1.0, entity.lineWeight > 0 ? entity.lineWeight * cameraState.scale : 1.2);
      final paint = Paint()
        ..color = entityColor
        ..strokeWidth = lw
        ..style = PaintingStyle.stroke;

      final mapped = entity.points.map((p) => mapPointToScreen(Offset(p.x, p.y))).toList();

      switch (entity.type) {
        case CadEntityType.line:
          if (mapped.length >= 2) {
            _drawDashedOrSolidLine(canvas, mapped[0], mapped[1], paint, entity.lineType);
          }
          break;

        case CadEntityType.lwpolyline:
        case CadEntityType.polyline:
          if (mapped.length >= 2) {
            final path = Path()..moveTo(mapped[0].dx, mapped[0].dy);
            for (int k = 1; k < mapped.length; k++) {
              if (k - 1 < entity.bulges.length && entity.bulges[k - 1] != 0.0) {
                _drawBulgeArc(path, mapped[k - 1], mapped[k], entity.bulges[k - 1]);
              } else {
                path.lineTo(mapped[k].dx, mapped[k].dy);
              }
            }
            canvas.drawPath(path, paint);
          }
          break;

        case CadEntityType.circle:
          if (mapped.isNotEmpty) {
            final double rPx = entity.radius * bounds.scale * cameraState.scale;
            canvas.drawCircle(mapped.first, math.max(1.0, rPx), paint);
          }
          break;

        case CadEntityType.arc:
          if (mapped.isNotEmpty) {
            final double rPx = entity.radius * bounds.scale * cameraState.scale;
            final rect = Rect.fromCircle(center: mapped.first, radius: math.max(1.0, rPx));
            final double startRad = -entity.startAngleRad;
            double sweepRad = -(entity.endAngleRad - entity.startAngleRad);
            if (sweepRad > 0) sweepRad -= 2 * math.pi;
            canvas.drawArc(rect, startRad, sweepRad, false, paint);
          }
          break;

        case CadEntityType.ellipse:
          if (mapped.isNotEmpty) {
            final double majorLen = math.sqrt(entity.majorAxis.x * entity.majorAxis.x + entity.majorAxis.y * entity.majorAxis.y) * bounds.scale * cameraState.scale;
            final double minorLen = majorLen * entity.axisRatio;
            final rotAngle = -math.atan2(entity.majorAxis.y, entity.majorAxis.x);

            canvas.save();
            canvas.translate(mapped.first.dx, mapped.first.dy);
            canvas.rotate(rotAngle);
            canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: math.max(2.0, majorLen * 2), height: math.max(2.0, minorLen * 2)), paint);
            canvas.restore();
          }
          break;

        case CadEntityType.spline:
          if (mapped.length >= 2) {
            final path = Path()..moveTo(mapped.first.dx, mapped.first.dy);
            for (int i = 1; i < mapped.length - 1; i += 2) {
              path.quadraticBezierTo(mapped[i].dx, mapped[i].dy, mapped[i + 1].dx, mapped[i + 1].dy);
            }
            if (mapped.length % 2 == 0) {
              path.lineTo(mapped.last.dx, mapped.last.dy);
            }
            canvas.drawPath(path, paint);
          }
          break;

        case CadEntityType.point:
          if (!showSurveyPoints) break;
          if (mapped.isNotEmpty) {
            final double ptR = (3.5 * cameraState.scale.clamp(0.5, 2.0)).clamp(2.0, 8.0);
            canvas.drawCircle(mapped.first, ptR * 0.6, Paint()..color = entityColor..style = PaintingStyle.fill);
            canvas.drawCircle(mapped.first, ptR, paint);
            canvas.drawLine(Offset(mapped.first.dx - ptR * 1.6, mapped.first.dy), Offset(mapped.first.dx + ptR * 1.6, mapped.first.dy), paint);
            canvas.drawLine(Offset(mapped.first.dx, mapped.first.dy - ptR * 1.6), Offset(mapped.first.dx, mapped.first.dy + ptR * 1.6), paint);
          }
          break;

        case CadEntityType.text:
        case CadEntityType.mtext:
          if (!showLabels) break;
          if (mapped.isNotEmpty && entity.textContent.isNotEmpty) {
            final double textHeightPx = math.max(8.0, entity.textHeight * bounds.scale * cameraState.scale);
            if (textHeightPx >= 3.0) {
              final textPainter = TextPainter(
                text: TextSpan(
                  text: entity.textContent,
                  style: TextStyle(
                    color: entityColor,
                    fontSize: textHeightPx.clamp(6.0, 48.0),
                    fontFamily: 'monospace',
                  ),
                ),
                textDirection: TextDirection.ltr,
              )..layout();

              canvas.save();
              canvas.translate(mapped.first.dx, mapped.first.dy);
              if (entity.rotationRad != 0.0) {
                canvas.rotate(-entity.rotationRad);
              }
              textPainter.paint(canvas, Offset.zero);
              canvas.restore();
            }
          }
          break;

        case CadEntityType.solid:
        case CadEntityType.hatch:
          if (mapped.length >= 3) {
            final path = Path()..moveTo(mapped[0].dx, mapped[0].dy);
            for (int k = 1; k < mapped.length; k++) {
              path.lineTo(mapped[k].dx, mapped[k].dy);
            }
            path.close();
            canvas.drawPath(path, Paint()..color = entityColor.withOpacity(0.2)..style = PaintingStyle.fill);
            canvas.drawPath(path, paint);
          }
          break;

        case CadEntityType.dimension:
          if (!showDimensions) break;
          if (mapped.length >= 2) {
            canvas.drawLine(mapped[0], mapped[1], paint);
            canvas.drawCircle(mapped[0], 2.0, Paint()..color = entityColor);
            canvas.drawCircle(mapped[1], 2.0, Paint()..color = entityColor);
            if (entity.textContent.isNotEmpty) {
              final mid = Offset((mapped[0].dx + mapped[1].dx) / 2, (mapped[0].dy + mapped[1].dy) / 2);
              final tp = TextPainter(
                text: TextSpan(text: entity.textContent, style: TextStyle(color: entityColor, fontSize: 10.0, fontFamily: 'monospace')),
                textDirection: TextDirection.ltr,
              )..layout();
              tp.paint(canvas, mid);
            }
          }
          break;

        default:
          if (mapped.length >= 2) {
            canvas.drawLine(mapped[0], mapped[1], paint);
          } else if (mapped.isNotEmpty) {
            final double r = (4.0 * cameraState.scale.clamp(0.5, 2.0)).clamp(3.0, 10.0);
            canvas.drawCircle(mapped.first, r, Paint()..color = entityColor.withOpacity(0.8)..style = PaintingStyle.fill);
            canvas.drawCircle(mapped.first, r * 1.5, paint);
          }
          break;
      }
    }

    // Intelligent View Mode: Draw non-destructive category overlays over detected features
    if (isSmartMode && featureDoc != null) {
      for (final feat in featureDoc!.features.values) {
        if (!_isCategoryVisible(feat.category)) continue;

        final Color col = _getCategoryOverlayColor(feat.category);
        if (col == Colors.transparent) continue;

        if (feat.cornerCoordinates.length >= 3) {
          final pxPts = feat.cornerCoordinates.map((v) => mapPointToScreen(Offset(v.x, v.y))).toList();
          final path = Path()..moveTo(pxPts.first.dx, pxPts.first.dy);
          for (int i = 1; i < pxPts.length; i++) {
            path.lineTo(pxPts[i].dx, pxPts[i].dy);
          }
          path.close();

          canvas.drawPath(path, Paint()..color = col.withOpacity(0.18)..style = PaintingStyle.fill);
          canvas.drawPath(path, Paint()..color = col..strokeWidth = 1.5..style = PaintingStyle.stroke);
        } else if (feat.cornerCoordinates.length == 2) {
          final p1 = mapPointToScreen(Offset(feat.cornerCoordinates.first.x, feat.cornerCoordinates.first.y));
          final p2 = mapPointToScreen(Offset(feat.cornerCoordinates.last.x, feat.cornerCoordinates.last.y));
          canvas.drawLine(p1, p2, Paint()..color = col..strokeWidth = 2.0..style = PaintingStyle.stroke);
        } else if (feat.category == CadFeatureCategory.surveyPoint && feat.easting != null && feat.northing != null) {
          final pt = mapPointToScreen(Offset(feat.easting!, feat.northing!));
          final double ringR = (7.0 * cameraState.scale.clamp(0.6, 1.8)).clamp(4.0, 12.0);
          canvas.drawCircle(pt, ringR * 0.5, Paint()..color = col..style = PaintingStyle.fill);
          canvas.drawCircle(pt, ringR, Paint()..color = col..style = PaintingStyle.stroke..strokeWidth = 1.8);
          canvas.drawLine(Offset(pt.dx - ringR * 1.5, pt.dy), Offset(pt.dx + ringR * 1.5, pt.dy), Paint()..color = col..strokeWidth = 1.2);
          canvas.drawLine(Offset(pt.dx, pt.dy - ringR * 1.5), Offset(pt.dx, pt.dy + ringR * 1.5), Paint()..color = col..strokeWidth = 1.2);
        }
      }
    }

    // OSNAP Visual Marker
    if (activeSnapResult != null) {
      final snapPos = activeSnapResult!.screenPosition;
      final snapPaint = Paint()
        ..color = const Color(0xFF00FF88)
        ..strokeWidth = 2.0
        ..style = PaintingStyle.stroke;

      switch (activeSnapResult!.mode) {
        case SnapMode.endpoint:
          canvas.drawRect(Rect.fromCenter(center: snapPos, width: 12, height: 12), snapPaint);
          break;
        case SnapMode.midpoint:
          final triPath = Path()
            ..moveTo(snapPos.dx, snapPos.dy - 7)
            ..lineTo(snapPos.dx - 6, snapPos.dy + 5)
            ..lineTo(snapPos.dx + 6, snapPos.dy + 5)
            ..close();
          canvas.drawPath(triPath, snapPaint);
          break;
        case SnapMode.center:
          canvas.drawCircle(snapPos, 7, snapPaint);
          break;
        case SnapMode.intersection:
          canvas.drawLine(Offset(snapPos.dx - 6, snapPos.dy - 6), Offset(snapPos.dx + 6, snapPos.dy + 6), snapPaint);
          canvas.drawLine(Offset(snapPos.dx + 6, snapPos.dy - 6), Offset(snapPos.dx - 6, snapPos.dy + 6), snapPaint);
          break;
        default:
          canvas.drawCircle(snapPos, 5, snapPaint);
      }
    }

    // Crosshair Cursor Lines
    if (crosshairPos != null) {
      final crosshairPaint = Paint()
        ..color = showOriginalPaperSheet
            ? AppColors.primaryNavy.withOpacity(0.65)
            : Colors.white70
        ..strokeWidth = 1.0;

      canvas.drawLine(Offset(sheetRect.left, crosshairPos!.dy), Offset(sheetRect.right, crosshairPos!.dy), crosshairPaint);
      canvas.drawLine(Offset(crosshairPos!.dx, sheetRect.top), Offset(crosshairPos!.dx, sheetRect.bottom), crosshairPaint);
      canvas.drawRect(Rect.fromCenter(center: crosshairPos!, width: 8, height: 8), Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 1.2);
    }
  }

  bool _isCategoryVisible(CadFeatureCategory cat) {
    switch (cat) {
      case CadFeatureCategory.road:
      case CadFeatureCategory.roadCenterline:
      case CadFeatureCategory.roadBoundary:
        return showRoads;
      case CadFeatureCategory.landPlot:
      case CadFeatureCategory.plotBoundary:
        return showPlots;
      case CadFeatureCategory.building:
        return showBuildings;
      case CadFeatureCategory.surveyPoint:
      case CadFeatureCategory.controlPoint:
        return showSurveyPoints;
      case CadFeatureCategory.contour:
        return showContours;
      case CadFeatureCategory.utilityWater:
      case CadFeatureCategory.utilityElectric:
        return showUtilities;
      case CadFeatureCategory.dimension:
        return showDimensions;
      case CadFeatureCategory.textLabel:
        return showLabels;
      default:
        return true;
    }
  }

  Color _getCategoryOverlayColor(CadFeatureCategory cat) {
    switch (cat) {
      case CadFeatureCategory.road:
      case CadFeatureCategory.roadCenterline:
      case CadFeatureCategory.roadBoundary:
        return const Color(0xFFFF9800);
      case CadFeatureCategory.landPlot:
      case CadFeatureCategory.plotBoundary:
        return const Color(0xFF00FF88);
      case CadFeatureCategory.building:
        return const Color(0xFFFF5252);
      case CadFeatureCategory.surveyPoint:
      case CadFeatureCategory.controlPoint:
        return const Color(0xFF00E5FF);
      case CadFeatureCategory.utilityWater:
      case CadFeatureCategory.utilityElectric:
        return const Color(0xFFE040FB);
      case CadFeatureCategory.contour:
        return const Color(0xFFFFD166);
      default:
        return Colors.transparent;
    }
  }

  void _drawBulgeArc(Path path, Offset p1, Offset p2, double bulge) {
    if (bulge.abs() < 1e-4) {
      path.lineTo(p2.dx, p2.dy);
      return;
    }
    final double dx = p2.dx - p1.dx;
    final double dy = p2.dy - p1.dy;
    final double chord = math.sqrt(dx * dx + dy * dy);
    if (chord < 1e-4) {
      path.lineTo(p2.dx, p2.dy);
      return;
    }

    final double sagitta = (bulge * chord) / 2.0;
    final double midX = (p1.dx + p2.dx) / 2.0;
    final double midY = (p1.dy + p2.dy) / 2.0;

    final double nx = -dy / chord;
    final double ny = dx / chord;

    final double ctrlX = midX + nx * sagitta * 2;
    final double ctrlY = midY + ny * sagitta * 2;

    path.quadraticBezierTo(ctrlX, ctrlY, p2.dx, p2.dy);
  }

  void _drawDashedOrSolidLine(Canvas canvas, Offset p1, Offset p2, Paint paint, String lineType) {
    final String ltUpper = lineType.toUpperCase();
    if (ltUpper.contains('DASH') || ltUpper.contains('HIDDEN') || ltUpper.contains('CENTER')) {
      final double dx = p2.dx - p1.dx;
      final double dy = p2.dy - p1.dy;
      final double dist = math.sqrt(dx * dx + dy * dy);
      if (dist < 10) {
        canvas.drawLine(p1, p2, paint);
        return;
      }
      const double dashLen = 8.0;
      const double gapLen = 4.0;
      double curr = 0.0;
      bool draw = true;

      while (curr < dist) {
        final double step = draw ? dashLen : gapLen;
        final double next = math.min(dist, curr + step);
        if (draw) {
          final start = Offset(p1.dx + (dx * curr / dist), p1.dy + (dy * curr / dist));
          final end = Offset(p1.dx + (dx * next / dist), p1.dy + (dy * next / dist));
          canvas.drawLine(start, end, paint);
        }
        curr = next;
        draw = !draw;
      }
    } else {
      canvas.drawLine(p1, p2, paint);
    }
  }

  @override
  bool shouldRepaint(covariant AutoCADCanvasPainter oldDelegate) => true;
}
