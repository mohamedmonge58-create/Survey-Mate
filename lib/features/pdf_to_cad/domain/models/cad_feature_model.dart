import 'cad_document_model.dart';
import 'cad_entity_model.dart';

enum CadFeatureCategory {
  road,
  roadCenterline,
  roadBoundary,
  landPlot,
  plotBoundary,
  building,
  sidewalk,
  curb,
  siteBoundary,
  surveyPoint,
  surveyAlignment,
  controlPoint,
  contour,
  utilityWater,
  utilityElectric,
  treeGreen,
  textLabel,
  dimension,
  unknown,
}

enum ConfidenceTier {
  high,
  medium,
  low,
  unknown,
}

class CadFeatureModel {
  final String id;
  final String primaryHandle;
  final List<String> sourceHandles;
  final CadFeatureCategory category;
  final String nativeLayer;
  final double confidenceScore; // 0.0 to 1.0
  final ConfidenceTier confidenceTier;
  final List<String> reasons;
  final List<String> evidence;

  // Source Units Metadata
  final CadUnits sourceUnits;
  final bool isUnitless;

  // Raw Native Geometry Values (in native CAD drawing units)
  final double rawArea;
  final double rawPerimeter;
  final double rawLength;

  // Calculated Engineering Properties in SI Meters (when converted)
  final double areaSquareMeters;
  final double perimeterMeters;
  final double lengthMeters;
  final double estimatedWidthMeters;
  final List<Vector3D> cornerCoordinates;
  final double? easting;
  final double? northing;
  final double? elevation;

  // Associated Text & Labels
  final String associatedLabel;
  final String plotNumber;
  final String roadName;

  // Spatial Relationships
  final List<String> adjacentFeatureIds;
  final double roadFrontageMeters;
  final List<String> containsFeatureIds;

  final bool isUserOverridden;

  CadFeatureModel({
    required this.id,
    required this.primaryHandle,
    List<String>? sourceHandles,
    required this.category,
    required this.nativeLayer,
    this.confidenceScore = 0.5,
    this.confidenceTier = ConfidenceTier.medium,
    List<String>? reasons,
    List<String>? evidence,
    this.sourceUnits = CadUnits.unitless,
    this.isUnitless = true,
    this.rawArea = 0.0,
    this.rawPerimeter = 0.0,
    this.rawLength = 0.0,
    this.areaSquareMeters = 0.0,
    this.perimeterMeters = 0.0,
    this.lengthMeters = 0.0,
    this.estimatedWidthMeters = 0.0,
    List<Vector3D>? cornerCoordinates,
    this.easting,
    this.northing,
    this.elevation,
    this.associatedLabel = '',
    this.plotNumber = '',
    this.roadName = '',
    List<String>? adjacentFeatureIds,
    this.roadFrontageMeters = 0.0,
    List<String>? containsFeatureIds,
    this.isUserOverridden = false,
  })  : sourceHandles = sourceHandles != null ? List.from(sourceHandles) : [],
        reasons = reasons != null ? List.from(reasons) : [],
        evidence = evidence != null ? List.from(evidence) : [],
        cornerCoordinates = cornerCoordinates != null ? List.from(cornerCoordinates) : [],
        adjacentFeatureIds = adjacentFeatureIds != null ? List.from(adjacentFeatureIds) : [],
        containsFeatureIds = containsFeatureIds != null ? List.from(containsFeatureIds) : [];

  /// Formatted Area display string (distinguishes explicit meters from unitless drawing units)
  String get formattedAreaDisplay {
    if (isUnitless) {
      return '${rawArea.toStringAsFixed(2)} وحدة رسم² (Drawing Units²)';
    }
    return formattedAreaArabic;
  }

  /// Formatted Length display string
  String get formattedLengthDisplay {
    if (isUnitless) {
      return '${rawLength.toStringAsFixed(2)} وحدة رسم (Drawing Units)';
    }
    return '${lengthMeters.toStringAsFixed(2)} متر طولي';
  }

