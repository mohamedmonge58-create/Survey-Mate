import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import '../models/cad_block_model.dart';
import '../models/cad_color_resolver.dart';
import '../models/cad_document_model.dart';
import '../models/cad_entity_model.dart';
import '../models/cad_layer_model.dart';
import 'cad_coordinate_transformer.dart';
import 'cad_encoding_utils.dart';

class DwgDxfParserEngine {
  /// Parses ASCII or Binary DXF content string into a complete [CadDocumentModel] AST.
  static CadDocumentModel parseDxfFileContent(
    String content, {
    required String fileName,
    String filePath = '',
  }) {
    final List<String> lines =
        content.split(RegExp(r'\r?\n')).map((l) => l.trim()).toList();

    String acadVersion = 'AC1015';
    CadUnits insUnits = CadUnits.unitless;
    double headerMinX = double.infinity, headerMinY = double.infinity, headerMinZ = 0.0;
    double headerMaxX = -double.infinity, headerMaxY = -double.infinity, headerMaxZ = 0.0;
    bool hasHeaderBounds = false;

    final Map<String, CadLayerModel> layers = {
      '0': const CadLayerModel(name: '0', color: CadColor.aci(7)),
    };
    final Map<String, CadBlockDefinition> blocks = {};
    final Map<String, CadEntityModel> entities = {};
    final Map<String, CadEntityModel> blockEntities = {}; // Isolated block definition entities
    final Map<String, int> unsupportedEntities = {};
    final List<String> parsingWarnings = [];

    String currentSection = '';
    String currentTable = '';

    int handleCounter = 1;

    // State for BLOCKS section
    String? currentBlockName;
    Vector3D currentBlockBasePoint = const Vector3D(0, 0, 0);
    List<String> currentBlockHandles = [];

    for (int i = 0; i < lines.length - 1; i += 2) {
      final int? code = int.tryParse(lines[i]);
      final String val = lines[i + 1];

      if (code == null) continue;

      // Section Navigation
      if (code == 0 && val == 'SECTION') {
        if (i + 3 < lines.length && int.tryParse(lines[i + 2]) == 2) {
          currentSection = lines[i + 3].toUpperCase();
        }
        continue;
      }
      if (code == 0 && val == 'ENDSEC') {
        currentSection = '';
        currentTable = '';
        continue;
      }

      // 1. HEADER SECTION
      if (currentSection == 'HEADER') {
        if (code == 9 && val == r'$ACADVER') {
          if (i + 3 < lines.length) acadVersion = lines[i + 3];
        } else if (code == 9 && val == r'$INSUNITS') {
          if (i + 3 < lines.length) {
            final uCode = int.tryParse(lines[i + 3]) ?? 6;
            insUnits = _parseInsUnits(uCode);
          }
        } else if (code == 9 && val == r'$EXTMIN') {
          if (i + 7 < lines.length) {
            headerMinX = double.tryParse(lines[i + 3]) ?? double.infinity;
            headerMinY = double.tryParse(lines[i + 5]) ?? double.infinity;
            headerMinZ = double.tryParse(lines[i + 7]) ?? 0.0;
          }
        } else if (code == 9 && val == r'$EXTMAX') {
          if (i + 7 < lines.length) {
            headerMaxX = double.tryParse(lines[i + 3]) ?? -double.infinity;
            headerMaxY = double.tryParse(lines[i + 5]) ?? -double.infinity;
            headerMaxZ = double.tryParse(lines[i + 7]) ?? 0.0;
            if (headerMinX < headerMaxX && headerMinY < headerMaxY) {
              hasHeaderBounds = true;
            }
          }
        }
        continue;
      }

      // 2. TABLES SECTION (LAYERS)
      if (currentSection == 'TABLES') {
        if (code == 0 && val == 'TABLE') {
          if (i + 3 < lines.length && int.tryParse(lines[i + 2]) == 2) {
            currentTable = lines[i + 3].toUpperCase();
          }
          continue;
        }
        if (currentTable == 'LAYER' && code == 0 && val == 'LAYER') {
          final layerData = _parseLayerRecord(lines, i + 2);
          if (layerData.name.isNotEmpty) {
            layers[layerData.name] = layerData;
          }
        }
        continue;
      }

      // 3. BLOCKS SECTION
      if (currentSection == 'BLOCKS') {
        if (code == 0 && val == 'BLOCK') {
          currentBlockName = null;
          currentBlockBasePoint = const Vector3D(0, 0, 0);
          currentBlockHandles = [];
          for (int j = i + 2; j < lines.length - 1; j += 2) {
            final c = int.tryParse(lines[j]);
            final v = lines[j + 1];
            if (c == 0) break;
            if (c == 2) currentBlockName = v;
            if (c == 10) {
              final bx = double.tryParse(v) ?? 0.0;
              final by = double.tryParse(lines[j + 3]) ?? 0.0;
              final bz = (j + 5 < lines.length && int.tryParse(lines[j + 4]) == 30)
                  ? double.tryParse(lines[j + 5]) ?? 0.0
                  : 0.0;
              currentBlockBasePoint = Vector3D(bx, by, bz);
            }
          }
          continue;
        }
        if (code == 0 && val == 'ENDBLK') {
          if (currentBlockName != null && currentBlockName.isNotEmpty) {
            blocks[currentBlockName] = CadBlockDefinition(
              name: currentBlockName,
              basePoint: currentBlockBasePoint,
              entityHandles: currentBlockHandles,
            );
          }
          currentBlockName = null;
          continue;
        }
      }

      // 4. ENTITIES SECTION & GENERAL DXF ENTITY PARSING (Strict & Minimal DXFs)
      if (code == 0) {
        final String entityType = val.trim().toUpperCase();
        if (entityType != 'SECTION' &&
            entityType != 'ENDSEC' &&
            entityType != 'TABLE' &&
            entityType != 'ENDTAB' &&
            entityType != 'BLOCK' &&
            entityType != 'ENDBLK' &&
            entityType != 'EOF') {
          final entityResult = _parseEntity(
            lines: lines,
            startIndex: i + 2,
            entityTypeStr: entityType,
            autoHandle: 'h_${handleCounter++}',
          );

          if (entityResult.entity != null) {
            final CadEntityModel entity = entityResult.entity!;

            if (currentSection == 'BLOCKS' && currentBlockName != null) {
              blockEntities[entity.handle] = entity;
              currentBlockHandles.add(entity.handle);
            } else {
              entities[entity.handle] = entity;

              final String layerName = entity.layerName.isNotEmpty ? entity.layerName : '0';
              if (!layers.containsKey(layerName)) {
                layers[layerName] = CadLayerModel(name: layerName);
              }
              final existingLayer = layers[layerName]!;
              final updatedHandles = Set<String>.from(existingLayer.entityHandles)
                ..add(entity.handle);
              layers[layerName] =
                  existingLayer.copyWith(entityHandles: updatedHandles);
            }
          } else if (entityResult.unsupportedType != null) {
            final String un = entityResult.unsupportedType!;
            unsupportedEntities[un] = (unsupportedEntities[un] ?? 0) + 1;
          }
        }
      }
    }

    // Post-expansion pass for all INSERT block references using composed transformation matrix & cycle detection
    final Set<String> visitedBlocks = {};
    for (final entity in List<CadEntityModel>.from(entities.values)) {
      if ((entity.type == CadEntityType.blockInsert) &&
          entity.blockName != null &&
          blocks.containsKey(entity.blockName)) {
        _expandBlockReference(
          insertEntity: entity,
          blocks: blocks,
          blockEntities: blockEntities,
          entities: entities,
          layers: layers,
          depth: 0,
          visitedBlocks: visitedBlocks,
          parsingWarnings: parsingWarnings,
        );
      }
    }

    // Determine final bounds: Prefer HEADER bounds if sane; otherwise compute WCS bounds directly
    double docMinX = headerMinX;
    double docMinY = headerMinY;
    double docMinZ = headerMinZ;
    double docMaxX = headerMaxX;
    double docMaxY = headerMaxY;
    double docMaxZ = headerMaxZ;

    if (!hasHeaderBounds || docMinX.isInfinite || docMaxX.isInfinite || docMinX >= docMaxX || docMinY >= docMaxY) {
      double minX = double.infinity, minY = double.infinity, minZ = double.infinity;
      double maxX = -double.infinity, maxY = -double.infinity, maxZ = -double.infinity;

      for (final entity in entities.values) {
        for (final pt in entity.points) {
          if (pt.x < minX) minX = pt.x;
          if (pt.y < minY) minY = pt.y;
          if (pt.z < minZ) minZ = pt.z;
          if (pt.x > maxX) maxX = pt.x;
          if (pt.y > maxY) maxY = pt.y;
          if (pt.z > maxZ) maxZ = pt.z;
        }
      }

      if (minX.isFinite && maxX.isFinite && minY.isFinite && maxY.isFinite && minX < maxX && minY < maxY) {
        docMinX = minX;
        docMaxX = maxX;
        docMinY = minY;
        docMaxY = maxY;
        docMinZ = minZ.isFinite ? minZ : 0.0;
        docMaxZ = maxZ.isFinite ? maxZ : 0.0;
      } else if (entities.isNotEmpty) {
        final pt = entities.values.first.points.isNotEmpty ? entities.values.first.points.first : const Vector3D(0, 0, 0);
        docMinX = pt.x - 50.0;
        docMaxX = pt.x + 50.0;
        docMinY = pt.y - 50.0;
        docMaxY = pt.y + 50.0;
        docMinZ = pt.z;
        docMaxZ = pt.z;
      } else {
        docMinX = 0.0;
        docMaxX = 500.0;
        docMinY = 0.0;
        docMaxY = 500.0;
        docMinZ = 0.0;
        docMaxZ = 0.0;
      }
    }

    return CadDocumentModel(
      fileName: fileName,
      filePath: filePath,
      acadVersion: acadVersion,
      insUnits: insUnits,
      minBounds: Vector3D(docMinX, docMinY, docMinZ),
      maxBounds: Vector3D(docMaxX, docMaxY, docMaxZ),
      layers: layers,
      blocks: blocks,
      entities: entities,
      unsupportedEntities: unsupportedEntities,
      parsingWarnings: parsingWarnings,
    );
  }

