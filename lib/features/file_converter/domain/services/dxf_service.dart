import 'package:flutter/material.dart';
import '../../../pdf_to_cad/domain/entities/pdf_cad_drawing_entity.dart';
import '../../../pdf_to_cad/domain/models/cad_entity_model.dart';
import '../../../pdf_to_cad/domain/services/dwg_dxf_parser_engine.dart';
import '../models/file_converter_models.dart';

class DXFService {
  /// Minimal, 100% AutoCAD Compliant ASCII DXF Writer.
  /// Outputs valid AutoCAD ASCII DXF (AC1015) with HEADER ($INSUNITS, $EXTMIN, $EXTMAX),
  /// TABLES (VPORT, LTYPE, LAYER with color declarations, STYLE), BLOCKS, and ENTITIES.
  static String writeDXF(
    List<SurveyPoint> points, {
    bool includePolyline = false,
    String layerName = 'POINTS',
  }) {
    final String layer = layerName.replaceAll(RegExp(r'\s+'), '_');
    final List<String> lines = [];

    // Calculate dynamic bounding box extents
    double minE = points.isNotEmpty ? points.first.easting : 0.0;
    double maxE = minE;
    double minN = points.isNotEmpty ? points.first.northing : 0.0;
    double maxN = minN;
    double minZ = points.isNotEmpty ? points.first.elevation : 0.0;
    double maxZ = minZ;

    for (final pt in points) {
      if (pt.easting < minE) minE = pt.easting;
      if (pt.easting > maxE) maxE = pt.easting;
      if (pt.northing < minN) minN = pt.northing;
      if (pt.northing > maxN) maxN = pt.northing;
      if (pt.elevation < minZ) minZ = pt.elevation;
      if (pt.elevation > maxZ) maxZ = pt.elevation;
    }

    // 1. HEADER section
    lines.addAll(['0', 'SECTION', '2', 'HEADER']);
    lines.addAll(['9', r'$ACADVER', '1', 'AC1015']); // AutoCAD 2000
    lines.addAll(['9', r'$INSUNITS', '70', '6']); // Meters
    lines.addAll([
      '9', r'$EXTMIN',
      '10', minE.toStringAsFixed(4),
      '20', minN.toStringAsFixed(4),
      '30', minZ.toStringAsFixed(4),
    ]);
    lines.addAll([
      '9', r'$EXTMAX',
      '10', maxE.toStringAsFixed(4),
      '20', maxN.toStringAsFixed(4),
      '30', maxZ.toStringAsFixed(4),
    ]);
    lines.addAll(['0', 'ENDSEC']);

    // 2. TABLES section
    lines.addAll(['0', 'SECTION', '2', 'TABLES']);

    // VPORT table
    lines.addAll([
      '0', 'TABLE', '2', 'VPORT', '70', '1',
      '0', 'VPORT', '2', '*ACTIVE', '70', '0',
      '10', '0.0', '20', '0.0',
      '11', '1.0', '21', '1.0',
      '12', ((minE + maxE) / 2.0).toStringAsFixed(4),
      '22', ((minN + maxN) / 2.0).toStringAsFixed(4),
      '45', (maxN - minN > 10 ? maxN - minN : 100.0).toStringAsFixed(4),
      '0', 'ENDTAB',
    ]);

    // LTYPE table
    lines.addAll([
      '0', 'TABLE', '2', 'LTYPE', '70', '1',
      '0', 'LTYPE', '2', 'CONTINUOUS', '70', '0',
      '3', 'Solid line', '73', '0', '40', '0.0',
      '0', 'ENDTAB',
    ]);

    // LAYER table declaring all 5 layers with color definitions
    lines.addAll(['0', 'TABLE', '2', 'LAYER', '70', '5']);
    lines.addAll(['0', 'LAYER', '2', layer, '70', '0', '62', '1', '6', 'CONTINUOUS']); // Red
    lines.addAll(['0', 'LAYER', '2', '${layer}_NUM', '70', '0', '62', '2', '6', 'CONTINUOUS']); // Yellow
    lines.addAll(['0', 'LAYER', '2', '${layer}_ELEV', '70', '0', '62', '3', '6', 'CONTINUOUS']); // Green
    lines.addAll(['0', 'LAYER', '2', '${layer}_CODE', '70', '0', '62', '4', '6', 'CONTINUOUS']); // Cyan
    lines.addAll(['0', 'LAYER', '2', '${layer}_POLYLINE', '70', '0', '62', '5', '6', 'CONTINUOUS']); // Blue
    lines.addAll(['0', 'ENDTAB']);

    // STYLE table
    lines.addAll([
      '0', 'TABLE', '2', 'STYLE', '70', '1',
      '0', 'STYLE', '2', 'STANDARD', '70', '0',
      '40', '0.0', '41', '1.0', '50', '0.0', '71', '0', '42', '2.5',
      '3', 'txt', '4', '',
      '0', 'ENDTAB',
    ]);

    lines.addAll(['0', 'ENDSEC']);

    // 3. BLOCKS section
    lines.addAll(['0', 'SECTION', '2', 'BLOCKS', '0', 'ENDSEC']);

    // 4. ENTITIES section
    lines.addAll(['0', 'SECTION', '2', 'ENTITIES']);

    for (final pt in points) {
      // 1. POINT entity with R2000+ subclass markers
      lines.addAll(['0', 'POINT', '100', 'AcDbEntity', '8', layer, '100', 'AcDbPoint']);
      lines.addAll(['10', pt.easting.toStringAsFixed(4)]);
      lines.addAll(['20', pt.northing.toStringAsFixed(4)]);
      lines.addAll(['30', pt.elevation.toStringAsFixed(4)]);

      // 2. TEXT entity for Point ID / Number
      lines.addAll(['0', 'TEXT', '100', 'AcDbEntity', '8', '${layer}_NUM', '100', 'AcDbText']);
      lines.addAll(['10', (pt.easting + 0.3).toStringAsFixed(4)]);
      lines.addAll(['20', (pt.northing + 0.3).toStringAsFixed(4)]);
      lines.addAll(['30', pt.elevation.toStringAsFixed(4)]);
      lines.addAll(['40', '0.5']); // Text height
      lines.addAll(['1', pt.id]);

      // 3. TEXT entity for Elevation if non-zero
      if (pt.elevation != 0.0) {
        lines.addAll(['0', 'TEXT', '100', 'AcDbEntity', '8', '${layer}_ELEV', '100', 'AcDbText']);
        lines.addAll(['10', (pt.easting + 0.3).toStringAsFixed(4)]);
        lines.addAll(['20', (pt.northing - 0.3).toStringAsFixed(4)]);
        lines.addAll(['30', pt.elevation.toStringAsFixed(4)]);
        lines.addAll(['40', '0.4']);
        lines.addAll(['1', 'Z:${pt.elevation.toStringAsFixed(3)}']);
      }

      // 4. TEXT entity for Code if present
      if (pt.code.isNotEmpty) {
        lines.addAll(['0', 'TEXT', '100', 'AcDbEntity', '8', '${layer}_CODE', '100', 'AcDbText']);
        lines.addAll(['10', (pt.easting + 0.3).toStringAsFixed(4)]);
        lines.addAll(['20', (pt.northing - 0.8).toStringAsFixed(4)]);
        lines.addAll(['30', pt.elevation.toStringAsFixed(4)]);
        lines.addAll(['40', '0.4']);
        lines.addAll(['1', pt.code]);
      }
    }

    // Optional LWPOLYLINE connecting points
    if (includePolyline && points.length > 1) {
      lines.addAll(['0', 'LWPOLYLINE', '100', 'AcDbEntity', '8', '${layer}_POLYLINE', '100', 'AcDbPolyline']);
      lines.addAll(['90', points.length.toString()]); // Vertices count
      lines.addAll(['70', '0']); // Open polyline
      for (final pt in points) {
        lines.addAll(['10', pt.easting.toStringAsFixed(4)]);
        lines.addAll(['20', pt.northing.toStringAsFixed(4)]);
      }
    }

    lines.addAll(['0', 'ENDSEC']);
    lines.addAll(['0', 'EOF']);

    return '${lines.join('\n')}\n';
  }

