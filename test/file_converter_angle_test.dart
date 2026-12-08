import 'package:flutter_test/flutter_test.dart';
import 'package:survey_mate/features/file_converter/domain/models/file_converter_models.dart';
import 'package:survey_mate/features/file_converter/domain/services/angle_conversion_service.dart';

void main() {
  group('Angle Conversion Service Unit Tests', () {
    test('1. Converts positive decimal degrees to DMS accurately', () {
      final res = AngleConversionService.decimalToDms(123.75833333333333);
      expect(res.degrees, equals(123));
      expect(res.minutes, equals(45));
      expect(res.seconds, closeTo(30.0, 0.1));
      expect(res.formattedDMS, contains("123°45'30"));
    });

    test('2. Converts DMS to decimal degrees accurately', () {
      final dec = AngleConversionService.dmsToDecimal(123, 45, 30.0);
      expect(dec, closeTo(123.7583333, 0.00001));
    });

    test('3. Parses total-station DDD.MMSS format (123.4530)', () {
      final dec = AngleConversionService.dddmmssToDecimal(123.4530);
      expect(dec, closeTo(123.7583333, 0.00001));

      final backToDDDMMSS = AngleConversionService.decimalToDDDMMSS(dec);
      expect(backToDDDMMSS, closeTo(123.4530, 0.0001));
    });

    test('4. Handles negative angles correctly', () {
      final res = AngleConversionService.decimalToDms(-45.5);
      expect(res.isNegative, isTrue);
      expect(res.degrees, equals(45));
      expect(res.minutes, equals(30));
      expect(res.formattedDMS, contains("-45°30'00"));

      final dec =
          AngleConversionService.dmsToDecimal(45, 30, 0.0, isNegative: true);
      expect(dec, equals(-45.5));
    });

    test('5. Handles 360 degree wraparound', () {
      final res = AngleConversionService.decimalToDms(360.5);
      expect(res.degrees, equals(0));
      expect(res.minutes, equals(30));
      expect(res.seconds, equals(0.0));
    });

    test('6. Handles rounding 59m 59.999s carry over to 60s -> +1m, +1deg', () {
      // 12° 59' 59.999" -> 13° 00' 00"
      const double val = 12.0 + 59.0 / 60.0 + 59.999 / 3600.0;
      final res = AngleConversionService.decimalToDms(val, precisionSeconds: 1);
      expect(res.degrees, equals(13));
      expect(res.minutes, equals(0));
      expect(res.seconds, equals(0.0));
    });

    test('7. Auto-detects angle string formats', () {
      final dmsParsed = AngleConversionService.parseAngleString("123°45'30\"");
      expect(dmsParsed['detectedFormat'], equals(AngleFormat.dms));
      expect(dmsParsed['decimalDegrees'], closeTo(123.758333, 0.0001));

      final dddmmssParsed = AngleConversionService.parseAngleString("123.4530");
      expect(dddmmssParsed['detectedFormat'], equals(AngleFormat.dddmmss));
      expect(dddmmssParsed['decimalDegrees'], closeTo(123.758333, 0.0001));

      final decimalParsed = AngleConversionService.parseAngleString("123.7583");
      expect(decimalParsed['detectedFormat'], equals(AngleFormat.decimal));
      expect(decimalParsed['decimalDegrees'], equals(123.7583));
    });

    test('8. Formats angles according to requested target format', () {
      const double angle = 123.7583333;
      expect(
        AngleConversionService.formatAngle(angle, AngleFormat.dms),
        contains("123°45'30"),
      );
      expect(
        AngleConversionService.formatAngle(angle, AngleFormat.dddmmss),
        equals("123.4530"),
      );
      expect(
        AngleConversionService.formatAngle(angle, AngleFormat.decimal),
        equals("123.758333°"),
      );
    });
  });
}