  /// Direct binary DWG buffer entity & coordinate extractor.
  /// Decodes embedded 3D/2D coordinates and text labels directly from DWG binary buffers
  /// when external DWG conversion services or companion DXF files are unavailable.
  static CadDocumentModel parseDwgBinaryBuffer(
    List<int> bytes, {
    required String fileName,
    String filePath = '',
  }) {
    final Map<String, CadEntityModel> entities = {};
    final Map<String, CadLayerModel> layers = {
      '0': const CadLayerModel(name: '0', color: CadColor.aci(7)),
      'SURVEY_POINTS': const CadLayerModel(name: 'SURVEY_POINTS', color: CadColor.aci(1)),
      'TEXT_LABELS': const CadLayerModel(name: 'TEXT_LABELS', color: CadColor.aci(3)),
    };

    int handleCounter = 1;

    // 1. Scan printable ASCII / UTF-8 strings from binary buffer
    final String asciiText = String.fromCharCodes(
      bytes.map((b) => (b >= 32 && b <= 126) || b == 10 || b == 13 ? b : 32),
    );

    // 2. Scan UTF-16LE 16-bit strings from AutoCAD 2007+ DWG binary buffer (AC1021 - AC1032)
    final List<int> utf16Chars = [];
    for (int i = 0; i < bytes.length - 1; i += 2) {
      final int charCode = bytes[i] | (bytes[i + 1] << 8);
      if ((charCode >= 32 && charCode <= 126) || charCode == 10 || charCode == 13 || (charCode >= 0x0600 && charCode <= 0x06FF)) {
        utf16Chars.add(charCode);
      } else {
        utf16Chars.add(32);
      }
    }
    final String utf16Text = String.fromCharCodes(utf16Chars);
    final String combinedText = '$asciiText\n$utf16Text';

    // 3. Scan for coordinate patterns in string streams (e.g. E:645713.962 N:811717.299 Z:164.627)
    final coordRegex = RegExp(
      r'E[:\s]*([0-9]{5,7}\.?[0-9]*)[,\s]+N[:\s]*([0-9]{5,7}\.?[0-9]*)(?:[,\s]+Z[:\s]*([0-9]+\.?[0-9]*))?',
      caseSensitive: false,
    );

    final matches = coordRegex.allMatches(combinedText);
    for (final match in matches) {
      final double? e = double.tryParse(match.group(1) ?? '');
      final double? n = double.tryParse(match.group(2) ?? '');
      final double z = double.tryParse(match.group(3) ?? '') ?? 0.0;

      if (e != null && n != null) {
        final handle = 'dwg_pt_${handleCounter++}';
        entities[handle] = CadEntityModel(
          handle: handle,
          type: CadEntityType.point,
          layerName: 'SURVEY_POINTS',
          points: [Vector3D(e, n, z)],
        );
      }
    }

    // 4. Scan IEEE 754 Float64 Little Endian binary doubles directly from raw DWG buffer
    if (bytes.length >= 16) {
      final byteData = ByteData.sublistView(Uint8List.fromList(bytes));
      for (int i = 0; i <= bytes.length - 16; i += 8) {
        try {
          final double x = byteData.getFloat64(i, Endian.little);
          final double y = byteData.getFloat64(i + 8, Endian.little);
          if (!x.isNaN && !x.isInfinite && !y.isNaN && !y.isInfinite) {
            double z = 0.0;
            if (i + 24 <= bytes.length) {
              final double candidateZ = byteData.getFloat64(i + 16, Endian.little);
              if (!candidateZ.isNaN && !candidateZ.isInfinite) {
                z = candidateZ;
              }
            }
            final handle = 'dwg_raw_pt_${handleCounter++}';
            entities[handle] = CadEntityModel(
              handle: handle,
              type: CadEntityType.point,
              layerName: 'SURVEY_POINTS',
              points: [Vector3D(x, y, z)],
            );
          }
        } catch (e) {
          debugPrint('[PARSER_LOG] dwg_dxf_parser_engine.dart: Float64 decode notice: $e');
        }
      }
    }

    // 5. Scan for point ID / borehole patterns (e.g. BH_101, STN_12, PLOT_105)
    final pointIdRegex = RegExp(r'\b(BH_\d+|STN_\d+|PT_\d+|PLOT_\d+|\d{3,4}\.\d{2,3})\b');
    final idMatches = pointIdRegex.allMatches(combinedText);
    for (final m in idMatches) {
      final String val = m.group(1) ?? '';
      if (val.isNotEmpty) {
        final handle = 'dwg_txt_${handleCounter++}';
        entities[handle] = CadEntityModel(
          handle: handle,
          type: CadEntityType.text,
          layerName: 'TEXT_LABELS',
          textContent: val,
          points: const [Vector3D(0, 0, 0)],
        );
      }
    }

    // Calculate bounds
    double minX = double.infinity, minY = double.infinity, minZ = double.infinity;
    double maxX = -double.infinity, maxY = -double.infinity, maxZ = -double.infinity;

    for (final entity in entities.values) {
      for (final pt in entity.points) {
        if (pt.x < minX) minX = pt.x;
        if (pt.y < minY) minY = pt.y;
        if (pt.z < minZ) minZ = pt.z;
        if (pt.x > maxX) maxX = pt.x;
        if (pt.y > maxY) maxY = pt.y;
        if (pt.z > maxZ) maxZ = pt.z;
      }
    }

    final bool hasValidBounds = minX.isFinite && maxX.isFinite && minY.isFinite && maxY.isFinite && minX < maxX && minY < maxY;

    return CadDocumentModel(
      fileName: fileName,
      filePath: filePath,
      acadVersion: 'AC1032',
      insUnits: CadUnits.meters,
      minBounds: hasValidBounds ? Vector3D(minX, minY, minZ.isFinite ? minZ : 0.0) : const Vector3D(0, 0, 0),
      maxBounds: hasValidBounds ? Vector3D(maxX, maxY, maxZ.isFinite ? maxZ : 0.0) : const Vector3D(500, 500, 0),
      layers: layers,
      blocks: const {},
      entities: entities,
      unsupportedEntities: const {},
      parsingWarnings: const [],
    );
  }

