import '../models/cad_feature_model.dart';

class LayerClassificationResult {
  final CadFeatureCategory category;
  final double confidenceScore;
  final String reasoning;
  final String matchedPattern;

  const LayerClassificationResult({
    required this.category,
    required this.confidenceScore,
    required this.reasoning,
    required this.matchedPattern,
  });
}

/// Intelligent Layer Understanding Service for Arabic & English CAD drawings.
class CadLayerClassifier {
  static final Map<CadFeatureCategory, List<RegExp>> _categoryPatterns = {
    CadFeatureCategory.landPlot: [
      RegExp(r'(?:^|[^a-zA-Z0-9\u0621-\u064A])(PLOT|PLOTS|PARCEL|PARCELS|LOT|LOTS|LAND_BOUNDARY|LAND_PLOT|SITE_BOUNDARY|PARCEL_BOUNDARY)(?:$|[^a-zA-Z0-9\u0621-\u064A])', caseSensitive: false),
      RegExp(r'(قطعة|قطع|أرض|أراضي|قطعة_أرض|حدود_الملكية|تقسيم)', caseSensitive: false),
    ],
    CadFeatureCategory.building: [
      RegExp(r'(?:^|[^a-zA-Z0-9\u0621-\u064A])(BLDG|BUILDING|BUILDINGS|STRUCTURE|STRUCTURES|FOOTPRINT|HOUSE|WALL|WALLS)(?:$|[^a-zA-Z0-9\u0621-\u064A])', caseSensitive: false),
      RegExp(r'(مبنى|مباني|منشأة|منشآت|جدار|حائط|بناء|كتلة_المبنى)', caseSensitive: false),
    ],
    CadFeatureCategory.roadCenterline: [
      RegExp(r'(?:^|[^a-zA-Z0-9\u0621-\u064A])(ROAD_CENTER|ROAD_CENTERLINE|STREET_CENTER|CENTERLINE|AXIS|ALIGNMENT)(?:$|[^a-zA-Z0-9\u0621-\u064A])', caseSensitive: false),
      RegExp(r'(محور|محور_الطريق|سنتر_لاين|خط_المنتصف)', caseSensitive: false),
    ],
    CadFeatureCategory.roadBoundary: [
      RegExp(r'(?:^|[^a-zA-Z0-9\u0621-\u064A])(ROAD_BOUNDARY|ROAD_BORDER|CURB|CURBLINE|KERB|EDGE_OF_PAVEMENT|EOP)(?:$|[^a-zA-Z0-9\u0621-\u064A])', caseSensitive: false),
      RegExp(r'(حدود_الطريق|بردورة|حافة_الطريق|الرصف)', caseSensitive: false),
    ],
    CadFeatureCategory.road: [
      RegExp(r'(?:^|[^a-zA-Z0-9\u0621-\u064A])(ROAD|ROADS|STREET|STREETS|PAVEMENT|AVENUE|HWY|HIGHWAY|LANE|DRIVE)(?:$|[^a-zA-Z0-9\u0621-\u064A])', caseSensitive: false),
      RegExp(r'(شارع|طريق|شوارع|طرق|رصف|حارة|سكة|طريق_رئيسي|طريق_فرعي)', caseSensitive: false),
    ],
    CadFeatureCategory.surveyPoint: [
      RegExp(r'(?:^|[^a-zA-Z0-9\u0621-\u064A])(SURVEY|SURVEY_POINTS|CONTROL_POINTS|STATION|STATIONS|BM|BENCHMARK|GPS|SPOT|PT_LABEL)(?:$|[^a-zA-Z0-9\u0621-\u064A])', caseSensitive: false),
      RegExp(r'(مساحة|نقاط_المساحة|مساحة_ميدانية|روبير|محطة|نقطة_تحكم|ثابتة)', caseSensitive: false),
    ],
    CadFeatureCategory.contour: [
      RegExp(r'(?:^|[^a-zA-Z0-9\u0621-\u064A])(CONTOUR|CONTOURS|ELEVATION|TOPO|TOPOGRAPHY|MAJOR_CONTOUR|MINOR_CONTOUR)(?:$|[^a-zA-Z0-9\u0621-\u064A])', caseSensitive: false),
      RegExp(r'(كنتور|خطوط_الكنتور|تضاريس|مناسيب|منسوب)', caseSensitive: false),
    ],
    CadFeatureCategory.utilityWater: [
      RegExp(r'(?:^|[^a-zA-Z0-9\u0621-\u064A])(WATER|PIPE|PIPELINE|DRAINAGE|SEWER|SANITARY|PLUMBING)(?:$|[^a-zA-Z0-9\u0621-\u064A])', caseSensitive: false),
      RegExp(r'(مياه|شبكة_المياه|صرف|صرف_صحي|مواسير|أنبوب)', caseSensitive: false),
    ],
    CadFeatureCategory.utilityElectric: [
      RegExp(r'(?:^|[^a-zA-Z0-9\u0621-\u064A])(ELECTRIC|ELECTRICAL|POWER|CABLE|LIGHTING|LIGHT|TELECOM)(?:$|[^a-zA-Z0-9\u0621-\u064A])', caseSensitive: false),
      RegExp(r'(كهرباء|شبكة_الكهرباء|كابلات|إنارة|اتصالات)', caseSensitive: false),
    ],
    CadFeatureCategory.treeGreen: [
      RegExp(r'(?:^|[^a-zA-Z0-9\u0621-\u064A])(TREE|TREES|GREEN|LANDSCAPE|GARDEN|PARK|VEGETATION)(?:$|[^a-zA-Z0-9\u0621-\u064A])', caseSensitive: false),
      RegExp(r'(شجر|أشجار|خضراء|حديقة|تشجير|مسطحات_خضراء)', caseSensitive: false),
    ],
    CadFeatureCategory.textLabel: [
      RegExp(r'(?:^|[^a-zA-Z0-9\u0621-\u064A])(TEXT|LABELS|ANNOTATION|NOTES|NAMES|DESC|DESCRIPTION)(?:$|[^a-zA-Z0-9\u0621-\u064A])', caseSensitive: false),
      RegExp(r'(نصوص|كتابات|ملاحظات|أسماء|عناوين)', caseSensitive: false),
    ],
    CadFeatureCategory.dimension: [
      RegExp(r'(?:^|[^a-zA-Z0-9\u0621-\u064A])(DIM|DIMENSION|DIMENSIONS|MEASUREMENT|DIMS)(?:$|[^a-zA-Z0-9\u0621-\u064A])', caseSensitive: false),
      RegExp(r'(أبعاد|قياسات|قياس|مقاسات)', caseSensitive: false),
    ],
  };

