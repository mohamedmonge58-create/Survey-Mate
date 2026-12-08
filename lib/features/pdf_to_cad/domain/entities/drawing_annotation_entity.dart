import 'package:flutter/material.dart';

enum AnnotationType { point, line, polygon, note, controlPoint }

class DrawingAnnotationEntity {
  final String id;
  final AnnotationType type;
  final String title;
  final String code;
  final List<Offset> pixelPoints; // Pixel offsets on PDF drawing
  final double? easting;
  final double? northing;
  final double? elevation;
  final Color color;
  final String? noteText;
  final bool isVisible;

  const DrawingAnnotationEntity({
    required this.id,
    required this.type,
    required this.title,
    this.code = 'PT',
    required this.pixelPoints,
    this.easting,
    this.northing,
    this.elevation,
    this.color = Colors.amber,
    this.noteText,
    this.isVisible = true,
  });

  DrawingAnnotationEntity copyWith({
    String? id,
    AnnotationType? type,
    String? title,
    String? code,
    List<Offset>? pixelPoints,
    double? easting,
    double? northing,
    double? elevation,
    Color? color,
    String? noteText,
    bool? isVisible,
  }) {
    return DrawingAnnotationEntity(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      code: code ?? this.code,
      pixelPoints: pixelPoints ?? this.pixelPoints,
      easting: easting ?? this.easting,
      northing: northing ?? this.northing,
      elevation: elevation ?? this.elevation,
      color: color ?? this.color,
      noteText: noteText ?? this.noteText,
      isVisible: isVisible ?? this.isVisible,
    );
  }
}