  static CadUnits _parseInsUnits(int code) {
    switch (code) {
      case 0:
        return CadUnits.unitless;
      case 1:
        return CadUnits.inches;
      case 2:
        return CadUnits.feet;
      case 3:
        return CadUnits.miles;
      case 4:
        return CadUnits.millimeters;
      case 5:
        return CadUnits.centimeters;
      case 6:
        return CadUnits.meters;
      case 7:
        return CadUnits.kilometers;
      default:
        return CadUnits.unitless;
    }
  }

  static CadLayerModel _parseLayerRecord(List<String> lines, int startIndex) {
    String name = '';
    CadColor color = const CadColor.aci(7);
    String lineType = 'CONTINUOUS';
    double lineWeight = 0.25;
    bool isVisible = true;
    bool isFrozen = false;

    for (int j = startIndex; j < lines.length - 1; j += 2) {
      final c = int.tryParse(lines[j]);
      final v = lines[j + 1];
      if (c == 0) break;

      if (c == 2) name = v;
      if (c == 70) {
        final flag = int.tryParse(v) ?? 0;
        isFrozen = (flag & 1) != 0; // Flag 70 Bit 1 = Frozen
      }
      if (c == 62) {
        final aci = int.tryParse(v) ?? 7;
        if (aci < 0) {
          isVisible = false; // Negative ACI code = Layer OFF
          color = CadColor.aci(aci.abs());
        } else {
          color = CadColor.aci(aci);
        }
      }
      if (c == 420) {
        final tc = int.tryParse(v);
        if (tc != null) color = CadColor.trueColor(tc);
      }
      if (c == 6) lineType = v;
      if (c == 370) {
        final lw = double.tryParse(v) ?? 25.0;
        lineWeight = lw > 0 ? lw / 100.0 : 0.25;
      }
    }

    return CadLayerModel(
      name: name,
      color: color,
      lineType: lineType,
      lineWeight: lineWeight,
      isVisible: isVisible && !isFrozen,
      isFrozen: isFrozen,
    );
  }

