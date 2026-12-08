import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { parseSDR33, writeSDR33 } from '../sdr33.ts';
import type { SurveyPoint } from '../../../types/index.ts';

describe('SDR33 Parser and Writer', () => {
  const testPoints: SurveyPoint[] = [
    { id: 'STN001', northing: 1000.0, easting: 2000.0, elevation: 100.0, code: 'STN' },
    { id: 'PT001', northing: 1010.5, easting: 2015.25, elevation: 102.5, code: 'TRE' },
    { id: 'PT002', northing: 1025.75, easting: 2030.12, elevation: 103.8, code: 'MH' },
  ];

  const sampleSDR = writeSDR33(
    testPoints,
    { jobName: 'MY_SURVEY_JOB', angleUnits: 'DEG', distanceUnits: 'M' },
    ['99UNKNOWN_RECORD_TO_PRESERVE']
  );

  it('parses SDR33 header, points, and preserves unknown records', () => {
    const data = parseSDR33(sampleSDR);

    assert.equal(data.header.jobName.trim(), 'MY_SURVEY_JOB');
    assert.equal(data.points.length, 3); // STN001 + PT001 + PT002
    assert.equal(data.points[0].id, 'STN001');
    assert.equal(data.points[1].id, 'PT001');
    assert.equal(data.points[1].northing, 1010.5);
    assert.equal(data.points[1].easting, 2015.25);
    assert.equal(data.points[1].elevation, 102.5);
    assert.equal(data.points[1].code, 'TRE');

    assert.equal(data.unknownRecords.length, 1);
    assert.equal(data.unknownRecords[0], '99UNKNOWN_RECORD_TO_PRESERVE');
  });

  it('round-trips points from SDR33 -> SurveyPoints -> SDR33 -> SurveyPoints', () => {
    const originalData = parseSDR33(sampleSDR);
    const generatedSDR = writeSDR33(
      originalData.points,
      originalData.header,
      originalData.unknownRecords
    );

    const reParsedData = parseSDR33(generatedSDR);

    assert.equal(reParsedData.points.length, originalData.points.length);
    for (let i = 0; i < originalData.points.length; i++) {
      const orig = originalData.points[i];
      const reparsed = reParsedData.points[i];

      assert.equal(reparsed.id, orig.id);
      assert.ok(Math.abs(reparsed.northing - orig.northing) < 0.001);
      assert.ok(Math.abs(reparsed.easting - orig.easting) < 0.001);
      assert.ok(Math.abs(reparsed.elevation - orig.elevation) < 0.001);
      assert.equal(reparsed.code, orig.code);
    }

    assert.ok(reParsedData.unknownRecords.includes('99UNKNOWN_RECORD_TO_PRESERVE'));
  });
});
