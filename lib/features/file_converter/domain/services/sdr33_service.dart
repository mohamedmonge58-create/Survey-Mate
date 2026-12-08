import 'dart:math' as math;
import '../models/file_converter_models.dart';

class SDR33Service {
  /// Parses SDR33 (Sokkia SDR2x/33) fixed-width survey data.
  /// Specification Source: Sokkia SDR33 80-Column Fixed-Width Record Format.
  static ParsedSurveyData parseSDR33(String content) {
    final List<String> lines = content.split(RegExp(r'\r?\n'));

    SDRHeader header = const SDRHeader(
      jobName: 'JOB',
      instrument: 'SDR33',
      version: 'V04',
      angleUnits: 'DEG',
      distanceUnits: 'M',
    );

    final List<SurveyPoint> points = [];
    final List<SDRStation> stations = [];
    final List<SDRObservation> observations = [];
    final List<String> unknownRecords = [];

    for (final rawLine in lines) {
      if (rawLine.trim().isEmpty) continue;

      if (rawLine.length < 4) {
        unknownRecords.add(rawLine);
        continue;
      }

      final String recType = rawLine.substring(0, 4);

      switch (recType) {
        case '00NM':
          {
            final String jobName = rawLine.length >= 30
                ? rawLine.substring(30, math.min(rawLine.length, 46)).trim()
                : 'JOB';
            final String angUnitChar =
                rawLine.length >= 13 ? rawLine.substring(12, 13) : '1';
            final String distUnitChar =
                rawLine.length >= 17 ? rawLine.substring(16, 17) : '1';

            String angUnit = 'DEG';
            if (angUnitChar == '2') angUnit = 'GON';
            if (angUnitChar == '3') angUnit = 'MIL';

            String distUnit = 'M';
            if (distUnitChar == '2') distUnit = 'FT';

            header = SDRHeader(
              jobName: jobName.isNotEmpty ? jobName : 'JOB',
              instrument: 'SDR33',
              version: 'V04',
              angleUnits: angUnit,
              distanceUnits: distUnit,
              rawRecord: rawLine,
            );
            break;
          }

        case '01NM':
          {
            final String jobName = rawLine.length >= 4
                ? rawLine.substring(4, math.min(rawLine.length, 20)).trim()
                : '';
            if (jobName.isNotEmpty) {
              header = SDRHeader(
                jobName: jobName,
                instrument: header.instrument,
                version: header.version,
                angleUnits: header.angleUnits,
                distanceUnits: header.distanceUnits,
                rawRecord: header.rawRecord,
              );
            }
            break;
          }

        case '02TP':
        case '02ST':
          {
            final String pointId = rawLine.length >= 4
                ? rawLine.substring(4, math.min(rawLine.length, 20)).trim()
                : '';
            final double? northing = rawLine.length >= 20
                ? double.tryParse(
                    rawLine.substring(20, math.min(rawLine.length, 36)).trim())
                : null;
            final double? easting = rawLine.length >= 36
                ? double.tryParse(
                    rawLine.substring(36, math.min(rawLine.length, 52)).trim())
                : null;
            final double elevation = rawLine.length >= 52
                ? double.tryParse(rawLine
                        .substring(52, math.min(rawLine.length, 68))
                        .trim()) ??
                    0.0
                : 0.0;
            final String code = rawLine.length >= 68
                ? rawLine.substring(68, math.min(rawLine.length, 80)).trim()
                : 'STN';

            if (pointId.isNotEmpty && northing != null && easting != null) {
              stations.add(
                SDRStation(
                  pointId: pointId,
                  northing: northing,
                  easting: easting,
                  elevation: elevation,
                  code: code,
                  rawRecord: rawLine,
                ),
              );

              if (!points.any((p) => p.id == pointId)) {
                points.add(
                  SurveyPoint(
                    id: pointId,
                    northing: northing,
                    easting: easting,
                    elevation: elevation,
                    code: code.isNotEmpty ? code : 'STN',
                    rawRecord: rawLine,
                  ),
                );
              }
            }
            break;
          }

        case '08KI':
        case '08POS':
        case '08TP':
          {
            final String pointId = rawLine.length >= 4
                ? rawLine.substring(4, math.min(rawLine.length, 20)).trim()
                : '';
            final double? val1 = rawLine.length >= 20
                ? double.tryParse(
                    rawLine.substring(20, math.min(rawLine.length, 36)).trim())
                : null;
            final double? val2 = rawLine.length >= 36
                ? double.tryParse(
                    rawLine.substring(36, math.min(rawLine.length, 52)).trim())
                : null;
            final double elevation = rawLine.length >= 52
                ? double.tryParse(rawLine
                        .substring(52, math.min(rawLine.length, 68))
                        .trim()) ??
                    0.0
                : 0.0;
            final String code = rawLine.length >= 68
                ? rawLine.substring(68, math.min(rawLine.length, 84)).trim()
                : '';

            if (pointId.isNotEmpty && val1 != null && val2 != null) {
              double easting = val2;
              double northing = val1;

              // Check if val1 is Easting (100k-900k) and val2 is Northing (> 100k)
              if (val1 >= 100000 && val1 <= 900000 && val2 >= 100000) {
                easting = val1;
                northing = val2;
              }

              points.add(
                SurveyPoint(
                  id: pointId,
                  northing: northing,
                  easting: easting,
                  elevation: elevation,
                  code: code,
                  rawRecord: rawLine,
                ),
              );
            }
            break;
          }

        case '09F1':
        case '09F2':
        case '09MC':
          {
            final String stationId = rawLine.length >= 4
                ? rawLine.substring(4, math.min(rawLine.length, 20)).trim()
                : '';
            final String targetId = rawLine.length >= 20
                ? rawLine.substring(20, math.min(rawLine.length, 36)).trim()
                : '';
            final double? slopeDist = rawLine.length >= 36
                ? double.tryParse(
                    rawLine.substring(36, math.min(rawLine.length, 52)).trim())
                : null;
            final double? vertAng = rawLine.length >= 52
                ? double.tryParse(
                    rawLine.substring(52, math.min(rawLine.length, 68)).trim())
                : null;
            final double? horizAng = rawLine.length >= 68
                ? double.tryParse(
                    rawLine.substring(68, math.min(rawLine.length, 84)).trim())
                : null;
            final String? code = rawLine.length >= 84
                ? rawLine.substring(84, math.min(rawLine.length, 100)).trim()
                : null;

            observations.add(
              SDRObservation(
                stationId: stationId,
                targetId: targetId,
                slopeDistance: slopeDist,
                verticalAngle: vertAng,
                horizontalAngle: horizAng,
                code: code,
                rawRecord: rawLine,
              ),
            );
            break;
          }

        default:
          {
            unknownRecords.add(rawLine);
            break;
          }
      }
    }

    return ParsedSurveyData(
      header: header,
      points: points,
      stations: stations,
      observations: observations,
      unknownRecords: unknownRecords,
    );
  }

