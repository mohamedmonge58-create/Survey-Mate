import type {
  ConversionTarget,
  FileType,
  ConverterOptionConfig,
  ProgressState,
} from '../../types/index.ts';
import { parseSDR33, writeSDR33 } from './sdr33.ts';
import { parseCSV, writeCSV } from './csv.ts';
import { parseDXF, writeDXF } from './dxf.ts';
import { parseTXT, writeTXT } from './txt.ts';
import { generatePDFFromPoints, generatePDFFromText } from './pdf.ts';
import { formatAngle } from './angle.ts';

export async function convertFile(
  file: File,
  sourceType: FileType,
  targetType: ConversionTarget,
  options: ConverterOptionConfig,
  onProgress: (state: Partial<ProgressState>) => void
): Promise<{ blob: Blob; fileName: string }> {
  const baseName = file.name.replace(/\.[^/.]+$/, '');

  // 1. SDR -> DWG via Server Route
  if (sourceType === 'SDR' && targetType === 'DWG') {
    return convertSdrToDwgViaServer(file, baseName, onProgress);
  }

  // Client-Side Conversions
  onProgress({
    status: 'parsing',
    uploadProgress: 100,
    conversionProgress: 20,
    currentStep: 'Reading and parsing file content...',
  });

  const content = await file.text();
  let resultBlob: Blob;
  let ext = targetType.toLowerCase();

  onProgress({
    status: 'converting',
    conversionProgress: 50,
    currentStep: `Converting ${sourceType} to ${targetType}...`,
  });

  // SDR -> CSV
  if (sourceType === 'SDR' && targetType === 'CSV') {
    const sdrData = parseSDR33(content);
    // Apply angle format formatting if observations or angles are included
    const csvStr = writeCSV(sdrData.points, options.csvDelimiter);
    resultBlob = new Blob([csvStr], { type: 'text/csv;charset=utf-8;' });
  }
  // SDR -> DXF
  else if (sourceType === 'SDR' && targetType === 'DXF') {
    const sdrData = parseSDR33(content);
    const dxfStr = writeDXF(sdrData.points, {
      includePolyline: options.dxfIncludePolyline,
      layerName: sdrData.header.jobName || options.dxfLayerName,
    });
    resultBlob = new Blob([dxfStr], { type: 'image/vnd.dxf' });
  }
  // DWG -> SDR or DXF -> SDR
  else if ((sourceType === 'DWG' || sourceType === 'DXF') && targetType === 'SDR') {
    const points = parseDXF(content);
    const sdrStr = writeSDR33(points, { jobName: baseName });
    resultBlob = new Blob([sdrStr], { type: 'text/plain' });
    ext = 'sdr';
  }
  // DXF -> CSV
  else if (sourceType === 'DXF' && targetType === 'CSV') {
    const points = parseDXF(content);
    const csvStr = writeCSV(points, options.csvDelimiter);
    resultBlob = new Blob([csvStr], { type: 'text/csv;charset=utf-8;' });
  }
  // CSV -> SDR
  else if (sourceType === 'CSV' && targetType === 'SDR') {
    const points = parseCSV(content);
    const sdrStr = writeSDR33(points, { jobName: baseName });
    resultBlob = new Blob([sdrStr], { type: 'text/plain' });
    ext = 'sdr';
  }
  // CSV -> TXT
  else if (sourceType === 'CSV' && targetType === 'TXT') {
    const points = parseCSV(content);
    const txtStr = writeTXT(points, options.txtColumnStyle);
    resultBlob = new Blob([txtStr], { type: 'text/plain;charset=utf-8;' });
  }
  // TXT -> PDF
  else if (sourceType === 'TXT' && targetType === 'PDF') {
    const points = parseTXT(content);
    let pdfBytes: Uint8Array;
    if (points.length > 0) {
      pdfBytes = await generatePDFFromPoints(points, `Survey Report - ${baseName}`);
    } else {
      const lines = content.split(/\r?\n/);
      pdfBytes = await generatePDFFromText(lines, baseName);
    }
    const pdfBuffer = pdfBytes.buffer as ArrayBuffer;
    resultBlob = new Blob([pdfBuffer], { type: 'application/pdf' });
  } else {
    throw new Error(`Unsupported conversion route: ${sourceType} -> ${targetType}`);
  }

  onProgress({
    status: 'completed',
    conversionProgress: 100,
    downloadProgress: 100,
    currentStep: 'Conversion completed successfully!',
  });

  return {
    blob: resultBlob,
    fileName: `${baseName}.${ext}`,
  };
}

/**
 * Executes SDR -> DWG conversion via Server API route with real XMLHttpRequest progress tracking.
 */
function convertSdrToDwgViaServer(
  file: File,
  baseName: string,
  onProgress: (state: Partial<ProgressState>) => void
): Promise<{ blob: Blob; fileName: string }> {
  return new Promise((resolve, reject) => {
    const xhr = new XMLHttpRequest();
    const formData = new FormData();
    formData.append('file', file);

    onProgress({
      status: 'uploading',
      uploadProgress: 0,
      currentStep: 'Uploading SDR file to server...',
    });

    // Real Upload Progress
    xhr.upload.onprogress = (e) => {
      if (e.lengthComputable) {
        const percent = Math.round((e.loaded / e.total) * 100);
        onProgress({
          uploadProgress: percent,
          currentStep: `Uploading to server (${percent}%)...`,
        });
      }
    };

    // Server Response Processing
    xhr.onload = () => {
      if (xhr.status === 200) {
        onProgress({
          status: 'completed',
          conversionProgress: 100,
          downloadProgress: 100,
          currentStep: 'DWG file received from server!',
        });
        const blob = new Blob([xhr.response], { type: 'application/x-dwg' });
        resolve({ blob, fileName: `${baseName}.dwg` });
      } else {
        try {
          const resText = new TextDecoder().decode(xhr.response);
          const errData = JSON.parse(resText);
          onProgress({
            status: 'error',
            errorMessage: errData.error || 'Server DWG conversion failed.',
          });
          reject(new Error(errData.error || 'Server conversion error.'));
        } catch (_) {
          onProgress({
            status: 'error',
            errorMessage: `Server error (${xhr.status}): ${xhr.statusText}`,
          });
          reject(new Error(`Server error (${xhr.status})`));
        }
      }
    };

    xhr.onerror = () => {
      onProgress({
        status: 'error',
        errorMessage: 'Network error connecting to DWG conversion server.',
      });
      reject(new Error('Network error.'));
    };

    xhr.responseType = 'arraybuffer';
    xhr.open('POST', '/api/convert/dwg');
    xhr.send(formData);
  });
}
