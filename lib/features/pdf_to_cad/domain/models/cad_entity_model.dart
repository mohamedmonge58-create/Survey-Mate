import 'package:flutter/material.dart';
import 'cad_color_resolver.dart';

enum CadEntityType {
  line,
  lwpolyline,
  polyline,
  arc,
  circle,
  ellipse,
  spline,
  point,
  text,
  mtext,
  blockInsert,
  solid,
  hatch,
  dimension,
  viewport,
  unknown,
}

class Vector3D {
  final double x;
  final double y;
  final double z;

  const Vector3D(this.x, this.y, [this.z = 0.0]);

  Offset toOffset() => Offset(x, y);

  Vector3D operator +(Vector3D other) =>
      Vector3D(x + other.x, y + other.y, z + other.z);

  Vector3D operator -(Vector3D other) =>
      Vector3D(x - other.x, y - other.y, z - other.z);

  Vector3D scale(double sx, double sy, double sz) =>
      Vector3D(x * sx, y * sy, z * sz);
}

class CadEntityModel {
  final String handle;
  final CadEntityType type;
  final String layerName;
  final CadColor color;
  final String lineType;
  final double lineWeight;
  final double transparency;
  final bool isVisible;
  final bool inPaperSpace;
  final Vector3D extrusionVector; // DXF Code 210 (OCS to WCS)

  // Geometry attributes
  final List<Vector3D> points;
  final List<double> bulges; // DXF Code 42 (Polyline arc bulges)
  final double radius;
  final double startAngleRad;
  final double endAngleRad;
  final Vector3D majorAxis;
  final double axisRatio;

  // Spline attributes
  final List<Vector3D> controlPoints;
  final List<double> knots;
  final List<double> weights;

  // Block Insert attributes
  final String? blockName;
  final Vector3D insertionPoint;
  final Vector3D scale;
  final double rotationRad;

  // Text / MText attributes
  final String textContent;
  final double textHeight;
  final String alignment;

  // Hatch & Dimension attributes
  final String hatchPatternName;
  final List<List<Vector3D>> hatchBoundaryPaths;
  final String dimensionType;

  const CadEntityModel({
    required this.handle,
    required this.type,
    required this.layerName,
    this.color = const CadColor.byLayer(),
    this.lineType = 'BYLAYER',
    this.lineWeight = 0.25,
    this.transparency = 0.0,
    this.isVisible = true,
    this.inPaperSpace = false,
    this.extrusionVector = const Vector3D(0, 0, 1),
    this.points = const [],
    this.bulges = const [],
    this.radius = 0.0,
    this.startAngleRad = 0.0,
    this.endAngleRad = 0.0,
    this.majorAxis = const Vector3D(1, 0, 0),
    this.axisRatio = 1.0,
    this.controlPoints = const [],
    this.knots = const [],
    this.weights = const [],
    this.blockName,
    this.insertionPoint = const Vector3D(0, 0, 0),
    this.scale = const Vector3D(1, 1, 1),
    this.rotationRad = 0.0,
    this.textContent = '',
    this.textHeight = 1.0,
    this.alignment = 'LEFT',
    this.hatchPatternName = 'SOLID',
    this.hatchBoundaryPaths = const [],
    this.dimensionType = 'LINEAR',
  });

  CadEntityModel copyWith({
    String? handle,
    CadEntityType? type,
    String? layerName,
    CadColor? color,
    String? lineType,
    double? lineWeight,
    double? transparency,
    bool? isVisible,
    bool? inPaperSpace,
    Vector3D? extrusionVector,
    List<Vector3D>? points,
    List<double>? bulges,
    double? radius,
    double? startAngleRad,
    double? endAngleRad,
    Vector3D? majorAxis,
    double? axisRatio,
    List<Vector3D>? controlPoints,
    List<double>? knots,
    List<double>? weights,
    String? blockName,
    Vector3D? insertionPoint,
    Vector3D? scale,
    double? rotationRad,
    String? textContent,
    double? textHeight,
    String? alignment,
    String? hatchPatternName,
    List<List<Vector3D>>? hatchBoundaryPaths,
    String? dimensionType,
  }) {
    return CadEntityModel(
      handle: handle ?? this.handle,
      type: type ?? this.type,
      layerName: layerName ?? this.layerName,
      color: color ?? this.color,
      lineType: lineType ?? this.lineType,
      lineWeight: lineWeight ?? this.lineWeight,
      transparency: transparency ?? this.transparency,
      isVisible: isVisible ?? this.isVisible,
      inPaperSpace: inPaperSpace ?? this.inPaperSpace,
      extrusionVector: extrusionVector ?? this.extrusionVector,
      points: points ?? this.points,
      bulges: bulges ?? this.bulges,
      radius: radius ?? this.radius,
      startAngleRad: startAngleRad ?? this.startAngleRad,
      endAngleRad: endAngleRad ?? this.endAngleRad,
      majorAxis: majorAxis ?? this.majorAxis,
      axisRatio: axisRatio ?? this.axisRatio,
      controlPoints: controlPoints ?? this.controlPoints,
      knots: knots ?? this.knots,
      weights: weights ?? this.weights,
      blockName: blockName ?? this.blockName,
      insertionPoint: insertionPoint ?? this.insertionPoint,
      scale: scale ?? this.scale,
      rotationRad: rotationRad ?? this.rotationRad,
      textContent: textContent ?? this.textContent,
      textHeight: textHeight ?? this.textHeight,
      alignment: alignment ?? this.alignment,
      hatchPatternName: hatchPatternName ?? this.hatchPatternName,
      hatchBoundaryPaths: hatchBoundaryPaths ?? this.hatchBoundaryPaths,
      dimensionType: dimensionType ?? this.dimensionType,
    );
  }
}
