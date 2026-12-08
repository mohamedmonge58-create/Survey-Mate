import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { parseCSV, writeCSV } from '../csv.ts';
import { parseDXF, writeDXF } from '../dxf.ts';
import { parseTXT, writeTXT } from '../txt.ts';
import { generatePDFFromPoints } from '../pdf.ts';
import type { SurveyPoint } from '../../../types/index.ts';

describe('Survey File Converters Suite', () => {
  const samplePoints: SurveyPoint[] = [
    { id: 'P101', northing: 1234567.89, easting: 500123.45, elevation: 12.34, code: 'STATION' },
    { id: 'P102', northing: 1234580.12, easting: 500140.50, elevation: 12.80, code: 'TREE' },
    { id: 'P103', northing: 1234600.00, easting: 500160.00, elevation: 13.10, code: 'MANHOLE' },
  ];

  it('CSV Parser & Writer round-trips points accurately', () => {
    const csvStr = writeCSV(samplePoints);
    const parsed = parseCSV(csvStr);

    assert.equal(parsed.length, 3);
    assert.equal(parsed[0].id, 'P101');
    assert.ok(Math.abs(parsed[0].northing - 1234567.89) < 0.001);
    assert.ok(Math.abs(parsed[0].easting - 500123.45) < 0.001);
    assert.equal(parsed[0].code, 'STATION');
  });

  it('DXF Writer outputs valid AutoCAD entities section and DXF Parser reads points', () => {
    const dxfStr = writeDXF(samplePoints, { includePolyline: true });
    assert.ok(dxfStr.includes('SECTION'));
    assert.ok(dxfStr.includes('ENTITIES'));
    assert.ok(dxfStr.includes('LWPOLYLINE'));
    assert.ok(dxfStr.includes('P101'));

    const parsedPoints = parseDXF(dxfStr);
    assert.equal(parsedPoints.length, 3);
    assert.ok(Math.abs(parsedPoints[0].easting - 500123.45) < 0.001);
    assert.ok(Math.abs(parsedPoints[0].northing - 1234567.89) < 0.001);
  });

  it('TXT Writer & Parser formats aligned columns and tab-separated text', () => {
    const alignedTxt = writeTXT(samplePoints, 'ALIGNED');
    const parsedAligned = parseTXT(alignedTxt);
    assert.equal(parsedAligned.length, 3);
    assert.equal(parsedAligned[0].id, 'P101');
    assert.ok(Math.abs(parsedAligned[0].northing - 1234567.89) < 0.001);

    const tabTxt = writeTXT(samplePoints, 'TAB');
    const parsedTab = parseTXT(tabTxt);
    assert.equal(parsedTab.length, 3);
  });

  it('PDF Generator exports non-empty PDF Uint8Array document buffer', async () => {
    const pdfBuffer = await generatePDFFromPoints(samplePoints, 'Test Report');
    assert.ok(pdfBuffer instanceof Uint8Array);
    assert.ok(pdfBuffer.length > 500); // Has header and data
  });
});
