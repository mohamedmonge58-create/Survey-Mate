import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../../features/categories/domain/entities/tool_entity.dart';

class SurveyDiagramPainter extends CustomPainter {
  final DiagramType diagramType;
  final Map<String, double> values;
  final bool isDarkMode;

  SurveyDiagramPainter({
    required this.diagramType,
    required this.values,
    this.isDarkMode = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final backgroundPaint = Paint()
      ..color = isDarkMode ? AppColors.darkCardNavy : AppColors.whiteCard;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Offset.zero & size,
        const Radius.circular(12),
      ),
      backgroundPaint,
    );

    _drawGridBackground(canvas, size);

    switch (diagramType) {
      case DiagramType.elevationProfile:
        _drawElevationProfile(canvas, size);
        break;
      case DiagramType.triangleGeometry:
        _drawTriangleGeometry(canvas, size);
        break;
      case DiagramType.traverseGrid:
        _drawTraverseGrid(canvas, size);
        break;
      case DiagramType.roadProfile:
        _drawRoadProfile(canvas, size);
        break;
      case DiagramType.earthworkSection:
        _drawEarthworkSection(canvas, size);
        break;
      case DiagramType.none:
        _drawDefaultDiagram(canvas, size);
        break;
    }
  }

  void _drawGridBackground(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = isDarkMode
          ? AppColors.gridLineDark.withOpacity(0.6)
          : AppColors.gridLineLight.withOpacity(0.8)
      ..strokeWidth = 1.0;

    const step = 24.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
  }

  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Paint paint,
      {double dashLength = 6, double dashGap = 4}) {
    final dx = p2.dx - p1.dx;
    final dy = p2.dy - p1.dy;
    final totalDist = math.sqrt(dx * dx + dy * dy);
    if (totalDist == 0) return;

    final unitX = dx / totalDist;
    final unitY = dy / totalDist;

    double currentDist = 0;
    while (currentDist < totalDist) {
      final start =
          Offset(p1.dx + unitX * currentDist, p1.dy + unitY * currentDist);
      final drawLength = math.min(dashLength, totalDist - currentDist);
      final end =
          Offset(start.dx + unitX * drawLength, start.dy + unitY * drawLength);
      canvas.drawLine(start, end, paint);
      currentDist += dashLength + dashGap;
    }
  }

  void _drawElevationProfile(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = AppColors.primaryNavy
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;

    final textPainter = TextPainter(textDirection: TextDirection.rtl);

    // Ground line
    final path = Path();
    path.moveTo(20, size.height - 40);
    path.quadraticBezierTo(
      size.width * 0.4,
      size.height - 70,
      size.width * 0.7,
      size.height - 50,
    );
    path.lineTo(size.width - 20, size.height - 90);
    canvas.drawPath(path, linePaint);

    // Level instrument stand
    final instX = size.width * 0.45;
    final instY = size.height - 65;

    // Tripod
    final tripodPaint = Paint()
      ..color = AppColors.secondaryText
      ..strokeWidth = 2.0;
    canvas.drawLine(
        Offset(instX, instY - 25), Offset(instX - 18, instY + 25), tripodPaint);
    canvas.drawLine(
        Offset(instX, instY - 25), Offset(instX + 18, instY + 25), tripodPaint);
    canvas.drawLine(
        Offset(instX, instY - 25), Offset(instX, instY + 25), tripodPaint);

    // Instrument head
    final headPaint = Paint()..color = AppColors.goldAccent;
    canvas.drawRect(Rect.fromLTWH(instX - 15, instY - 32, 30, 10), headPaint);

    // Line of sight (horizontal collimation line)
    final sightPaint = Paint()
      ..color = AppColors.error
      ..strokeWidth = 1.5;
    _drawDashedLine(canvas, Offset(30, instY - 27),
        Offset(size.width - 30, instY - 27), sightPaint);

    // Staff at B.M (Backsight)
    canvas.drawRect(
        Rect.fromLTWH(30, instY - 60, 8, 70), Paint()..color = Colors.blueGrey);
    // Staff at F.S (Foresight)
    canvas.drawRect(Rect.fromLTWH(size.width - 38, instY - 75, 8, 70),
        Paint()..color = Colors.blueGrey);

    // Annotations
    _drawText(canvas, 'B.S (خلفية)', Offset(30, instY - 78), textPainter,
        isGold: true);
    _drawText(canvas, 'F.S (أمامية)', Offset(size.width - 80, instY - 93),
        textPainter,
        isGold: true);
    _drawText(canvas, 'خط النظر (Collimation)', Offset(instX - 45, instY - 45),
        textPainter);
    _drawText(
        canvas, 'منسوب سطح الميزان (H.I)', Offset(instX - 50, 15), textPainter,
        isGold: true, fontSize: 13);
  }

  void _drawTriangleGeometry(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = AppColors.primaryNavy
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;

    final fillPaint = Paint()
      ..color = AppColors.goldAccent.withOpacity(0.15)
      ..style = PaintingStyle.fill;

    final p1 = Offset(size.width * 0.2, size.height - 35);
    final p2 = Offset(size.width * 0.8, size.height - 35);
    final p3 = Offset(size.width * 0.5, 35);

    final path = Path()
      ..moveTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy)
      ..lineTo(p3.dx, p3.dy)
      ..close();

    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, strokePaint);

    // Vertex points
    final pointPaint = Paint()..color = AppColors.goldAccent;
    canvas.drawCircle(p1, 5, pointPaint);
    canvas.drawCircle(p2, 5, pointPaint);
    canvas.drawCircle(p3, 5, pointPaint);

    final textPainter = TextPainter(textDirection: TextDirection.rtl);

    // Labels
    _drawText(canvas, 'A', p1 + const Offset(-15, 5), textPainter,
        isGold: true);
    _drawText(canvas, 'B', p2 + const Offset(10, 5), textPainter, isGold: true);
    _drawText(canvas, 'C', p3 + const Offset(-5, -20), textPainter,
        isGold: true);

    final sideA = values['side_a'] ?? 30.0;
    final sideB = values['side_b'] ?? 40.0;
    final sideC = values['side_c'] ?? 50.0;

    _drawText(canvas, 'c = ${sideC.toStringAsFixed(1)}م',
        Offset(size.width * 0.45, size.height - 25), textPainter);
    _drawText(canvas, 'b = ${sideB.toStringAsFixed(1)}م',
        Offset(size.width * 0.25, size.height * 0.4), textPainter);
    _drawText(canvas, 'a = ${sideA.toStringAsFixed(1)}م',
        Offset(size.width * 0.65, size.height * 0.4), textPainter);
  }

  void _drawTraverseGrid(Canvas canvas, Size size) {
    final axisPaint = Paint()
      ..color = AppColors.secondaryText
      ..strokeWidth = 1.5;

    final textPainter = TextPainter(textDirection: TextDirection.rtl);

    // Axes
    final origin = Offset(45, size.height - 35);
    canvas.drawLine(
        origin, Offset(size.width - 25, size.height - 35), axisPaint);
    canvas.drawLine(origin, const Offset(45, 20), axisPaint);

    _drawText(canvas, 'E (الشرقيات)', Offset(size.width - 75, size.height - 30),
        textPainter,
        fontSize: 11);
    _drawText(canvas, 'N (الشماليات)', const Offset(10, 10), textPainter,
        fontSize: 11);

    // Vector line
    final p1 = Offset(origin.dx + 30, origin.dy - 35);
    final p2 = Offset(origin.dx + 150, origin.dy - 120);

    final linePaint = Paint()
      ..color = AppColors.goldAccent
      ..strokeWidth = 3.0;
    canvas.drawLine(p1, p2, linePaint);

    // Points
    final ptPaint = Paint()..color = AppColors.primaryNavy;
    canvas.drawCircle(p1, 5, ptPaint);
    canvas.drawCircle(p2, 5, ptPaint);

    _drawText(canvas, 'P1 (E1, N1)', p1 + const Offset(-10, 8), textPainter,
        fontSize: 11);
    _drawText(canvas, 'P2 (E2, N2)', p2 + const Offset(-10, -20), textPainter,
        isGold: true, fontSize: 11);

    // Bearing arc
    final arcRect = Rect.fromCircle(center: p1, radius: 25);
    canvas.drawArc(
        arcRect,
        -math.pi / 2,
        math.pi / 4,
        false,
        Paint()
          ..color = AppColors.error
          ..strokeWidth = 1.5
          ..style = PaintingStyle.stroke);
    _drawText(canvas, 'Az', p1 + const Offset(10, -30), textPainter,
        isGold: true, fontSize: 11);
  }

  void _drawRoadProfile(Canvas canvas, Size size) {
    final roadPaint = Paint()
      ..color = AppColors.primaryNavy
      ..strokeWidth = 4.0
      ..style = PaintingStyle.stroke;

    final centerLinePaint = Paint()
      ..color = AppColors.goldAccent
      ..strokeWidth = 2.0;

    final path = Path();
    path.moveTo(25, size.height - 40);
    path.lineTo(size.width * 0.35, size.height - 80);
    path.quadraticBezierTo(
      size.width * 0.6,
      size.height - 110,
      size.width - 25,
      size.height - 50,
    );

    canvas.drawPath(path, roadPaint);
    _drawDashedLine(canvas, Offset(25, size.height - 40),
        Offset(size.width - 25, size.height - 50), centerLinePaint);

    final textPainter = TextPainter(textDirection: TextDirection.rtl);

    _drawText(canvas, 'محطة البداية (Station 0+00)',
        Offset(25, size.height - 30), textPainter,
        fontSize: 11);
    _drawText(canvas, 'المنحنى الرأسي/الأفقي (Curve)',
        Offset(size.width * 0.4, 25), textPainter,
        isGold: true, fontSize: 12);
    _drawText(canvas, 'خط سنتر الطريق (Centerline)',
        Offset(size.width * 0.45, size.height - 35), textPainter,
        fontSize: 11);
  }

  void _drawEarthworkSection(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = AppColors.primaryNavy
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    // Natural Ground
    final groundPath = Path();
    groundPath.moveTo(20, size.height * 0.6);
    groundPath.lineTo(size.width * 0.4, size.height * 0.35);
    groundPath.lineTo(size.width - 20, size.height * 0.7);

    // Design Grade
    final designPath = Path();
    designPath.moveTo(20, size.height * 0.5);
    designPath.lineTo(size.width * 0.5, size.height * 0.5);
    designPath.lineTo(size.width - 20, size.height * 0.5);

    canvas.drawPath(groundPath, strokePaint);
    canvas.drawPath(
        designPath,
        Paint()
          ..color = AppColors.goldAccent
          ..strokeWidth = 3.0
          ..style = PaintingStyle.stroke);

    final textPainter = TextPainter(textDirection: TextDirection.rtl);

    _drawText(canvas, 'منطقة حفر (Cut Area)',
        Offset(size.width * 0.3, size.height * 0.25), textPainter,
        isGold: true, fontSize: 12);
    _drawText(canvas, 'منطقة ردم (Fill Area)',
        Offset(size.width * 0.65, size.height * 0.65), textPainter,
        fontSize: 12);
    _drawText(canvas, 'الأرض الطبيعية (N.G.L)', Offset(20, size.height - 25),
        textPainter,
        fontSize: 11);
    _drawText(canvas, 'منسوب التصميم (Design)',
        Offset(size.width - 120, size.height - 25), textPainter,
        isGold: true, fontSize: 11);
  }

  void _drawDefaultDiagram(Canvas canvas, Size size) {
    final textPainter = TextPainter(textDirection: TextDirection.rtl);
    _drawText(
      canvas,
      'مخطط توضيحي للمسألة المساحية',
      Offset(size.width * 0.3, size.height * 0.45),
      textPainter,
      isGold: true,
      fontSize: 14,
    );
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset position,
    TextPainter textPainter, {
    bool isGold = false,
    double fontSize = 12,
  }) {
    textPainter.text = TextSpan(
      text: text,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.bold,
        color: isGold
            ? AppColors.goldAccent
            : (isDarkMode ? AppColors.darkPrimaryText : AppColors.primaryText),
      ),
    );
    textPainter.layout();
    textPainter.paint(canvas, position);
  }

  @override
  bool shouldRepaint(covariant SurveyDiagramPainter oldDelegate) {
    return oldDelegate.diagramType != diagramType ||
        oldDelegate.values != values ||
        oldDelegate.isDarkMode != isDarkMode;
  }
}
