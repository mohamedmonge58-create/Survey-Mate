import 'cad_entity_model.dart';

class CadBlockDefinition {
  final String name;
  final Vector3D basePoint;
  final List<String> entityHandles;

  const CadBlockDefinition({
    required this.name,
    this.basePoint = const Vector3D(0, 0, 0),
    this.entityHandles = const [],
  });
}
