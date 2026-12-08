import 'package:flutter/material.dart';

/// Represents a Control Point used for 2D/3D Helmert Georeferencing Transformation.
class ControlPointEntity {
  final String id;
  final String name;
  final Offset pixelOffset; // Pixel coordinate on PDF drawing (X, Y)
  final double easting; // Real-world Easting (E / X)
  final double northing; // Real-world Northing (N / Y)
  final double elevation; // Real-world Elevation (Z / Level)
  final String code;
  final double
      errorResidual; // Computed error residual after affine transformation

  const ControlPointEntity({
    required this.id,
    required this.name,
    required this.pixelOffset,
    required this.easting,
    required this.northing,
    this.elevation = 0.0,
    this.code = 'CP',
    this.errorResidual = 0.0,
  });

  ControlPointEntity copyWith({
    String? id,
    String? name,
    Offset? pixelOffset,
    double? easting,
    double? northing,
    double? elevation,
    String? code,
    double? errorResidual,
  }) {
    return ControlPointEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      pixelOffset: pixelOffset ?? this.pixelOffset,
      easting: easting ?? this.easting,
      northing: northing ?? this.northing,
      elevation: elevation ?? this.elevation,
      code: code ?? this.code,
      errorResidual: errorResidual ?? this.errorResidual,
    );
  }
}
