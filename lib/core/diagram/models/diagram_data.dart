import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Represents a 2D/3D mathematical point in surveying coordinate space (X/Easting, Y/Northing, Z/Elevation).
class DiagramPoint {
  final String id;
  final String label;
  final double x; // Easting or Horizontal distance
  final double y; // Northing or Plan Y
  final double z; // Elevation (Z)
  final Color? color;
  final bool isKeyPoint;

  const DiagramPoint({
    required this.id,
    required this.label,
    required this.x,
    required this.y,
    this.z = 0.0,
    this.color,
    this.isKeyPoint = true,
  });

  Offset toOffset() => Offset(x, y);
}

/// Represents a line segment in 2D/3D space connecting two points with distance and label metadata.
class DiagramSegment {
  final DiagramPoint start;
  final DiagramPoint end;
  final String? label;
  final String? valueWithUnit;
  final Color? color;
  final bool isDashed;
  final double strokeWidth;

  const DiagramSegment({
    required this.start,
    required this.end,
    this.label,
    this.valueWithUnit,
    this.color,
    this.isDashed = false,
    this.strokeWidth = 2.0,
  });
}

/// Represents an angle arc at a vertex.
class DiagramArc {
  final DiagramPoint vertex;
  final double startAngleRad;
  final double sweepAngleRad;
  final double radius;
  final String label;
  final Color? color;

  const DiagramArc({
    required this.vertex,
    required this.startAngleRad,
    required this.sweepAngleRad,
    required this.radius,
    required this.label,
    this.color,
  });
}

/// Represents a 2D/3D polygon face for terrain surfaces, raised land parcels, and cut/fill volumes.
class DiagramPolygon {
  final List<DiagramPoint> vertices;
  final Color fillColor;
  final Color strokeColor;
  final String? label;
  final bool is3DFace;

  const DiagramPolygon({
    required this.vertices,
    required this.fillColor,
    required this.strokeColor,
    this.label,
    this.is3DFace = false,
  });

  // Calculate average Z height for 3D depth sorting
  double get averageZ {
    if (vertices.isEmpty) return 0.0;
    double sumZ = 0.0;
    for (var v in vertices) {
      sumZ += v.z;
    }
    return sumZ / vertices.length;
  }
}

/// Independent text annotation in coordinate space.
class DiagramLabel {
  final String text;
  final Offset position;
  final TextStyle? style;
  final bool isGold;

  const DiagramLabel({
    required this.text,
    required this.position,
    this.style,
    this.isGold = false,
  });
}

/// Bounding Box of the mathematical diagram for viewport transformation.
class DiagramBounds {
  final double minX;
  final double maxX;
  final double minY;
  final double maxY;
  final double minZ;
  final double maxZ;

  const DiagramBounds({
    required this.minX,
    required this.maxX,
    required this.minY,
    required this.maxY,
    this.minZ = 0.0,
    this.maxZ = 0.0,
  });

  double get width => maxX - minX;
  double get height => maxY - minY;
  double get depth => maxZ - minZ;

  factory DiagramBounds.fromPoints(List<DiagramPoint> points) {
    if (points.isEmpty) {
      return const DiagramBounds(
          minX: 0, maxX: 100, minY: 0, maxY: 100, minZ: 0, maxZ: 50);
    }
    double minX = points.first.x;
    double maxX = points.first.x;
    double minY = points.first.y;
    double maxY = points.first.y;
    double minZ = points.first.z;
    double maxZ = points.first.z;

    for (var p in points) {
      if (p.x < minX) minX = p.x;
      if (p.x > maxX) maxX = p.x;
      if (p.y < minY) minY = p.y;
      if (p.y > maxY) maxY = p.y;
      if (p.z < minZ) minZ = p.z;
      if (p.z > maxZ) maxZ = p.z;
    }

    final dx = (maxX - minX) * 0.15;
    final dy = (maxY - minY) * 0.15;
    final dz = (maxZ - minZ) * 0.15;

    final marginX = dx == 0 ? 5.0 : dx;
    final marginY = dy == 0 ? 5.0 : dy;
    final marginZ = dz == 0 ? 5.0 : dz;

    return DiagramBounds(
      minX: minX - marginX,
      maxX: maxX + marginX,
      minY: minY - marginY,
      maxY: maxY + marginY,
      minZ: minZ - marginZ,
      maxZ: maxZ + marginZ,
    );
  }
}

/// 2D Viewport Transformer for mapping 2D planar math coordinates to screen pixels.
class ViewportTransformer {
  final DiagramBounds bounds;
  final Size size;
  final double padding;
  final bool preserveAspectRatio;

  late final double scaleX;
  late final double scaleY;
  late final double scale;
  late final double offsetX;
  late final double offsetY;

