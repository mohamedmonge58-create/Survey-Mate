import type { SurveyPoint } from '../../types/index.ts';
import { writeDXF } from './dxf.ts';

export interface DwgConversionResult {
  success: boolean;
  dwgBuffer?: Uint8Array;
  errorMessage?: string;
  requiredEnvVar?: string;
  fallbackOptionAvailable?: boolean;
}

/**
 * Adapter interface for DWG Conversion (SDR -> DXF -> DWG via CloudConvert API or ODA API).
 * Checks environment variables and executes conversion or reports missing keys.
 */
export async function convertSdrToDwgServer(
  points: SurveyPoint[],
  jobName: string = 'SURVEY'
): Promise<DwgConversionResult> {
  const cloudConvertKey = process.env.CLOUDCONVERT_API_KEY;

  if (!cloudConvertKey) {
    return {
      success: false,
      errorMessage:
        'SDR → DWG conversion requires a CloudConvert or Autodesk API key in server environment variables (CLOUDCONVERT_API_KEY).',
      requiredEnvVar: 'CLOUDCONVERT_API_KEY',
      fallbackOptionAvailable: true,
    };
  }

  try {
    // Generate DXF content first
    const dxfContent = writeDXF(points, { layerName: jobName });

    // Call CloudConvert API (or configured converter service)
    const response = await fetch('https://api.cloudconvert.com/v2/jobs', {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${cloudConvertKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        tasks: {
          'import-dxf': {
            operation: 'import/raw',
            file: dxfContent,
            filename: `${jobName}.dxf`,
          },
          'convert-to-dwg': {
            operation: 'convert',
            input: 'import-dxf',
            output_format: 'dwg',
          },
          'export-dwg': {
            operation: 'export/url',
            input: 'convert-to-dwg',
          },
        },
      }),
    });

    if (!response.ok) {
      throw new Error(`CloudConvert API error: ${response.statusText}`);
    }

    const jobData = await response.json();
    const exportTask = jobData.data.tasks.find((t: { name: string }) => t.name === 'export-dwg');
    const fileUrl = exportTask?.result?.files?.[0]?.url;

    if (!fileUrl) {
      throw new Error('DWG conversion job succeeded but no download URL returned.');
    }

    const dwgRes = await fetch(fileUrl);
    const dwgArrayBuffer = await dwgRes.arrayBuffer();

    return {
      success: true,
      dwgBuffer: new Uint8Array(dwgArrayBuffer),
    };
  } catch (err: unknown) {
    return {
      success: false,
      errorMessage: err instanceof Error ? err.message : 'Unknown DWG conversion error.',
      requiredEnvVar: 'CLOUDCONVERT_API_KEY',
      fallbackOptionAvailable: true,
    };
  }
}
