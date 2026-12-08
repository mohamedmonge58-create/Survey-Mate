import type { AngleFormat, AngleValue } from '../../types/index.ts';

/**
 * Converts decimal degrees to a structured AngleValue with DMS and DDD.MMSS representations.
 * Handles negative angles, wraparound, and rounding (59'59.999" -> 60" carry over).
 */
export function decimalToDms(
  decimal: number,
  precisionSeconds: number = 1
): AngleValue {
  const isNegative = decimal < 0;
  let absVal = Math.abs(decimal);

  // Normalize 360 wraparound if greater than 360
  absVal = absVal % 360;

  let degrees = Math.floor(absVal);
  let remainingMinutes = (absVal - degrees) * 60;
  let minutes = Math.floor(remainingMinutes);
  let seconds = (remainingMinutes - minutes) * 60;

  // Round seconds to the requested precision
  const factor = Math.pow(10, precisionSeconds);
  seconds = Math.round(seconds * factor) / factor;

  // Carry over 60 seconds -> 1 minute
  if (seconds >= 60) {
    seconds = 0;
    minutes += 1;
  }

  // Carry over 60 minutes -> 1 degree
  if (minutes >= 60) {
    minutes = 0;
    degrees += 1;
  }

  // Final 360 degree wraparound after carry over
  degrees = degrees % 360;

  const signStr = isNegative ? '-' : '';
  const secStr = seconds.toFixed(precisionSeconds).padStart(precisionSeconds > 0 ? 3 + precisionSeconds : 2, '0');
  const minStr = String(minutes).padStart(2, '0');
  const degStr = String(degrees);

  const formattedDMS = `${signStr}${degStr}°${minStr}'${secStr}"`;

  // DDD.MMSS format (e.g. 123.4530 for 123 deg 45 min 30 sec)
  const dddmmssNum = degrees + minutes / 100 + seconds / 10000;
  const formattedDDDMMSS = `${signStr}${dddmmssNum.toFixed(4)}`;

  const decimalDegrees = (isNegative ? -1 : 1) * (degrees + minutes / 60 + seconds / 3600);

  return {
    decimalDegrees,
    degrees,
    minutes,
    seconds,
    isNegative,
    formattedDMS,
    formattedDDDMMSS,
  };
}

/**
 * Converts Degrees, Minutes, Seconds to Decimal Degrees.
 */
export function dmsToDecimal(
  degrees: number,
  minutes: number,
  seconds: number,
  isNegative: boolean = false
): number {
  const absDeg = Math.abs(degrees);
  const absMin = Math.abs(minutes);
  const absSec = Math.abs(seconds);

  let dec = absDeg + absMin / 60 + absSec / 3600;
  if (isNegative || degrees < 0) {
    dec = -dec;
  }

  return dec;
}

/**
 * Parses total-station / SDR style DDD.MMSS float or string (e.g. 123.4530 -> 123° 45' 30").
 */
export function dddmmssToDecimal(val: number | string): number {
  const num = typeof val === 'string' ? parseFloat(val) : val;
  if (isNaN(num)) return 0;

  const isNegative = num < 0;
  const absNum = Math.abs(num);

  const degrees = Math.floor(absNum);
  const frac = (absNum - degrees) * 100; // e.g. 0.4530 * 100 = 45.30
  const minutes = Math.floor(frac + 1e-9); // e.g. 45
  const seconds = (frac - minutes) * 100; // e.g. 0.30 * 100 = 30

  const dec = degrees + minutes / 60 + seconds / 3600;
  return isNegative ? -dec : dec;
}

/**
 * Converts decimal degrees to total-station / SDR style DDD.MMSS float.
 */
export function decimalToDDDMMSS(decimal: number): number {
  const dms = decimalToDms(decimal, 2);
  const sign = dms.isNegative ? -1 : 1;
  const val = dms.degrees + dms.minutes / 100 + dms.seconds / 10000;
  return sign * Math.round(val * 10000) / 10000;
}

/**
 * Auto-detects angle string format and parses to Decimal Degrees.
 * Supports:
 * - DMS string: "123°45'30"", "123d45m30s", "123 45 30"
 * - DDD.MMSS: "123.4530"
 * - Decimal: "123.758333"
 */
export function parseAngleString(input: string): {
  decimalDegrees: number;
  detectedFormat: AngleFormat;
} {
  const clean = input.trim();
  if (!clean) {
    return { decimalDegrees: 0, detectedFormat: 'DECIMAL' };
  }

  // Match DMS format with symbols (e.g. 123°45'30" or 123d45'30")
  const dmsRegex = /^(-)?(\d+)[°d\s]+(\d+)[`'\s]+(\d+(?:\.\d+)?)[″"\s]*$/i;
  const matchDms = clean.match(dmsRegex);
  if (matchDms) {
    const isNeg = matchDms[1] === '-';
    const deg = parseInt(matchDms[2], 10);
    const min = parseInt(matchDms[3], 10);
    const sec = parseFloat(matchDms[4]);
    return {
      decimalDegrees: dmsToDecimal(deg, min, sec, isNeg),
      detectedFormat: 'DMS',
    };
  }

  // Match DDD.MMSS style if decimal has 4+ decimal places and middle digits < 60
  const num = parseFloat(clean);
  if (!isNaN(num)) {
    const parts = clean.split('.');
    if (parts.length === 2 && parts[1].length >= 4) {
      const minPart = parseInt(parts[1].substring(0, 2), 10);
      const secPart = parseInt(parts[1].substring(2, 4), 10);
      if (minPart < 60 && secPart < 60) {
        return {
          decimalDegrees: dddmmssToDecimal(num),
          detectedFormat: 'DDD_MMSS',
        };
      }
    }
    return { decimalDegrees: num, detectedFormat: 'DECIMAL' };
  }

  return { decimalDegrees: 0, detectedFormat: 'DECIMAL' };
}

/**
 * Formats an angle (given in decimal degrees) into the target format.
 */
export function formatAngle(decimal: number, targetFormat: AngleFormat): string {
  switch (targetFormat) {
    case 'DMS':
      return decimalToDms(decimal).formattedDMS;
    case 'DDD_MMSS':
      return decimalToDms(decimal).formattedDDDMMSS;
    case 'DECIMAL':
    default:
      return `${decimal.toFixed(6)}°`;
  }
}
