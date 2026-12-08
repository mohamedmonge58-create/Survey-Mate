import 'dart:math' as math;
import '../models/file_converter_models.dart';

class AngleConversionService {
  /// Converts decimal degrees to a structured AngleValue with DMS and DDD.MMSS representations.
  /// Handles negative angles, 360 wraparound, and rounding (59'59.999" -> 60" carry over).
  static AngleValue decimalToDms(
    double decimal, {
    int precisionSeconds = 1,
  }) {
    final bool isNegative = decimal < 0;
    double absVal = decimal.abs();

    // Normalize 360 wraparound
    absVal = absVal % 360.0;

    int degrees = absVal.floor();
    double remainingMinutes = (absVal - degrees) * 60.0;
    int minutes = remainingMinutes.floor();
    double seconds = (remainingMinutes - minutes) * 60.0;

    // Round seconds to the requested precision
    final double factor = math.pow(10, precisionSeconds).toDouble();
    seconds = (seconds * factor).roundToDouble() / factor;

    // Carry over 60 seconds -> 1 minute
    if (seconds >= 60.0) {
      seconds = 0.0;
      minutes += 1;
    }

    // Carry over 60 minutes -> 1 degree
    if (minutes >= 60) {
      minutes = 0;
      degrees += 1;
    }

    // Final 360 degree wraparound after carry over
    degrees = degrees % 360;

    final String signStr = isNegative ? '-' : '';
    final String secStr = seconds
        .toStringAsFixed(precisionSeconds)
        .padLeft(precisionSeconds > 0 ? 3 + precisionSeconds : 2, '0');
    final String minStr = minutes.toString().padLeft(2, '0');
    final String degStr = degrees.toString();

    final String formattedDMS = "$signStr$degStr°$minStr'$secStr\"";

    // DDD.MMSS format (e.g. 123.4530 for 123 deg 45 min 30 sec)
    final double dddmmssNum = degrees + minutes / 100.0 + seconds / 10000.0;
    final String formattedDDDMMSS = "$signStr${dddmmssNum.toStringAsFixed(4)}";

    final double decimalDegrees = (isNegative ? -1.0 : 1.0) *
        (degrees + minutes / 60.0 + seconds / 3600.0);

    return AngleValue(
      decimalDegrees: decimalDegrees,
      degrees: degrees,
      minutes: minutes,
      seconds: seconds,
      isNegative: isNegative,
      formattedDMS: formattedDMS,
      formattedDDDMMSS: formattedDDDMMSS,
    );
  }

  /// Converts Degrees, Minutes, Seconds to Decimal Degrees.
  static double dmsToDecimal(
    int degrees,
    int minutes,
    double seconds, {
    bool isNegative = false,
  }) {
    final int absDeg = degrees.abs();
    final int absMin = minutes.abs();
    final double absSec = seconds.abs();

    double dec = absDeg + absMin / 60.0 + absSec / 3600.0;
    if (isNegative || degrees < 0) {
      dec = -dec;
    }

    return dec;
  }

  /// Parses total-station / SDR style DDD.MMSS float or string (e.g. 123.4530 -> 123° 45' 30").
  static double dddmmssToDecimal(num val) {
    final double numVal = val.toDouble();
    if (numVal.isNaN) return 0.0;

    final bool isNegative = numVal < 0;
    final double absNum = numVal.abs();

    final int degrees = absNum.floor();
    final double frac = (absNum - degrees) * 100.0; // e.g. 0.4530 * 100 = 45.30
    final int minutes = (frac + 1e-9).floor(); // e.g. 45
    final double seconds = (frac - minutes) * 100.0; // e.g. 0.30 * 100 = 30

    final double dec = degrees + minutes / 60.0 + seconds / 3600.0;
    return isNegative ? -dec : dec;
  }

  /// Converts decimal degrees to total-station / SDR style DDD.MMSS float.
  static double decimalToDDDMMSS(double decimal) {
    final AngleValue dms = decimalToDms(decimal, precisionSeconds: 2);
    final double sign = dms.isNegative ? -1.0 : 1.0;
    final double val =
        dms.degrees + dms.minutes / 100.0 + dms.seconds / 10000.0;
    return sign * (val * 10000.0).roundToDouble() / 10000.0;
  }

  /// Auto-detects angle string format and parses to Decimal Degrees.
  static Map<String, dynamic> parseAngleString(String input) {
    final String clean = input.trim();
    if (clean.isEmpty) {
      return {'decimalDegrees': 0.0, 'detectedFormat': AngleFormat.decimal};
    }

    // Match DMS format with symbols (e.g. 123°45'30" or 123d45m30s)
    final RegExp dmsRegex = RegExp(
        r'''^(-)?(\d+)[°d\s]+(\d+)[`'\s]+(\d+(?:\.\d+)?)[″"\s]*$''',
        caseSensitive: false);
    final Match? matchDms = dmsRegex.firstMatch(clean);

    if (matchDms != null) {
      final bool isNeg = matchDms.group(1) == '-';
      final int deg = int.parse(matchDms.group(2)!);
      final int min = int.parse(matchDms.group(3)!);
      final double sec = double.parse(matchDms.group(4)!);
      return {
        'decimalDegrees': dmsToDecimal(deg, min, sec, isNegative: isNeg),
        'detectedFormat': AngleFormat.dms,
      };
    }

    // Match DDD.MMSS style if decimal has 4+ decimal places and middle digits < 60
    final double? parsedNum = double.tryParse(clean);
    if (parsedNum != null) {
      final List<String> parts = clean.split('.');
      if (parts.length == 2 && parts[1].length >= 4) {
        final int minPart = int.parse(parts[1].substring(0, 2));
        final int secPart = int.parse(parts[1].substring(2, 4));
        if (minPart < 60 && secPart < 60) {
          return {
            'decimalDegrees': dddmmssToDecimal(parsedNum),
            'detectedFormat': AngleFormat.dddmmss,
          };
        }
      }
      return {
        'decimalDegrees': parsedNum,
        'detectedFormat': AngleFormat.decimal
      };
    }

    return {'decimalDegrees': 0.0, 'detectedFormat': AngleFormat.decimal};
  }

  /// Formats an angle (given in decimal degrees) into the target format.
  static String formatAngle(double decimal, AngleFormat format) {
    switch (format) {
      case AngleFormat.dms:
        return decimalToDms(decimal).formattedDMS;
      case AngleFormat.dddmmss:
        return decimalToDms(decimal).formattedDDDMMSS;
      case AngleFormat.decimal:
        return "${decimal.toStringAsFixed(6)}°";
    }
  }
}