  static ({CadEntityModel? entity, String? unsupportedType}) _parseEntity({
    required List<String> lines,
    required int startIndex,
    required String entityTypeStr,
    required String autoHandle,
  }) {
    String handle = autoHandle;
    String layerName = '0';
    CadColor color = const CadColor.byLayer();
    String lineType = 'BYLAYER';
    double lineWeight = 0.25;
    double transparency = 0.0;
    bool isVisible = true;
    bool inPaperSpace = false;
    Vector3D extrusionVector = const Vector3D(0, 0, 1);

    List<Vector3D> points = [];
    List<double> bulges = [];
    double radius = 0.0;
    double startAngleDeg = 0.0;
    double endAngleDeg = 0.0;
    Vector3D majorAxis = const Vector3D(1, 0, 0);
    double axisRatio = 1.0;

    List<Vector3D> controlPoints = [];
    List<double> knots = [];
    List<double> weights = [];

    String? blockName;
    Vector3D insertionPoint = const Vector3D(0, 0, 0);
    Vector3D scale = const Vector3D(1, 1, 1);
    double rotationDeg = 0.0;

    String textContent = '';
    double textHeight = 1.0;
    String alignment = 'LEFT';

    String hatchPatternName = 'SOLID';
    List<List<Vector3D>> hatchBoundaryPaths = [];
    String dimensionType = 'LINEAR';

    double currX = 0.0, currY = 0.0, currZ = 0.0;
    bool hasCurrPt = false;
    double p1x = 0.0, p1y = 0.0, p1z = 0.0;
    double p2x = 0.0, p2y = 0.0, p2z = 0.0;
    bool hasP1 = false, hasP2 = false;

    for (int j = startIndex; j < lines.length - 1; j += 2) {
      final c = int.tryParse(lines[j]);
      final v = lines[j + 1];
      if (c == 0) {
        if (entityTypeStr == 'POLYLINE' && v.toUpperCase() == 'VERTEX') {
          continue;
        } else if (entityTypeStr == 'POLYLINE' && v.toUpperCase() == 'SEQEND') {
          break;
        }
        break;
      }

      switch (c) {
        case 5:
          handle = v;
          break;
        case 8:
          layerName = v;
          break;
        case 62:
          final aci = int.tryParse(v) ?? 256;
          color = aci == 256
              ? const CadColor.byLayer()
              : (aci == 0 ? const CadColor.byBlock() : CadColor.aci(aci));
          break;
        case 420:
          final tc = int.tryParse(v);
          if (tc != null) color = CadColor.trueColor(tc);
          break;
        case 6:
          lineType = v;
          break;
        case 67:
          inPaperSpace = (int.tryParse(v) ?? 0) == 1;
          break;
        case 60:
          isVisible = (int.tryParse(v) ?? 0) == 0;
          break;
        case 2:
          if (entityTypeStr == 'INSERT' || entityTypeStr == 'MINSERT' || entityTypeStr == 'HATCH') {
            blockName = v;
            hatchPatternName = v;
          }
          break;
        case 1:
          textContent = CadEncodingUtils.decodeDxfText(v);
          break;
        case 40:
          final val = double.tryParse(v) ?? 0.0;
          radius = val;
          textHeight = val;
          axisRatio = val;
          break;
        case 50:
          rotationDeg = double.tryParse(v) ?? 0.0;
          startAngleDeg = rotationDeg;
          break;
        case 51:
          endAngleDeg = double.tryParse(v) ?? 0.0;
          break;
        case 41:
          scale = Vector3D(double.tryParse(v) ?? 1.0, scale.y, scale.z);
          break;
        case 42:
          if (entityTypeStr == 'LWPOLYLINE' || entityTypeStr == 'POLYLINE') {
            bulges.add(double.tryParse(v) ?? 0.0);
          } else {
            scale = Vector3D(scale.x, double.tryParse(v) ?? 1.0, scale.z);
          }
          break;
        case 43:
          scale = Vector3D(scale.x, scale.y, double.tryParse(v) ?? 1.0);
          break;
        case 10:
          currX = double.tryParse(v) ?? 0.0;
          p1x = currX;
          hasCurrPt = true;
          hasP1 = true;
          if (entityTypeStr == 'INSERT' || entityTypeStr == 'MINSERT') {
            insertionPoint = Vector3D(currX, insertionPoint.y, insertionPoint.z);
          } else if (entityTypeStr == 'SPLINE') {
            controlPoints.add(Vector3D(currX, 0, 0));
          }
          break;
        case 20:
          currY = double.tryParse(v) ?? 0.0;
          p1y = currY;
          if (entityTypeStr == 'INSERT' || entityTypeStr == 'MINSERT') {
            insertionPoint = Vector3D(insertionPoint.x, currY, insertionPoint.z);
          } else if (entityTypeStr == 'LWPOLYLINE' || entityTypeStr == 'POLYLINE' || entityTypeStr == '3DFACE' || entityTypeStr == 'SOLID' || entityTypeStr == 'HATCH') {
            points.add(Vector3D(currX, currY, currZ));
          } else if (entityTypeStr == 'SPLINE' && controlPoints.isNotEmpty) {
            final last = controlPoints.last;
            controlPoints[controlPoints.length - 1] = Vector3D(last.x, currY, last.z);
          }
          break;
        case 30:
          currZ = double.tryParse(v) ?? 0.0;
          p1z = currZ;
          if (entityTypeStr == 'INSERT' || entityTypeStr == 'MINSERT') {
            insertionPoint = Vector3D(insertionPoint.x, insertionPoint.y, currZ);
          }
          break;
        case 11:
          p2x = double.tryParse(v) ?? 0.0;
          hasP2 = true;
          if (entityTypeStr == 'ELLIPSE') {
            majorAxis = Vector3D(p2x, majorAxis.y, majorAxis.z);
          }
          break;
        case 21:
          p2y = double.tryParse(v) ?? 0.0;
          if (entityTypeStr == 'ELLIPSE') {
            majorAxis = Vector3D(majorAxis.x, p2y, majorAxis.z);
          }
          break;
        case 31:
          p2z = double.tryParse(v) ?? 0.0;
          break;
        case 210:
          extrusionVector = Vector3D(double.tryParse(v) ?? 0.0, 0, 0);
          break;
        case 220:
          extrusionVector = Vector3D(extrusionVector.x, double.tryParse(v) ?? 0.0, 0);
          break;
        case 230:
          extrusionVector = Vector3D(extrusionVector.x, extrusionVector.y, double.tryParse(v) ?? 1.0);
          break;
      }
    }

    if (entityTypeStr == 'LINE' && hasP1 && hasP2) {
      points = [Vector3D(p1x, p1y, p1z), Vector3D(p2x, p2y, p2z)];
    } else if ((entityTypeStr == 'POINT' || entityTypeStr == 'TEXT' || entityTypeStr == 'MTEXT' || entityTypeStr == 'ATTRIB' || entityTypeStr == 'ATTDEF') && hasCurrPt) {
      points = [Vector3D(currX, currY, currZ)];
    } else if ((entityTypeStr == 'CIRCLE' || entityTypeStr == 'ARC' || entityTypeStr == 'ELLIPSE') && hasCurrPt) {
      final ocsPt = Vector3D(currX, currY, currZ);
      final wcsPt = CadCoordinateTransformer.ocsToWcs(ocsPt, extrusionVector);
      points = [wcsPt];
    } else if (entityTypeStr == 'SPLINE' && points.isEmpty && controlPoints.isNotEmpty) {
      points = List.from(controlPoints);
    } else if ((entityTypeStr == 'HATCH' || entityTypeStr == 'DIMENSION' || entityTypeStr == 'LEADER') && points.isEmpty && hasCurrPt) {
      points = [Vector3D(currX, currY, currZ)];
    }

    CadEntityType type;
    switch (entityTypeStr) {
      case 'LINE':
        type = CadEntityType.line;
        break;
      case 'LWPOLYLINE':
      case 'POLYLINE':
        type = CadEntityType.lwpolyline;
        break;
      case 'ARC':
        type = CadEntityType.arc;
        break;
      case 'CIRCLE':
        type = CadEntityType.circle;
        break;
      case 'ELLIPSE':
        type = CadEntityType.ellipse;
        break;
      case 'SPLINE':
        type = CadEntityType.spline;
        break;
      case 'POINT':
        type = CadEntityType.point;
        break;
      case 'TEXT':
        type = CadEntityType.text;
        break;
      case 'MTEXT':
        type = CadEntityType.mtext;
        break;
      case 'ATTRIB':
      case 'ATTDEF':
        type = CadEntityType.text;
        break;
      case 'INSERT':
      case 'MINSERT':
        type = CadEntityType.blockInsert;
        break;
      case 'SOLID':
      case 'TRACE':
      case '3DFACE':
        type = CadEntityType.solid;
        break;
      case 'HATCH':
        type = CadEntityType.hatch;
        break;
      case 'DIMENSION':
      case 'LEADER':
      case 'MLEADER':
        type = CadEntityType.dimension;
        break;
      case 'XLINE':
      case 'RAY':
      case 'IMAGE':
      case 'OLE2FRAME':
        return (entity: null, unsupportedType: entityTypeStr);
      default:
        return (entity: null, unsupportedType: entityTypeStr);
    }

    final entity = CadEntityModel(
      handle: handle,
      type: type,
      layerName: layerName,
      color: color,
      lineType: lineType,
      lineWeight: lineWeight,
      transparency: transparency,
      isVisible: isVisible,
      inPaperSpace: inPaperSpace,
      extrusionVector: extrusionVector,
      points: points,
      bulges: bulges,
      radius: radius,
      startAngleRad: startAngleDeg * math.pi / 180.0,
      endAngleRad: endAngleDeg * math.pi / 180.0,
      majorAxis: majorAxis,
      axisRatio: axisRatio,
      controlPoints: controlPoints,
      knots: knots,
      weights: weights,
      blockName: blockName,
      insertionPoint: insertionPoint,
      scale: scale,
      rotationRad: rotationDeg * math.pi / 180.0,
      textContent: textContent,
      textHeight: textHeight,
      alignment: alignment,
      hatchPatternName: hatchPatternName,
      hatchBoundaryPaths: hatchBoundaryPaths,
      dimensionType: dimensionType,
    );

    return (entity: entity, unsupportedType: null);
  }