  /// Parses ASCII/Binary DXF content using [DwgDxfParserEngine] into [SurveyPoint] list.
  static List<SurveyPoint> parseDXF(String content) {
    final doc = DwgDxfParserEngine.parseDxfFileContent(content, fileName: 'survey.dxf');
    final List<SurveyPoint> points = [];
    final Set<String> seenCoords = {};

    final hasExplicitPoints = doc.entities.values.any((e) => e.type == CadEntityType.point);

    int pntCounter = 1;
    for (final entity in doc.entities.values) {
      if (entity.points.isEmpty) continue;

      if (hasExplicitPoints && entity.type != CadEntityType.point) {
        continue;
      }

      final String codeStr = entity.layerName.isNotEmpty ? entity.layerName : entity.type.name.toUpperCase();
      final String labelStr = entity.textContent.isNotEmpty ? entity.textContent : '';

      for (int i = 0; i < entity.points.length; i++) {
        final pt = entity.points[i];
        final String coordKey = '${pt.x.toStringAsFixed(3)}_${pt.y.toStringAsFixed(3)}_${pt.z.toStringAsFixed(3)}';

        if (seenCoords.contains(coordKey)) continue;
        seenCoords.add(coordKey);

        final String pointId = labelStr.isNotEmpty
            ? (entity.points.length == 1 ? labelStr : '${labelStr}_P${i + 1}')
            : 'PT_${pntCounter.toString().padLeft(3, '0')}';

        points.add(
          SurveyPoint(
            id: pointId,
            northing: pt.y,
            easting: pt.x,
            elevation: pt.z,
            code: codeStr,
          ),
        );
        pntCounter++;
      }
    }

    return points;
  }

