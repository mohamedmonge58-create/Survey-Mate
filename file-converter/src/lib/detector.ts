import type { DetectedFileInfo, FileType, SurveyPoint, SDRHeader } from '../types/index.ts';
import { parseSDR33 } from './converters/sdr33.ts';
import { parseCSV } from './converters/csv.ts';
import { parseDXF } from './converters/dxf.ts';
import { parseTXT } from './converters/txt.ts';

/**
 * Detects file type from extension AND content inspection (magic bytes / headers).
 * Extracts preview points & header if applicable.
 */
export async function detectFile(file: File): Promise<DetectedFileInfo> {
  const ext = file.name.split('.').pop()?.toLowerCase() || '';
  let detectedType: FileType = 'UNKNOWN';
  let mimeType = file.type || 'application/octet-stream';
  let confidence = 0.5;

  let parsedPointsPreview: SurveyPoint[] | undefined;
  let textPreview: string[] | undefined;
  let sdrHeader: SDRHeader | undefined;

  // Read header slice of file (first 8KB) for inspection
  const headerSlice = await file.slice(0, 8192).text();
  const arrayBuffer = await file.slice(0, 32).arrayBuffer();
  const headerBytes = new Uint8Array(arrayBuffer);
  const headerAscii = String.fromCharCode(...headerBytes.slice(0, 10));

  // 1. DWG Inspection
  if (headerAscii.startsWith('AC10') || ext === 'dwg') {
    detectedType = 'DWG';
    mimeType = 'image/vnd.dwg';
    confidence = headerAscii.startsWith('AC10') ? 1.0 : 0.8;
  }
  // 2. PDF Inspection
  else if (headerAscii.startsWith('%PDF-') || ext === 'pdf') {
    detectedType = 'PDF';
    mimeType = 'application/pdf';
    confidence = headerAscii.startsWith('%PDF-') ? 1.0 : 0.8;
  }
  // 3. SDR33 Inspection
  else if (headerSlice.startsWith('00NM') || headerSlice.includes('08KI') || ext === 'sdr') {
    detectedType = 'SDR';
    mimeType = 'text/plain';
    confidence = headerSlice.startsWith('00NM') ? 1.0 : 0.85;

    try {
      const fullText = await file.text();
      const sdrData = parseSDR33(fullText);
      sdrHeader = sdrData.header;
      parsedPointsPreview = sdrData.points.slice(0, 10);
    } catch (e: any) {
      console.warn('[DETECTOR_LOG] SDR33 preview notice:', e);
    }
  }
  // 4. DXF Inspection
  else if (
    (headerSlice.includes('SECTION') && (headerSlice.includes('HEADER') || headerSlice.includes('ENTITIES'))) ||
    ext === 'dxf'
  ) {
    detectedType = 'DXF';
    mimeType = 'image/vnd.dxf';
    confidence = headerSlice.includes('SECTION') ? 0.95 : 0.8;

    try {
      const fullText = await file.text();
      const dxfPoints = parseDXF(fullText);
      parsedPointsPreview = dxfPoints.slice(0, 10);
    } catch (e: any) {
      console.warn('[DETECTOR_LOG] DXF preview notice:', e);
    }
  }
  // 5. CSV Inspection
  else if (ext === 'csv' || (headerSlice.includes(',') && headerSlice.includes('\n'))) {
    detectedType = 'CSV';
    mimeType = 'text/csv';
    confidence = ext === 'csv' ? 0.9 : 0.7;

    try {
      const fullText = await file.text();
      const csvPoints = parseCSV(fullText);
      if (csvPoints.length > 0) {
        parsedPointsPreview = csvPoints.slice(0, 10);
        confidence = 0.95;
      }
    } catch (e: any) {
      console.warn('[DETECTOR_LOG] CSV preview notice:', e);
    }
  }
  // 6. TXT Inspection
  else if (['txt', 'asc', 'dat'].includes(ext) || file.type.startsWith('text/')) {
    detectedType = 'TXT';
    mimeType = 'text/plain';
    confidence = 0.8;

    try {
      const fullText = await file.text();
      const txtPoints = parseTXT(fullText);
      if (txtPoints.length > 0) {
        parsedPointsPreview = txtPoints.slice(0, 10);
      }
      textPreview = fullText.split(/\r?\n/).slice(0, 10);
    } catch (e: any) {
      console.warn('[DETECTOR_LOG] TXT preview notice:', e);
    }
  }

  return {
    file,
    name: file.name,
    size: file.size,
    extension: ext,
    detectedType,
    mimeType,
    confidence,
    parsedPointsPreview,
    textPreview,
    sdrHeader,
  };
}

/**
 * Returns allowed target conversions based on detected FileType.
 */
export function getAvailableConversions(sourceType: FileType): {
  target: FileType;
  label: string;
  isServerOnly?: boolean;
}[] {
  switch (sourceType) {
    case 'SDR':
      return [
        { target: 'DWG', label: 'SDR → DWG (CAD)', isServerOnly: true },
        { target: 'DXF', label: 'SDR → DXF (AutoCAD ASCII)' },
        { target: 'CSV', label: 'SDR → CSV (Excel/Spreadsheet)' },
      ];
    case 'DWG':
      return [{ target: 'SDR', label: 'DWG → SDR (Sokkia SDR33)' }];
    case 'DXF':
      return [
        { target: 'SDR', label: 'DXF → SDR (Sokkia SDR33)' },
        { target: 'CSV', label: 'DXF → CSV (Coordinates Table)' },
      ];
    case 'CSV':
      return [
        { target: 'SDR', label: 'CSV → SDR (Sokkia SDR33)' },
        { target: 'TXT', label: 'CSV → TXT (Formatted Text)' },
      ];
    case 'TXT':
      return [{ target: 'PDF', label: 'TXT → PDF (Formatted Document)' }];
    default:
      return [];
  }
}
