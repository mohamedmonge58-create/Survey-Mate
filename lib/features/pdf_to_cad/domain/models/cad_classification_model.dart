enum CadFeatureType {
  road,
  roadBoundary,
  landPlot,
  plotBoundary,
  building,
  sidewalk,
  curb,
  siteBoundary,
  textLabel,
  dimension,
  surveyPoint,
  unknown,
}

enum ConfidenceLevel {
  high,
  medium,
  low,
  unknown,
}

/// Non-destructive metadata overlay for engineering structure classification.
class EntityClassification {
  final String entityHandle;
  final CadFeatureType featureType;
  final ConfidenceLevel confidence;
  final String reason;
  final String evidence;
  final bool userOverride;

  const EntityClassification({
    required this.entityHandle,
    required this.featureType,
    required this.confidence,
    this.reason = '',
    this.evidence = '',
    this.userOverride = false,
  });

  EntityClassification copyWith({
    String? entityHandle,
    CadFeatureType? featureType,
    ConfidenceLevel? confidence,
    String? reason,
    String? evidence,
    bool? userOverride,
  }) {
    return EntityClassification(
      entityHandle: entityHandle ?? this.entityHandle,
      featureType: featureType ?? this.featureType,
      confidence: confidence ?? this.confidence,
      reason: reason ?? this.reason,
      evidence: evidence ?? this.evidence,
      userOverride: userOverride ?? this.userOverride,
    );
  }
}
