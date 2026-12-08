import 'cad_feature_model.dart';

class CadFeatureDocument {
  final Map<String, CadFeatureModel> features; // Indexed by feature ID or handle
  final Map<String, CadFeatureCategory> customLayerMappings;
  final Map<String, CadFeatureModel> userOverrides;

  const CadFeatureDocument({
    this.features = const {},
    this.customLayerMappings = const {},
    this.userOverrides = const {},
  });

  List<CadFeatureModel> get featuresList => features.values.toList();

  List<CadFeatureModel> getFeaturesByCategory(CadFeatureCategory category) {
    return features.values.where((f) => f.category == category).toList();
  }

  CadFeatureDocument copyWith({
    Map<String, CadFeatureModel>? features,
    Map<String, CadFeatureCategory>? customLayerMappings,
    Map<String, CadFeatureModel>? userOverrides,
  }) {
    return CadFeatureDocument(
      features: features ?? this.features,
      customLayerMappings: customLayerMappings ?? this.customLayerMappings,
      userOverrides: userOverrides ?? this.userOverrides,
    );
  }
}
