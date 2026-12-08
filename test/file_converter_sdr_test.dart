import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_mate/features/file_converter/domain/models/file_converter_models.dart';
import 'package:survey_mate/features/file_converter/domain/services/sdr33_service.dart';

void main() {
  group('SDR33 Parser and Writer Unit Tests', () {
    const List<SurveyPoint> testPoints = [
      SurveyPoint(
        id: 'STN001',
        northing: 1000.0,
        easting: 2000.0,
        elevation: 100.0,
        code: 'STN',
      ),
      SurveyPoint(
        id: 'PT001',
        northing: 1010.5,
        easting: 2015.25,
        elevation: 102.5,
        code: 'TRE',
      ),
      SurveyPoint(
        id: 'PT002',
        northing: 1025.75,
        easting: 2030.12,
        elevation: 103.8,
        code: 'MH',
      ),
    ];

    final String sampleSDR = SDR33Service.writeSDR33(
      testPoints,
      header: const SDRHeader(
        jobName: 'MY_SURVEY_JOB',
        angleUnits: 'DEG',
        distanceUnits: 'M',
      ),
      unknownRecords: ['99UNKNOWN_RECORD_TO_PRESERVE'],
    );

    test('1. Parses SDR33 header, points, and preserves unknown records', () {
      final ParsedSurveyData data = SDR33Service.parseSDR33(sampleSDR);

      expect(data.header.jobName.trim(), equals('MY_SURVEY_JOB'));
      expect(data.points.length, equals(3));
      expect(data.points[0].id, equals('STN001'));
      expect(data.points[1].id, equals('PT001'));
      expect(data.points[1].northing, equals(1010.5));
      expect(data.points[1].easting, equals(2015.25));
      expect(data.points[1].elevation, equals(102.5));
      expect(data.points[1].code.trim(), equals('TRE'));

      expect(data.unknownRecords.length, equals(1));
      expect(data.unknownRecords[0], equals('99UNKNOWN_RECORD_TO_PRESERVE'));
    });

    test(
        '2. Round-trips points accurately SDR33 -> SurveyPoints -> SDR33 -> SurveyPoints',
        () {
      final ParsedSurveyData originalData = SDR33Service.parseSDR33(sampleSDR);
      final String reGeneratedSDR = SDR33Service.writeSDR33(
        originalData.points,
        header: originalData.header,
        unknownRecords: originalData.unknownRecords,
      );

      final ParsedSurveyData reParsedData =
          SDR33Service.parseSDR33(reGeneratedSDR);

      expect(reParsedData.points.length, equals(originalData.points.length));

      for (int i = 0; i < originalData.points.length; i++) {
        final orig = originalData.points[i];
        final reparsed = reParsedData.points[i];

        expect(reparsed.id.trim(), equals(orig.id.trim()));
        expect(reparsed.northing, closeTo(orig.northing, 0.001));
        expect(reparsed.easting, closeTo(orig.easting, 0.001));
        expect(reparsed.elevation, closeTo(orig.elevation, 0.001));
        expect(reparsed.code.trim(), equals(orig.code.trim()));
      }

      expect(reParsedData.unknownRecords,
          contains('99UNKNOWN_RECORD_TO_PRESERVE'));
    });

    test('3. Parses real as_top basment_16-17.SDR with 179 08TP records accurately', () {
      final file = File(r'C:\Users\HP - Z440\Downloads\as_top basment_16-17.SDR');
      if (!file.existsSync()) return;

      final content = file.readAsStringSync();
      final ParsedSurveyData data = SDR33Service.parseSDR33(content);

      expect(data.points.length, equals(179));
      expect(data.points.first.id, equals('1'));
      expect(data.points.first.easting, closeTo(645578.800, 0.001));
      expect(data.points.first.northing, closeTo(811742.413, 0.001));
      expect(data.points.first.elevation, closeTo(165.493, 0.001));
      expect(data.points.first.code, equals(''));

      expect(data.points.last.id, equals('179'));

      double minE = data.points.first.easting, maxE = minE;
      double minN = data.points.first.northing, maxN = minN;
      double minZ = data.points.first.elevation, maxZ = minZ;

      for (final pt in data.points) {
        if (pt.easting < minE) minE = pt.easting;
        if (pt.easting > maxE) maxE = pt.easting;
        if (pt.northing < minN) minN = pt.northing;
        if (pt.northing > maxN) maxN = pt.northing;
        if (pt.elevation < minZ) minZ = pt.elevation;
        if (pt.elevation > maxZ) maxZ = pt.elevation;
      }

      expect(minE, closeTo(645562.913, 0.001));
      expect(maxE, closeTo(645619.310, 0.001));
      expect(minN, closeTo(811697.401, 0.001));
      expect(maxN, closeTo(811742.413, 0.001));
      expect(minZ, closeTo(164.802, 0.001));
      expect(maxZ, closeTo(166.000, 0.001));
    });
  });
}