  /// Writes points and header into Sokkia SDR33 80-column fixed-width format.
  static String writeSDR33(
    List<SurveyPoint> points, {
    SDRHeader? header,
    List<String> unknownRecords = const [],
  }) {
    final List<String> lines = [];

    final String jobName =
        (header?.jobName ?? 'JOB').padRight(16, ' ').substring(0, 16);
    final String angUnit = header?.angleUnits == 'GON'
        ? '2'
        : (header?.angleUnits == 'MIL' ? '3' : '1');
    final String distUnit = header?.distanceUnits == 'FT' ? '2' : '1';

    // 00NM Header
    lines.add(
      '00NMSDR33 V04-04.01 11${angUnit.padLeft(2, '0')}${distUnit.padLeft(2, '0')}0101$jobName',
    );

    // 01NM Job Description Header
    lines.add('01NM$jobName');

    // 08KI Coordinates Records
    for (final pt in points) {
      final String ptId = pt.id.padRight(16, ' ').substring(0, 16);
      final String north = pt.northing.toStringAsFixed(4).padLeft(16, ' ');
      final String east = pt.easting.toStringAsFixed(4).padLeft(16, ' ');
      final String elev = pt.elevation.toStringAsFixed(4).padLeft(16, ' ');
      final String code = pt.code.padRight(16, ' ').substring(0, 16);

      lines.add('08KI$ptId$north$east$elev$code');
    }

    // Preserve unknown records
    for (final unk in unknownRecords) {
      lines.add(unk);
    }

    return '${lines.join('\r\n')}\r\n';
  }
}
