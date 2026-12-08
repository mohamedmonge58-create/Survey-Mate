import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import {
  decimalToDms,
  dmsToDecimal,
  dddmmssToDecimal,
  decimalToDDDMMSS,
  parseAngleString,
  formatAngle,
} from '../angle.ts';

describe('Angle Conversion Engine', () => {
  it('converts basic positive decimal degrees to DMS', () => {
    const res = decimalToDms(123.75833333333333);
    assert.equal(res.degrees, 123);
    assert.equal(res.minutes, 45);
    assert.equal(Math.round(res.seconds), 30);
    assert.ok(res.formattedDMS.includes("123°45'30"));
  });

  it('converts DMS to decimal degrees', () => {
    const dec = dmsToDecimal(123, 45, 30);
    assert.ok(Math.abs(dec - 123.7583333) < 0.00001);
  });

  it('parses total-station DDD.MMSS format (123.4530)', () => {
    const dec = dddmmssToDecimal(123.4530);
    assert.ok(Math.abs(dec - 123.7583333) < 0.00001);

    const backToDDDMMSS = decimalToDDDMMSS(dec);
    assert.ok(Math.abs(backToDDDMMSS - 123.4530) < 0.0001);
  });

  it('handles negative angles correctly', () => {
    const res = decimalToDms(-45.5);
    assert.equal(res.isNegative, true);
    assert.equal(res.degrees, 45);
    assert.equal(res.minutes, 30);
    assert.ok(res.formattedDMS.includes("-45°30'00"));

    const dec = dmsToDecimal(45, 30, 0, true);
    assert.equal(dec, -45.5);
  });

  it('handles 360 degree wraparound', () => {
    const res = decimalToDms(360.5);
    assert.equal(res.degrees, 0);
    assert.equal(res.minutes, 30);
    assert.equal(res.seconds, 0);
  });

  it('handles rounding 59m 59.999s carry over to 60s -> +1m, +1deg', () => {
    // 12° 59' 59.999" -> 13° 00' 00"
    const val = 12 + 59 / 60 + 59.999 / 3600;
    const res = decimalToDms(val, 1);
    assert.equal(res.degrees, 13);
    assert.equal(res.minutes, 0);
    assert.equal(res.seconds, 0);
  });

  it('auto-detects angle string formats', () => {
    const dmsParsed = parseAngleString("123°45'30\"");
    assert.equal(dmsParsed.detectedFormat, 'DMS');
    assert.ok(Math.abs(dmsParsed.decimalDegrees - 123.758333) < 0.0001);

    const dddmmssParsed = parseAngleString("123.4530");
    assert.equal(dddmmssParsed.detectedFormat, 'DDD_MMSS');
    assert.ok(Math.abs(dddmmssParsed.decimalDegrees - 123.758333) < 0.0001);

    const decimalParsed = parseAngleString("123.7583");
    assert.equal(decimalParsed.detectedFormat, 'DECIMAL');
    assert.equal(decimalParsed.decimalDegrees, 123.7583);
  });

  it('formats angles according to requested target format', () => {
    const angle = 123.7583333;
    assert.ok(formatAngle(angle, 'DMS').includes("123°45'30"));
    assert.equal(formatAngle(angle, 'DDD_MMSS'), "123.4530");
    assert.equal(formatAngle(angle, 'DECIMAL'), "123.758333°");
  });
});