  /// Formatted Perimeter display string
  String get formattedPerimeterDisplay {
    if (isUnitless) {
      return '${rawPerimeter.toStringAsFixed(2)} وحدة رسم (Drawing Units)';
    }
    return '${perimeterMeters.toStringAsFixed(2)} متر طولي';
  }

  /// Formatted Arabic land area string (m² + Feddan/Kirat/Sahm)
  String get formattedAreaArabic {
    if (areaSquareMeters <= 0) return '0.00 م²';
    final double feddan = areaSquareMeters / 4200.83;
    final int fInt = feddan.floor();
    final double remKirat = (feddan - fInt) * 24;
    final int kInt = remKirat.floor();
    final double sDouble = (remKirat - kInt) * 24;

    if (fInt > 0) {
      return '${areaSquareMeters.toStringAsFixed(2)} م² ($fInt فدان و $kInt قيراط و ${sDouble.toStringAsFixed(1)} سهم)';
    } else if (kInt > 0) {
      return '${areaSquareMeters.toStringAsFixed(2)} م² ($kInt قيراط و ${sDouble.toStringAsFixed(1)} سهم)';
    }
    return '${areaSquareMeters.toStringAsFixed(2)} م²';
  }

  CadFeatureModel copyWith({
    String? id,
    String? primaryHandle,
    List<String>? sourceHandles,
    CadFeatureCategory? category,
    String? nativeLayer,
    double? confidenceScore,
    ConfidenceTier? confidenceTier,
    List<String>? reasons,
    List<String>? evidence,
    CadUnits? sourceUnits,
    bool? isUnitless,
    double? rawArea,
    double? rawPerimeter,
    double? rawLength,
    double? areaSquareMeters,
    double? perimeterMeters,
    double? lengthMeters,
    double? estimatedWidthMeters,
    List<Vector3D>? cornerCoordinates,
    double? easting,
    double? northing,
    double? elevation,
    String? associatedLabel,
    String? plotNumber,
    String? roadName,
    List<String>? adjacentFeatureIds,
    double? roadFrontageMeters,
    List<String>? containsFeatureIds,
    bool? isUserOverridden,
  }) {
    return CadFeatureModel(
      id: id ?? this.id,
      primaryHandle: primaryHandle ?? this.primaryHandle,
      sourceHandles: sourceHandles ?? this.sourceHandles,
      category: category ?? this.category,
      nativeLayer: nativeLayer ?? this.nativeLayer,
      confidenceScore: confidenceScore ?? this.confidenceScore,
      confidenceTier: confidenceTier ?? this.confidenceTier,
      reasons: reasons ?? this.reasons,
      evidence: evidence ?? this.evidence,
      sourceUnits: sourceUnits ?? this.sourceUnits,
      isUnitless: isUnitless ?? this.isUnitless,
      rawArea: rawArea ?? this.rawArea,
      rawPerimeter: rawPerimeter ?? this.rawPerimeter,
      rawLength: rawLength ?? this.rawLength,
      areaSquareMeters: areaSquareMeters ?? this.areaSquareMeters,
      perimeterMeters: perimeterMeters ?? this.perimeterMeters,
      lengthMeters: lengthMeters ?? this.lengthMeters,
      estimatedWidthMeters: estimatedWidthMeters ?? this.estimatedWidthMeters,
      cornerCoordinates: cornerCoordinates ?? this.cornerCoordinates,
      easting: easting ?? this.easting,
      northing: northing ?? this.northing,
      elevation: elevation ?? this.elevation,
      associatedLabel: associatedLabel ?? this.associatedLabel,
      plotNumber: plotNumber ?? this.plotNumber,
      roadName: roadName ?? this.roadName,
      adjacentFeatureIds: adjacentFeatureIds ?? this.adjacentFeatureIds,
      roadFrontageMeters: roadFrontageMeters ?? this.roadFrontageMeters,
      containsFeatureIds: containsFeatureIds ?? this.containsFeatureIds,
      isUserOverridden: isUserOverridden ?? this.isUserOverridden,
    );
  }
}
