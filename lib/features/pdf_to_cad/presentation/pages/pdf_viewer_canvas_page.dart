import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../domain/entities/pdf_cad_drawing_entity.dart';

class PdfViewerCanvasPage extends StatefulWidget {
  final PdfCadDrawingEntity drawing;

  const PdfViewerCanvasPage({super.key, required this.drawing});

  @override
  State<PdfViewerCanvasPage> createState() => _PdfViewerCanvasPageState();
}

class _PdfViewerCanvasPageState extends State<PdfViewerCanvasPage> {
  final TransformationController _transformationController =
      TransformationController();
  int _currentPage = 1;
  Offset? _selectedPoint;
  Offset? _rulerStart;
  Offset? _rulerEnd;
  bool _isRulerMode = false;

  void _resetZoom() {
    setState(() {
      _transformationController.value = Matrix4.identity();
      _selectedPoint = null;
      _rulerStart = null;
      _rulerEnd = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: CustomAppBar(
        title: 'عرض وتكبير لوحة PDF',
        subtitle:
            '${widget.drawing.fileName} • صفحة $_currentPage من ${widget.drawing.pageCount}',
        actions: [
          IconButton(
            icon: Icon(
              _isRulerMode
                  ? Icons.straighten_rounded
                  : Icons.straighten_outlined,
              color: _isRulerMode ? AppColors.goldAccent : Colors.white,
            ),
            tooltip: 'أداة القياس السريع (Ruler)',
            onPressed: () {
              setState(() {
                _isRulerMode = !_isRulerMode;
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    _isRulerMode
                        ? 'تنسيق قياس المسافات مفضل: انقر على النقطتين لحساب المسافة باللوحة.'
                        : 'تم إيقاف مسطرة القياس السريع.',
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.center_focus_strong_rounded,
                color: AppColors.goldAccent),
            tooltip: 'إعادة التكبير',
            onPressed: _resetZoom,
          ),
        ],
      ),
      body: Column(
        children: [
          // Toolbar header info
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: isDark ? AppColors.darkCardNavy : AppColors.primaryNavy,
            child: Row(
              children: [
                const Icon(Icons.layers_rounded,
                    color: AppColors.goldAccent, size: 18),
                const SizedBox(width: 8),
                const Text(
                  'Vector PDF Overlay • 3D Canvas View',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_right_rounded,
                          color: Colors.white),
                      onPressed: _currentPage > 1
                          ? () => setState(() => _currentPage--)
                          : null,
                    ),
                    Text(
                      '$_currentPage / ${widget.drawing.pageCount}',
                      style: const TextStyle(
                          color: AppColors.goldAccent,
                          fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_left_rounded,
                          color: Colors.white),
                      onPressed: _currentPage < widget.drawing.pageCount
                          ? () => setState(() => _currentPage++)
                          : null,
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Interactive Canvas
          Expanded(
            child: Container(
              color:
                  isDark ? AppColors.darkBackground : const Color(0xFFE5E7EB),
              child: InteractiveViewer(
                transformationController: _transformationController,
                minScale: 0.5,
                maxScale: 6.0,
                child: GestureDetector(
                  onTapDown: (details) {
                    final tapPos = details.localPosition;
                    setState(() {
                      if (_isRulerMode) {
                        if (_rulerStart == null) {
                          _rulerStart = tapPos;
                          _rulerEnd = null;
                        } else {
                          _rulerEnd = tapPos;
                        }
                      } else {
                        _selectedPoint = tapPos;
                      }
                    });
                  },
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: PdfDrawingPainter(
                      drawing: widget.drawing,
                      selectedPoint: _selectedPoint,
                      rulerStart: _rulerStart,
                      rulerEnd: _rulerEnd,
                      isDark: isDark,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PdfDrawingPainter extends CustomPainter {
  final PdfCadDrawingEntity drawing;
  final Offset? selectedPoint;
  final Offset? rulerStart;
  final Offset? rulerEnd;
  final bool isDark;

  PdfDrawingPainter({
    required this.drawing,
    this.selectedPoint,
    this.rulerStart,
    this.rulerEnd,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Draw Simulated PDF Sheet Surface
    final sheetWidth = size.width * 0.9;
    final sheetHeight = size.height * 0.85;
    final sheetRect = Rect.fromLTWH(
      (size.width - sheetWidth) / 2,
      (size.height - sheetHeight) / 2,
      sheetWidth,
      sheetHeight,
    );

    final sheetPaint = Paint()
      ..color = isDark ? const Color(0xFF132238) : Colors.white
      ..style = PaintingStyle.fill;

    final sheetBorder = Paint()
      ..color = AppColors.goldAccent.withOpacity(0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    canvas.drawRect(sheetRect, sheetPaint);
    canvas.drawRect(sheetRect, sheetBorder);

    // 2. Draw Vector Overlay Elements (Points, Lines, Polygons)
    final linePaint = Paint()
      ..color = AppColors.electricBlue
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    final polyPaint = Paint()
      ..color = AppColors.accentGreen.withOpacity(0.2)
      ..style = PaintingStyle.fill;

    final pointPaint = Paint()
      ..color = AppColors.goldAccent
      ..style = PaintingStyle.fill;

    for (final element in drawing.extractedElements) {
      if (element.points.length >= 2) {
        final path = Path();
        final first = element.points.first;
        path.moveTo(sheetRect.left + first.dx, sheetRect.top + first.dy);

        for (int i = 1; i < element.points.length; i++) {
          final pt = element.points[i];
          path.lineTo(sheetRect.left + pt.dx, sheetRect.top + pt.dy);
        }

        if (element.type == PdfVectorType.polygon) {
          path.close();
          canvas.drawPath(path, polyPaint);
        }
        canvas.drawPath(path, linePaint);
      }

      for (final pt in element.points) {
        final center = Offset(sheetRect.left + pt.dx, sheetRect.top + pt.dy);
        canvas.drawCircle(center, 4.5, pointPaint);

        // Draw label text
        final textSpan = TextSpan(
          text: element.label,
          style: TextStyle(
            color: isDark ? Colors.white70 : AppColors.primaryNavy,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        );
        final tp = TextPainter(
          text: textSpan,
          textDirection: TextDirection.rtl,
        );
        tp.layout();
        tp.paint(canvas, Offset(center.dx + 6, center.dy - 6));
      }
    }

    // 3. Draw Selected Point Marker if picked
    if (selectedPoint != null) {
      final markPaint = Paint()
        ..color = AppColors.error
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;

      canvas.drawCircle(selectedPoint!, 10, markPaint);
      canvas.drawLine(
        Offset(selectedPoint!.dx - 14, selectedPoint!.dy),
        Offset(selectedPoint!.dx + 14, selectedPoint!.dy),
        markPaint,
      );
      canvas.drawLine(
        Offset(selectedPoint!.dx, selectedPoint!.dy - 14),
        Offset(selectedPoint!.dx, selectedPoint!.dy + 14),
        markPaint,
      );
    }

    // 4. Draw Ruler Line & Calculated Distance
    if (rulerStart != null && rulerEnd != null) {
      final rulerPaint = Paint()
        ..color = AppColors.goldAccent
        ..strokeWidth = 2.5;

      canvas.drawLine(rulerStart!, rulerEnd!, rulerPaint);
      canvas.drawCircle(rulerStart!, 5, rulerPaint);
      canvas.drawCircle(rulerEnd!, 5, rulerPaint);

      final distPx = (rulerEnd! - rulerStart!).distance;
      final textSpan = TextSpan(
        text: 'المسافة باللوحة: ${distPx.toStringAsFixed(1)} px',
        style: const TextStyle(
          color: AppColors.goldAccent,
          backgroundColor: Colors.black87,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      );
      final tp = TextPainter(text: textSpan, textDirection: TextDirection.rtl);
      tp.layout();
      tp.paint(
          canvas,
          Offset((rulerStart!.dx + rulerEnd!.dx) / 2,
              (rulerStart!.dy + rulerEnd!.dy) / 2 - 14));
    }
  }

  @override
  bool shouldRepaint(covariant PdfDrawingPainter oldDelegate) {
    return oldDelegate.selectedPoint != selectedPoint ||
        oldDelegate.rulerStart != rulerStart ||
        oldDelegate.rulerEnd != rulerEnd ||
        oldDelegate.isDark != isDark;
  }
}
