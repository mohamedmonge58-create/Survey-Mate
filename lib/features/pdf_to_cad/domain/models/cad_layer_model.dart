import 'cad_color_resolver.dart';

class CadLayerModel {
  final String name;
  final CadColor color;
  final String lineType;
  final double lineWeight;
  final bool isVisible;
  final bool isLocked;
  final bool isFrozen;
  final Set<String> entityHandles;

  const CadLayerModel({
    required this.name,
    this.color = const CadColor.aci(7),
    this.lineType = 'CONTINUOUS',
    this.lineWeight = 0.25,
    this.isVisible = true,
    this.isLocked = false,
    this.isFrozen = false,
    this.entityHandles = const {},
  });

  CadLayerModel copyWith({
    String? name,
    CadColor? color,
    String? lineType,
    double? lineWeight,
    bool? isVisible,
    bool? isLocked,
    bool? isFrozen,
    Set<String>? entityHandles,
  }) {
    return CadLayerModel(
      name: name ?? this.name,
      color: color ?? this.color,
      lineType: lineType ?? this.lineType,
      lineWeight: lineWeight ?? this.lineWeight,
      isVisible: isVisible ?? this.isVisible,
      isLocked: isLocked ?? this.isLocked,
      isFrozen: isFrozen ?? this.isFrozen,
      entityHandles: entityHandles ?? this.entityHandles,
    );
  }
}
