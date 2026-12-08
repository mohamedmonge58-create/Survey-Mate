import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../models/diagram_data.dart';

class DynamicSurveyDiagramPainter extends CustomPainter {
  final DiagramData data;
  final bool isDarkMode;
  final double padding;

  DynamicSurveyDiagramPainter({
    required this.data,
    this.isDarkMode = false,
    this.padding = 32.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Background Fill
    final backgroundPaint = Paint()
      ..color = isDarkMode ? AppColors.darkCardNavy : AppColors.whiteCard;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)),
      backgroundPaint,
    );

    // 2. Grid Background
    _drawGridBackground(canvas, size);

    if (!data.isValid) {
      _drawInvalidBanner(canvas, size, data.invalidReason!);
      return;
    }

    // 3. Viewport Transformer
    final transformer = ViewportTransformer(
      bounds: data.bounds,
      size: size,
      padding: padding,
      preserveAspectRatio: data.preserveAspectRatio,
    );

    Offset transform(double x, double y) => transformer.transform(x, y);

    // 4. Draw Polygons
    for (var poly in data.polygons) {
      if (poly.vertices.isEmpty) continue;
      final path = Path();
      final p0 = transform(poly.vertices.first.x, poly.vertices.first.y);
      path.moveTo(p0.dx, p0.dy);
      for (int i = 1; i < poly.vertices.length; i++) {
        final pi = transform(poly.vertices[i].x, poly.vertices[i].y);
        path.lineTo(pi.dx, pi.dy);
      }
      path.close();

      canvas.drawPath(
          path,
          Paint()
            ..color = poly.fillColor
            ..style = PaintingStyle.fill);
      canvas.drawPath(
        path,
        Paint()
          ..color = poly.strokeColor
          ..strokeWidth = 2.0
          ..style = PaintingStyle.stroke,
      );
    }

    // 5. Draw Segments with Perpendicular Label Offset
    for (var seg in data.segments) {
      final s = transform(seg.start.x, seg.start.y);
      final e = transform(seg.end.x, seg.end.y);

      final paint = Paint()
        ..color = seg.color ??
            (isDarkMode ? AppColors.darkPrimaryText : AppColors.primaryNavy)
        ..strokeWidth = seg.strokeWidth
        ..style = PaintingStyle.stroke;

      if (seg.isDashed) {
        _drawDashedLine(canvas, s, e, paint);
      } else {
        canvas.drawLine(s, e, paint);
      }

      // Segment Label placed with Perpendicular Offset
      if (seg.label != null && seg.label!.isNotEmpty) {
        final dx = e.dx - s.dx;
        final dy = e.dy - s.dy;
        final len = math.sqrt(dx * dx + dy * dy);

        Offset mid = Offset((s.dx + e.dx) / 2, (s.dy + e.dy) / 2);
        if (len > 0) {
          // Perpendicular normal vector (-dy/len, dx/len)
          final nx = -dy / len;
          final ny = dx / len;
          mid += Offset(nx * 14, ny * 14);
        } else {
          mid += const Offset(0, -12);
        }

        _drawPillText(
          canvas,
          size,
          seg.label!,
          mid,
          isGold: seg.color == AppColors.goldAccent ||
              seg.color == AppColors.goldDark,
          fontSize: 11,
        );
      }
    }

    // 6. Draw Arcs
    for (var arc in data.arcs) {
      final center = transform(arc.vertex.x, arc.vertex.y);
      final arcRadius =
          math.min(32.0, math.max(16.0, arc.radius * transformer.scale));
      final arcRect = Rect.fromCircle(center: center, radius: arcRadius);

      canvas.drawArc(
        arcRect,
        -arc.startAngleRad,
        -arc.sweepAngleRad,
        false,
        Paint()
          ..color = arc.color ?? AppColors.goldDark
          ..strokeWidth = 1.8
          ..style = PaintingStyle.stroke,
      );

      _drawPillText(
        canvas,
        size,
        arc.label,
        center + Offset(arcRadius + 12, -arcRadius - 8),
        isGold: true,
        fontSize: 11,
      );
    }

    // 7. Draw Points & Key Markers
    for (var p in data.points) {
      if (!p.isKeyPoint) continue;
      final pt = transform(p.x, p.y);

      final pointPaint = Paint()
        ..color = p.color ?? AppColors.goldAccent
        ..style = PaintingStyle.fill;

      canvas.drawCircle(pt, 5, pointPaint);
      canvas.drawCircle(
        pt,
        6.5,
        Paint()
          ..color = isDarkMode ? AppColors.darkCardNavy : AppColors.whiteCard
          ..strokeWidth = 1.5
          ..style = PaintingStyle.stroke,
      );

      _drawPillText(
        canvas,
        size,
        p.label,
        pt + const Offset(10, -16),
        isGold: true,
        fontSize: 11,
      );
    }

    // 8. Custom Labels
    for (var label in data.labels) {
      _drawPillText(canvas, size, label.text, label.position,
          isGold: label.isGold, fontSize: 11);
    }
  }

  void _drawGridBackground(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = isDarkMode
          ? AppColors.gridLineDark.withOpacity(0.5)
          : AppColors.gridLineLight.withOpacity(0.7)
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

  void _drawInvalidBanner(Canvas canvas, Size size, String reason) {
    final textPainter = TextPainter(
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
    );

    textPainter.text = TextSpan(
      children: [
        const WidgetSpan(
          child: Icon(Icons.warning_amber_rounded,
              color: AppColors.error, size: 20),
        ),
        const TextSpan(text: '  '),
        const TextSpan(
          text: 'معطيات هندسية غير ممكنة أو ناقصة:\n',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: AppColors.error,
          ),
        ),
        TextSpan(
          text: reason,
          style: TextStyle(
            fontSize: 12,
            color: isDarkMode
                ? AppColors.darkSecondaryText
                : AppColors.secondaryText,
            height: 1.4,
          ),
        ),
      ],
    );

    textPainter.layout(maxWidth: size.width - 40);
    final pos = Offset((size.width - textPainter.width) / 2,
        (size.height - textPainter.height) / 2);
    textPainter.paint(canvas, pos);
  }

  void _drawPillText(
    Canvas canvas,
    Size size,
    String text,
    Offset position, {
    bool isGold = false,
    double fontSize = 11,
  }) {
    final textPainter = TextPainter(
      textDirection: TextDirection.rtl,
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
          color: isGold
              ? AppColors.goldAccent
              : (isDarkMode
                  ? AppColors.darkPrimaryText
                  : AppColors.primaryNavy),
        ),
      ),
    );
    textPainter.layout();

    // Clamp text position inside canvas margins (0 + 4 to size - textPainter - 4)
    final clampedX = math.max(
        6.0,
        math.min(position.dx - textPainter.width / 2,
            size.width - textPainter.width - 6.0));
    final clampedY = math.max(
        6.0,
        math.min(position.dy - textPainter.height / 2,
            size.height - textPainter.height - 6.0));

    final textRect = Rect.fromLTWH(clampedX - 4, clampedY - 2,
        textPainter.width + 8, textPainter.height + 4);

    // Draw background pill rectangle behind text for crisp legibility
    final bgPaint = Paint()
      ..color = isDarkMode
          ? AppColors.darkCardNavy.withOpacity(0.85)
          : Colors.white.withOpacity(0.85)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
        RRect.fromRectAndRadius(textRect, const Radius.circular(4)), bgPaint);

    textPainter.paint(canvas, Offset(clampedX, clampedY));
  }

  @override
  bool shouldRepaint(covariant DynamicSurveyDiagramPainter oldDelegate) {
    return oldDelegate.data != data || oldDelegate.isDarkMode != isDarkMode;
  }
}
