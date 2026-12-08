import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../models/diagram_data.dart';

class Survey3DPainter extends CustomPainter {
  final DiagramData data;
  final bool isDarkMode;
  final double yawRad;
  final double pitchRad;
  final double zoom;
  final Offset panOffset;

  Survey3DPainter({
    required this.data,
    this.isDarkMode = false,
    this.yawRad = 0.6,
    this.pitchRad = -0.4,
    this.zoom = 1.0,
    this.panOffset = Offset.zero,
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

    if (!data.isValid) {
      _drawInvalidBanner(canvas, size, data.invalidReason!);
      return;
    }

    // 2. Perspective 3D Transformer
    final transformer = Perspective3DTransformer(
      bounds: data.bounds,
      size: size,
      yawRad: yawRad,
      pitchRad: pitchRad,
      zoom: zoom,
      panOffset: panOffset,
    );

    // 3. Draw 3D Ground Reference Grid Plane
    _draw3DGroundGrid(canvas, size, transformer);

    // 4. Render & Depth Sort 3D Polygons (Back to Front Z-ordering)
    final sortedPolygons = List<DiagramPolygon>.from(data.polygons);
    sortedPolygons.sort((a, b) {
      final depthA = a.vertices
              .map((v) => transformer.project(v.x, v.y, v.z).depth)
              .fold<double>(0, (sum, d) => sum + d) /
          (a.vertices.isEmpty ? 1 : a.vertices.length);
      final depthB = b.vertices
              .map((v) => transformer.project(v.x, v.y, v.z).depth)
              .fold<double>(0, (sum, d) => sum + d) /
          (b.vertices.isEmpty ? 1 : b.vertices.length);
      return depthA.compareTo(depthB); // Render farthest first
    });

    for (var poly in sortedPolygons) {
      if (poly.vertices.isEmpty) continue;
      final path = Path();
      final p0 = transformer
          .project(poly.vertices.first.x, poly.vertices.first.y,
              poly.vertices.first.z)
          .offset;
      path.moveTo(p0.dx, p0.dy);
      for (int i = 1; i < poly.vertices.length; i++) {
        final pi = transformer
            .project(poly.vertices[i].x, poly.vertices[i].y, poly.vertices[i].z)
            .offset;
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

    // 5. Render 3D Segments
    for (var seg in data.segments) {
      final s =
          transformer.project(seg.start.x, seg.start.y, seg.start.z).offset;
      final e = transformer.project(seg.end.x, seg.end.y, seg.end.z).offset;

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

      if (seg.label != null && seg.label!.isNotEmpty) {
        final mid = Offset((s.dx + e.dx) / 2, (s.dy + e.dy) / 2);
        _drawPillText(
          canvas,
          size,
          seg.label!,
          mid + const Offset(0, -12),
          isGold: seg.color == AppColors.goldAccent ||
              seg.color == AppColors.goldDark,
          fontSize: 11,
        );
      }
    }

    // 6. Render 3D Points & Vertical Height Stem Pillars
    for (var p in data.points) {
      if (!p.isKeyPoint) continue;
      final ptProj = transformer.project(p.x, p.y, p.z);
      final baseProj = transformer.project(p.x, p.y, data.bounds.minZ);

      if (data.supports3D && (p.z - data.bounds.minZ).abs() > 1e-6) {
        final baseProj = transformer.project(
          p.x,
          p.y,
          data.bounds.minZ,
        );

        final stemPaint = Paint()
          ..color = AppColors.goldDark.withOpacity(0.5)
          ..strokeWidth = 1.5;

        _drawDashedLine(
          canvas,
          baseProj.offset,
          ptProj.offset,
          stemPaint,
        );

        canvas.drawCircle(
          baseProj.offset,
          3,
          Paint()..color = AppColors.secondaryText,
        );
      }

      // Base circle on ground
      canvas.drawCircle(
          baseProj.offset, 3, Paint()..color = AppColors.secondaryText);

      // 3D Point Head
      final pointPaint = Paint()
        ..color = p.color ?? AppColors.goldAccent
        ..style = PaintingStyle.fill;

      canvas.drawCircle(ptProj.offset, 6, pointPaint);
      canvas.drawCircle(
        ptProj.offset,
        7.5,
        Paint()
          ..color = isDarkMode ? AppColors.darkCardNavy : AppColors.whiteCard
          ..strokeWidth = 1.5
          ..style = PaintingStyle.stroke,
      );

      final labelWithElevation = data.supports3D
          ? '${p.label} (Z=${p.z.toStringAsFixed(1)}م)'
          : p.label;
      _drawPillText(
        canvas,
        size,
        labelWithElevation,
        ptProj.offset + const Offset(10, -16),
        isGold: true,
        fontSize: 11,
      );
    }

    // 7. Render 3D North Indicator
    _draw3DNorthArrow(canvas, size, transformer);
  }

  void _draw3DGroundGrid(
      Canvas canvas, Size size, Perspective3DTransformer transformer) {
    final gridPaint = Paint()
      ..color = isDarkMode
          ? AppColors.gridLineDark.withOpacity(0.4)
          : AppColors.gridLineLight.withOpacity(0.6)
      ..strokeWidth = 1.0;

    final bounds = data.bounds;
    final minZ = bounds.minZ;

    const steps = 6;
    final dx = bounds.width / steps;
    final dy = bounds.height / steps;

    for (int i = 0; i <= steps; i++) {
      final x = bounds.minX + (i * dx);
      final pStart = transformer.project(x, bounds.minY, minZ).offset;
      final pEnd = transformer.project(x, bounds.maxY, minZ).offset;
      canvas.drawLine(pStart, pEnd, gridPaint);
    }

    for (int j = 0; j <= steps; j++) {
      final y = bounds.minY + (j * dy);
      final pStart = transformer.project(bounds.minX, y, minZ).offset;
      final pEnd = transformer.project(bounds.maxX, y, minZ).offset;
      canvas.drawLine(pStart, pEnd, gridPaint);
    }
  }

  void _draw3DNorthArrow(
      Canvas canvas, Size size, Perspective3DTransformer transformer) {
    final bounds = data.bounds;
    final pBase =
        transformer.project(bounds.maxX, bounds.maxY, bounds.minZ).offset;
    final pNorth = transformer
        .project(bounds.maxX, bounds.maxY + (bounds.height * 0.2), bounds.minZ)
        .offset;

    final arrowPaint = Paint()
      ..color = AppColors.goldAccent
      ..strokeWidth = 2.5;

    canvas.drawLine(pBase, pNorth, arrowPaint);
    _drawPillText(canvas, size, '↑ N 3D', pNorth + const Offset(0, -14),
        isGold: true, fontSize: 10);
  }

  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Paint paint,
      {double dashLength = 5, double dashGap = 4}) {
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
  bool shouldRepaint(covariant Survey3DPainter oldDelegate) {
    return oldDelegate.data != data ||
        oldDelegate.yawRad != yawRad ||
        oldDelegate.pitchRad != pitchRad ||
        oldDelegate.zoom != zoom ||
        oldDelegate.panOffset != panOffset ||
        oldDelegate.isDarkMode != isDarkMode;
  }
}
