import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../domain/entities/pdf_cad_drawing_entity.dart';
import '../../domain/models/cad_color_resolver.dart';
import '../../domain/models/cad_document_model.dart';
import '../../domain/models/cad_entity_model.dart';

class MapProjectionScreen extends StatefulWidget {
  final PdfCadDrawingEntity drawing;
  final CadDocumentModel? cadDocument;

  const MapProjectionScreen({
    super.key,
    required this.drawing,
    this.cadDocument,
  });

  @override
  State<MapProjectionScreen> createState() => _MapProjectionScreenState();
}

class _MapProjectionScreenState extends State<MapProjectionScreen> {
  double _cadOpacity = 0.85; // CAD Drawing Opacity (10% to 100%)
  bool _showSatelliteMap = true;
  bool _showCadPoints = true;
  bool _showCadLines = true;
  final bool _showGpsLocation = true;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cadDoc = widget.cadDocument;

    return Scaffold(
      appBar: CustomAppBar(
        title: 'AutoCAD Map Projection & GIS Overlay',
        subtitle: 'إسقاط اللوحة المساحية وتراكبها فوق صور الأقمار الصناعية الخرائطية',
        actions: [
          IconButton(
            icon: Icon(
              _showSatelliteMap ? Icons.satellite_alt_rounded : Icons.map_rounded,
              color: AppColors.goldAccent,
            ),
            tooltip: _showSatelliteMap ? 'خريطة أقمار صناعية' : 'خريطة متجهة',
            onPressed: () {
              setState(() {
                _showSatelliteMap = !_showSatelliteMap;
              });
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // Top Layer Control Chip Bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: isDark ? AppColors.darkCardNavy : AppColors.whiteCard,
                child: Row(
                  children: [
                    const Icon(Icons.layers_rounded, color: AppColors.goldDark, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${widget.drawing.fileName} • ${cadDoc?.totalEntityCount ?? widget.drawing.extractedElements.length} عناصر CAD مسقطة',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        _showCadPoints ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                        color: _showCadPoints ? AppColors.goldAccent : Colors.grey,
                        size: 20,
                      ),
                      tooltip: 'إظهار/إخفاء النقاط',
                      onPressed: () => setState(() => _showCadPoints = !_showCadPoints),
                    ),
                    IconButton(
                      icon: Icon(
                        _showCadLines ? Icons.timeline_rounded : Icons.timeline_outlined,
                        color: _showCadLines ? AppColors.electricBlue : Colors.grey,
                        size: 20,
                      ),
                      tooltip: 'إظهار/إخفاء الخطوط',
                      onPressed: () => setState(() => _showCadLines = !_showCadLines),
                    ),
                  ],
                ),
              ),

              // Interactive GIS Satellite Map & CAD Overlay Viewport Area
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Container(
                        color: _showSatelliteMap
                            ? const Color(0xFF0F172A)
                            : (isDark ? const Color(0xFF0B132B) : const Color(0xFFF1F5F9)),
                        child: CustomPaint(
                          painter: GisMapPainter(
                            drawing: widget.drawing,
                            cadDocument: cadDoc,
                            cadOpacity: _cadOpacity,
                            showSatelliteMap: _showSatelliteMap,
                            showCadPoints: _showCadPoints,
                            showCadLines: _showCadLines,
                            showGpsLocation: _showGpsLocation,
                            isDark: isDark,
                          ),
                        ),
                      ),
                    ),

                    // Opacity Slider Controls Overlay
                    Positioned(
                      top: 14,
                      right: 14,
                      child: AppCard(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'شفافية اللوحة (Opacity): ${(_cadOpacity * 100).toInt()}%',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                            SizedBox(
                              width: 140,
                              height: 30,
                              child: Slider(
                                value: _cadOpacity,
                                min: 0.1,
                                max: 1.0,
                                activeColor: AppColors.goldAccent,
                                onChanged: (val) => setState(() => _cadOpacity = val),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class GisMapPainter extends CustomPainter {
  final PdfCadDrawingEntity drawing;
  final CadDocumentModel? cadDocument;
  final double cadOpacity;
  final bool showSatelliteMap;
  final bool showCadPoints;
  final bool showCadLines;
  final bool showGpsLocation;
  final bool isDark;

  GisMapPainter({
    required this.drawing,
    this.cadDocument,
    required this.cadOpacity,
    required this.showSatelliteMap,
    required this.showCadPoints,
    required this.showCadLines,
    required this.showGpsLocation,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Render Map Grid Lines
    final gridPaint = Paint()
      ..color = showSatelliteMap
          ? const Color(0xFF1E293B)
          : (isDark ? const Color(0xFF162D4A) : const Color(0xFFE2E8F0))
      ..strokeWidth = 1.0;

    for (double x = 0; x < size.width; x += 50) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += 50) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final cadDoc = cadDocument;
    if (cadDoc != null && cadDoc.entities.isNotEmpty) {
      final double rangeX = (cadDoc.maxBounds.x - cadDoc.minBounds.x).abs() < 1e-6
          ? 1.0
          : (cadDoc.maxBounds.x - cadDoc.minBounds.x);
      final double rangeY = (cadDoc.maxBounds.y - cadDoc.minBounds.y).abs() < 1e-6
          ? 1.0
          : (cadDoc.maxBounds.y - cadDoc.minBounds.y);

      final double scaleX = (size.width - 80) / rangeX;
      final double scaleY = (size.height - 120) / rangeY;
      final double scale = math.min(scaleX, scaleY);

      Offset mapToGis(Vector3D pt) {
        final px = 40.0 + (pt.x - cadDoc.minBounds.x) * scale;
        final py = (size.height - 60.0) - (pt.y - cadDoc.minBounds.y) * scale;
        return Offset(px, py);
      }

      for (final entity in cadDoc.entities.values) {
        if (!entity.isVisible) continue;

        final layer = cadDoc.layers[entity.layerName];
        if (layer != null && !layer.isVisible) continue;

        final Color col = entity.color.toFlutterColor(
          layerColor: layer?.color ?? const CadColor.aci(7),
          isBackgroundDark: true,
        ).withOpacity(cadOpacity);

        final paint = Paint()
          ..color = col
          ..strokeWidth = 1.5
          ..style = PaintingStyle.stroke;

        final mapped = entity.points.map(mapToGis).toList();

        if (showCadLines && (entity.type == CadEntityType.line || entity.type == CadEntityType.lwpolyline) && mapped.length >= 2) {
          final path = Path();
          path.moveTo(mapped.first.dx, mapped.first.dy);
          for (int i = 1; i < mapped.length; i++) {
            path.lineTo(mapped[i].dx, mapped[i].dy);
          }
          canvas.drawPath(path, paint);
        } else if (showCadPoints && mapped.isNotEmpty) {
          canvas.drawCircle(mapped.first, 4, Paint()..color = col);
        }
      }
    } else {
      // Draw extracted elements fallback
      final cadLinePaint = Paint()
        ..color = AppColors.electricBlue.withOpacity(cadOpacity)
        ..strokeWidth = 2.0
        ..style = PaintingStyle.stroke;

      final cadPointPaint = Paint()
        ..color = AppColors.goldAccent.withOpacity(cadOpacity)
        ..style = PaintingStyle.fill;

      final List<Offset> polylineOffsets = [];

      for (final el in drawing.extractedElements) {
        final double e = el.easting ?? 500120.500;
        final double n = el.northing ?? 2700150.800;

        final px = (e - 500000) * 0.8 + 200;
        final py = 300 - (n - 2700000) * 0.8;
        final center = Offset(
          px.clamp(40, size.width - 40),
          py.clamp(40, size.height - 120),
        );

        polylineOffsets.add(center);

        if (showCadPoints) {
          canvas.drawCircle(center, 6, cadPointPaint);
        }
      }

      if (showCadLines && polylineOffsets.length > 1) {
        final path = Path();
        path.moveTo(polylineOffsets.first.dx, polylineOffsets.first.dy);
        for (int i = 1; i < polylineOffsets.length; i++) {
          path.lineTo(polylineOffsets[i].dx, polylineOffsets[i].dy);
        }
        canvas.drawPath(path, cadLinePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant GisMapPainter oldDelegate) => true;
}
