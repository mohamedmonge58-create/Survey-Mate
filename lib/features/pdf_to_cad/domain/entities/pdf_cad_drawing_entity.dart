import 'package:flutter/material.dart';
import 'control_point_entity.dart';

enum PdfVectorType { point, line, polygon, textLabel, dimension }

class ExtractedVectorElement {
  final String id;
  final PdfVectorType type;
  final String label;
  final List<Offset> points;
  final double? easting;
  final double? northing;
  final double? elevation;
  final double confidence; // 0.0 to 1.0 confidence score
  final bool requiresReview;

  const ExtractedVectorElement({
    required this.id,
    required this.type,
    required this.label,
    required this.points,
    this.easting,
    this.northing,
    this.elevation,
    this.confidence = 0.95,
    this.requiresReview = false,
  });

  ExtractedVectorElement copyWith({
    String? id,
    PdfVectorType? type,
    String? label,
    List<Offset>? points,
    double? easting,
    double? northing,
    double? elevation,
    double? confidence,
    bool? requiresReview,
  }) {
    return ExtractedVectorElement(
      id: id ?? this.id,
      type: type ?? this.type,
      label: label ?? this.label,
      points: points ?? this.points,
      easting: easting ?? this.easting,
      northing: northing ?? this.northing,
      elevation: elevation ?? this.elevation,
      confidence: confidence ?? this.confidence,
      requiresReview: requiresReview ?? this.requiresReview,
    );
  }
}

class PdfCadDrawingEntity {
  final String id;
  final String fileName;
  final String filePath;
  final int pageCount;
  final int currentPage;
  final bool isVectorPdf;
  final bool isCalibrated;
  final double scaleFactor;
  final double rotationAngleRad;
  final double translationX;
  final double translationY;
  final double rmsError; // Root Mean Square Error in meters
  final List<ControlPointEntity> controlPoints;
  final List<ExtractedVectorElement> extractedElements;

  const PdfCadDrawingEntity({
    required this.id,
    required this.fileName,
    required this.filePath,
    this.pageCount = 1,
    this.currentPage = 1,
    this.isVectorPdf = true,
    this.isCalibrated = false,
    this.scaleFactor = 1.0,
    this.rotationAngleRad = 0.0,
    this.translationX = 0.0,
    this.translationY = 0.0,
    this.rmsError = 0.0,
    this.controlPoints = const [],
    this.extractedElements = const [],
  });

  PdfCadDrawingEntity copyWith({
    String? id,
    String? fileName,
    String? filePath,
    int? pageCount,
    int? currentPage,
    bool? isVectorPdf,
    bool? isCalibrated,
    double? scaleFactor,
    double? rotationAngleRad,
    double? translationX,
    double? translationY,
    double? rmsError,
    List<ControlPointEntity>? controlPoints,
    List<ExtractedVectorElement>? extractedElements,
  }) {
    return PdfCadDrawingEntity(
      id: id ?? this.id,
      fileName: fileName ?? this.fileName,
      filePath: filePath ?? this.filePath,
      pageCount: pageCount ?? this.pageCount,
      currentPage: currentPage ?? this.currentPage,
      isVectorPdf: isVectorPdf ?? this.isVectorPdf,
      isCalibrated: isCalibrated ?? this.isCalibrated,
      scaleFactor: scaleFactor ?? this.scaleFactor,
      rotationAngleRad: rotationAngleRad ?? this.rotationAngleRad,
      translationX: translationX ?? this.translationX,
      translationY: translationY ?? this.translationY,
      rmsError: rmsError ?? this.rmsError,
      controlPoints: controlPoints ?? this.controlPoints,
      extractedElements: extractedElements ?? this.extractedElements,
    );
  }
}