  ViewportTransformer({
    required this.bounds,
    required this.size,
    this.padding = 36.0,
    this.preserveAspectRatio = true,
  }) {
    final bWidth = bounds.width <= 0 ? 1.0 : bounds.width;
    final bHeight = bounds.height <= 0 ? 1.0 : bounds.height;

    final availWidth = math.max(10.0, size.width - (2 * padding));
    final availHeight = math.max(10.0, size.height - (2 * padding));

    if (preserveAspectRatio) {
      scaleX = availWidth / bWidth;
      scaleY = availHeight / bHeight;
      scale = math.min(scaleX, scaleY);

      final renderWidth = bWidth * scale;
      final renderHeight = bHeight * scale;

      offsetX = padding + (availWidth - renderWidth) / 2;
      offsetY = padding + (availHeight - renderHeight) / 2;
    } else {
      scaleX = availWidth / bWidth;
      scaleY = availHeight / bHeight;
      scale = scaleX;
      offsetX = padding;
      offsetY = padding;
    }
  }

  Offset transform(double x, double y) {
    final bWidth = bounds.width <= 0 ? 1.0 : bounds.width;
    final bHeight = bounds.height <= 0 ? 1.0 : bounds.height;

    if (preserveAspectRatio) {
      final screenX = offsetX + ((x - bounds.minX) * scale);
      final screenY = (size.height - offsetY) - ((y - bounds.minY) * scale);
      return Offset(screenX, screenY);
    } else {
      final normX = (x - bounds.minX) / bWidth;
      final normY = (y - bounds.minY) / bHeight;
      final screenX = padding + (normX * (size.width - 2 * padding));
      final screenY =
          (size.height - padding) - (normY * (size.height - 2 * padding));
      return Offset(screenX, screenY);
    }
  }
}

/// Perspective 3D Transformer for 3D Camera Rotation, Zooming, and Perspective Projection.
class Perspective3DTransformer {
  final DiagramBounds bounds;
  final Size size;
  final double yawRad; // Horizontal camera angle
  final double pitchRad; // Vertical camera angle
  final double zoom; // Camera zoom factor
  final Offset panOffset;

  late final double centerX;
  late final double centerY;
  late final double centerZ;
  late final double modelScale;

  Perspective3DTransformer({
    required this.bounds,
    required this.size,
    required this.yawRad,
    required this.pitchRad,
    this.zoom = 1.0,
    this.panOffset = Offset.zero,
  }) {
    centerX = (bounds.minX + bounds.maxX) / 2;
    centerY = (bounds.minY + bounds.maxY) / 2;
    centerZ = (bounds.minZ + bounds.maxZ) / 2;

    final maxDim = math.max(bounds.width,
        math.max(bounds.height, bounds.depth <= 0 ? 10.0 : bounds.depth));
    final minScreenDim = math.min(size.width, size.height) * 0.45;
    modelScale = (minScreenDim / (maxDim <= 0 ? 1.0 : maxDim)) * zoom;
  }

  /// Projects a 3D point (X, Y, Z) to 2D Screen Offset and depth (Z')

  ({Offset offset, double depth}) project(
    double x,
    double y,
    double z,
  ) {
    final dx = x - centerX;
    final dy = y - centerY;
    final dz = z - centerZ;

    // Rotation around the vertical Z axis.
    final cosY = math.cos(yawRad);
    final sinY = math.sin(yawRad);

    final x1 = dx * cosY - dy * sinY;
    final y1 = dx * sinY + dy * cosY;
    final z1 = dz;

    // Rotation around the horizontal X axis.
    final cosP = math.cos(pitchRad);
    final sinP = math.sin(pitchRad);

    final x2 = x1;
    final y2 = y1 * cosP - z1 * sinP;
    final z2 = y1 * sinP + z1 * cosP;

    // Stable orthographic projection.
    final screenX = size.width / 2 + x2 * modelScale + panOffset.dx;
    final screenY = size.height / 2 - y2 * modelScale + panOffset.dy;

    return (
      offset: Offset(screenX, screenY),
      depth: z2,
    );
  }
}

/// Complete Dynamic Diagram Data Model generated from calculation engine.
class DiagramData {
  final String title;
  final List<DiagramPoint> points;
  final List<DiagramSegment> segments;
  final List<DiagramArc> arcs;
  final List<DiagramPolygon> polygons;
  final List<DiagramLabel> labels;
  final DiagramBounds bounds;
  final bool isScaleAccurate;
  final bool preserveAspectRatio;
  final bool supports3D;
  final String? scaleText;
  final String? invalidReason;

  const DiagramData({
    required this.title,
    this.points = const [],
    this.segments = const [],
    this.arcs = const [],
    this.polygons = const [],
    this.labels = const [],
    required this.bounds,
    this.isScaleAccurate = true,
    this.preserveAspectRatio = true,
    this.supports3D = true,
    this.scaleText,
    this.invalidReason,
  });

  bool get isValid => invalidReason == null;

  factory DiagramData.invalid(String title, String reason) {
    return DiagramData(
      title: title,
      bounds: const DiagramBounds(
          minX: 0, maxX: 100, minY: 0, maxY: 100, minZ: 0, maxZ: 50),
      isScaleAccurate: false,
      supports3D: false,
      invalidReason: reason,
    );
  }
}
