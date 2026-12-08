import 'cad_block_model.dart';
import 'cad_entity_model.dart';
import 'cad_layer_model.dart';

enum CadUnits {
  unitless,
  inches,
  feet,
  miles,
  millimeters,
  centimeters,
  meters,
  kilometers,
  unknown,
}

class CadDocumentModel {
  final String fileName;
  final String filePath;
  final String acadVersion;
  final CadUnits insUnits;
  final Vector3D minBounds;
  final Vector3D maxBounds;
  final Map<String, CadLayerModel> layers;
  final Map<String, CadBlockDefinition> blocks;
  final Map<String, CadEntityModel> entities; // Authoritative single collection
  final Map<String, int> unsupportedEntities;
  final List<String> parsingWarnings;

  const CadDocumentModel({
    required this.fileName,
    required this.filePath,
    this.acadVersion = 'AC1015',
    this.insUnits = CadUnits.unitless,
    this.minBounds = const Vector3D(0, 0, 0),
    this.maxBounds = const Vector3D(500, 500, 0),
    this.layers = const {},
    this.blocks = const {},
    this.entities = const {},
    this.unsupportedEntities = const {},
    this.parsingWarnings = const [],
  });

  bool get isEmpty => entities.isEmpty;
  int get totalEntityCount => entities.length;
  int get totalLayerCount => layers.length;

  CadDocumentModel copyWith({
    String? fileName,
    String? filePath,
    String? acadVersion,
    CadUnits? insUnits,
    Vector3D? minBounds,
    Vector3D? maxBounds,
    Map<String, CadLayerModel>? layers,
    Map<String, CadBlockDefinition>? blocks,
    Map<String, CadEntityModel>? entities,
    Map<String, int>? unsupportedEntities,
    List<String>? parsingWarnings,
  }) {
    return CadDocumentModel(
      fileName: fileName ?? this.fileName,
      filePath: filePath ?? this.filePath,
      acadVersion: acadVersion ?? this.acadVersion,
      insUnits: insUnits ?? this.insUnits,
      minBounds: minBounds ?? this.minBounds,
      maxBounds: maxBounds ?? this.maxBounds,
      layers: layers ?? this.layers,
      blocks: blocks ?? this.blocks,
      entities: entities ?? this.entities,
      unsupportedEntities: unsupportedEntities ?? this.unsupportedEntities,
      parsingWarnings: parsingWarnings ?? this.parsingWarnings,
    );
  }
}