  /// Classifies layer name using keyword dictionary and regex heuristics.
  static LayerClassificationResult classifyLayerName(
    String layerName, {
    Map<String, CadFeatureCategory> customMappings = const {},
  }) {
    // 1. Check project custom user layer mappings
    if (customMappings.containsKey(layerName)) {
      final cat = customMappings[layerName]!;
      return LayerClassificationResult(
        category: cat,
        confidenceScore: 1.0,
        reasoning: 'User defined custom project layer mapping',
        matchedPattern: 'Custom Mapping: $layerName -> ${cat.name}',
      );
    }

    final String normalized = layerName.trim().toUpperCase();
    if (normalized.isEmpty || normalized == '0' || normalized == 'DEFPOINTS') {
      return const LayerClassificationResult(
        category: CadFeatureCategory.unknown,
        confidenceScore: 0.1,
        reasoning: 'Default or empty CAD system layer',
        matchedPattern: 'Default CAD Layer',
      );
    }

    // 2. Iterate category regex rules
    for (final entry in _categoryPatterns.entries) {
      for (final regex in entry.value) {
        if (regex.hasMatch(normalized)) {
          final double confidence = _calculateMatchConfidence(normalized, regex);
          return LayerClassificationResult(
            category: entry.key,
            confidenceScore: confidence,
            reasoning: 'Matched pattern rule for ${entry.key.name}',
            matchedPattern: regex.pattern,
          );
        }
      }
    }

    return LayerClassificationResult(
      category: CadFeatureCategory.unknown,
      confidenceScore: 0.2,
      reasoning: 'Unrecognized layer name: "$layerName"',
      matchedPattern: 'None',
    );
  }

  static double _calculateMatchConfidence(String layerName, RegExp pattern) {
    final match = pattern.firstMatch(layerName);
    if (match == null) return 0.5;
    final int matchLen = match.group(0)?.length ?? 0;
    if (matchLen == layerName.length) return 0.95; // Exact match
    return 0.85; // Partial string match
  }
}