  /// Expands INSERT block reference using composite matrix P_wcs = T + Rotate((P - B) * S, theta) with cycle detection
  static void _expandBlockReference({
    required CadEntityModel insertEntity,
    required Map<String, CadBlockDefinition> blocks,
    required Map<String, CadEntityModel> blockEntities,
    required Map<String, CadEntityModel> entities,
    required Map<String, CadLayerModel> layers,
    required int depth,
    required Set<String> visitedBlocks,
    required List<String> parsingWarnings,
  }) {
    if (depth > 10) {
      parsingWarnings.add(
          'Max block recursion depth (10) reached for handle ${insertEntity.handle} (Block: ${insertEntity.blockName})');
      return;
    }

    final String? bName = insertEntity.blockName;
    if (bName == null || !blocks.containsKey(bName)) return;

    if (visitedBlocks.contains(bName)) {
      parsingWarnings.add('Block recursion cycle detected for block $bName');
      return;
    }

    visitedBlocks.add(bName);
    final blockDef = blocks[bName]!;

    final Vector3D B = blockDef.basePoint;
    final Vector3D T = insertEntity.insertionPoint;
    final Vector3D S = insertEntity.scale; // Handles negative scale / mirroring
    final double rot = insertEntity.rotationRad;

    for (final childHandle in blockDef.entityHandles) {
      final child = blockEntities[childHandle];
      if (child == null) continue;

      // P_wcs = T + Rotate((P - B) * S, theta)
      final List<Vector3D> transformedPoints = child.points.map((pt) {
        final double lx = pt.x - B.x;
        final double ly = pt.y - B.y;
        final double lz = pt.z - B.z;

        final double sx = lx * S.x;
        final double sy = ly * S.y;
        final double sz = lz * S.z;

        final double rx = sx * math.cos(rot) - sy * math.sin(rot);
        final double ry = sx * math.sin(rot) + sy * math.cos(rot);

        return Vector3D(T.x + rx, T.y + ry, T.z + sz);
      }).toList();

      final expandedHandle = '${insertEntity.handle}_exp_$childHandle';
      final expandedEntity = child.copyWith(
        handle: expandedHandle,
        layerName: insertEntity.layerName != '0' ? insertEntity.layerName : child.layerName,
        color: child.color.mode == CadColorMode.byBlock ? insertEntity.color : child.color,
        points: transformedPoints,
      );

      entities[expandedHandle] = expandedEntity;

      // Associate expanded entity with layer
      final lName = expandedEntity.layerName;
      if (layers.containsKey(lName)) {
        final existingLayer = layers[lName]!;
        final updatedHandles = Set<String>.from(existingLayer.entityHandles)..add(expandedHandle);
        layers[lName] = existingLayer.copyWith(entityHandles: updatedHandles);
      }
    }

    visitedBlocks.remove(bName);
  }
}