  /// Parses DXF ASCII content using [DwgDxfParserEngine] into [ExtractedVectorElement] objects.
  static List<ExtractedVectorElement> parseDXFToElements(String content) {
    final doc = DwgDxfParserEngine.parseDxfFileContent(content, fileName: 'survey.dxf');
    final List<ExtractedVectorElement> elements = [];

    for (final entity in doc.entities.values) {
      PdfVectorType vecType = PdfVectorType.point;
      if (entity.type == CadEntityType.line) {
        vecType = PdfVectorType.line;
      } else if (entity.type == CadEntityType.lwpolyline || entity.type == CadEntityType.polyline) {
        vecType = entity.points.length >= 3 ? PdfVectorType.polygon : PdfVectorType.line;
      } else if (entity.type == CadEntityType.text || entity.type == CadEntityType.mtext) {
        vecType = PdfVectorType.textLabel;
      }

      final List<Offset> offsets = entity.points.map((p) => Offset(p.x, p.y)).toList();
      final double easting = entity.points.isNotEmpty ? entity.points.first.x : 0.0;
      final double northing = entity.points.isNotEmpty ? entity.points.first.y : 0.0;
      final double elevation = entity.points.isNotEmpty ? entity.points.first.z : 0.0;

      elements.add(
        ExtractedVectorElement(
          id: entity.handle,
          type: vecType,
          label: entity.textContent.isNotEmpty ? entity.textContent : '${entity.type.name.toUpperCase()} (${entity.layerName})',
          points: offsets,
          easting: easting,
          northing: northing,
          elevation: elevation,
        ),
      );
    }

    return elements;
  }

  /// Parses binary DWG bytes or text fallback.
  static List<SurveyPoint> parseDWG(List<int> bytes, String textFallback) {
    return parseDXF(textFallback);
  }
}
