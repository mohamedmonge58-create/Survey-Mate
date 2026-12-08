import type {
  ParsedSurveyData,
  SDRHeader,
  SDRStation,
  SDRObservation,
  SurveyPoint,
} from '../../types/index.ts';

/**
 * Parses SDR33 (Sokkia SDR2x/33) fixed-width survey data format.
 */
export function parseSDR33(content: string): ParsedSurveyData {
  const lines = content.split(/\r?\n/);

  const header: SDRHeader = {
    jobName: 'JOB',
    instrument: 'SDR33',
    serialNumber: '',
    version: 'V04',
    angleUnits: 'DEG',
    distanceUnits: 'M',
    pressureUnits: 'hPa',
    temperatureUnits: 'C',
  };

  const points: SurveyPoint[] = [];
  const stations: SDRStation[] = [];
  const observations: SDRObservation[] = [];
  const unknownRecords: string[] = [];

  for (const rawLine of lines) {
    const line = rawLine.trimEnd();
    if (!line) continue;

    const recType = line.substring(0, 4);

    switch (recType) {
      case '00NM': {
        // Header record
        header.rawRecord = line;
        const jobName = line.substring(28, 44).trim();
        if (jobName) header.jobName = jobName;

        const angUnitChar = line.substring(12, 13);
        if (angUnitChar === '2') header.angleUnits = 'GON';
        else if (angUnitChar === '3') header.angleUnits = 'MIL';
        else header.angleUnits = 'DEG';

        const distUnitChar = line.substring(16, 17);
        if (distUnitChar === '2') header.distanceUnits = 'FT';
        else header.distanceUnits = 'M';
        break;
      }

      case '01NM': {
        // Job Description Record
        const jobName = line.substring(4, 20).trim();
        if (jobName) header.jobName = jobName;
        break;
      }

      case '02TP':
      case '02ST': {
        // Station Setup
        const pointId = line.substring(4, 20).trim();
        const northing = parseFloat(line.substring(20, 36).trim());
        const easting = parseFloat(line.substring(36, 52).trim());
        const elevation = parseFloat(line.substring(52, 68).trim());
        const code = line.substring(68, 80).trim();

        if (pointId && !isNaN(northing) && !isNaN(easting)) {
          stations.push({
            pointId,
            northing,
            easting,
            elevation: isNaN(elevation) ? 0 : elevation,
            instrumentHeight: 0,
            code,
            rawRecord: line,
          });

          // Also add station as a survey point if not already added
          if (!points.some((p) => p.id === pointId)) {
            points.push({
              id: pointId,
              northing,
              easting,
              elevation: isNaN(elevation) ? 0 : elevation,
              code: code || 'STATION',
              rawRecord: line,
            });
          }
        }
        break;
      }

      case '08KI':
      case '08POS': {
        // Coordinate Record
        const pointId = line.substring(4, 20).trim();
        const northing = parseFloat(line.substring(20, 36).trim());
        const easting = parseFloat(line.substring(36, 52).trim());
        const elevation = parseFloat(line.substring(52, 68).trim());
        const code = line.substring(68, 84).trim();

        if (pointId && !isNaN(northing) && !isNaN(easting)) {
          points.push({
            id: pointId,
            northing,
            easting,
            elevation: isNaN(elevation) ? 0 : elevation,
            code,
            rawRecord: line,
          });
        }
        break;
      }

      case '09F1':
      case '09F2':
      case '09MC': {
        // Observation Record
        const stationId = line.substring(4, 20).trim();
        const targetId = line.substring(20, 36).trim();
        const slopeDist = parseFloat(line.substring(36, 52).trim());
        const vertAng = parseFloat(line.substring(52, 68).trim());
        const horizAng = parseFloat(line.substring(68, 84).trim());
        const code = line.substring(84, 100).trim();

        observations.push({
          stationId,
          targetId,
          slopeDistance: isNaN(slopeDist) ? undefined : slopeDist,
          verticalAngle: isNaN(vertAng) ? undefined : vertAng,
          horizontalAngle: isNaN(horizAng) ? undefined : horizAng,
          code,
          rawRecord: line,
        });
        break;
      }

      default: {
        // Preserved unknown/unhandled record
        unknownRecords.push(line);
        break;
      }
    }
  }

  return {
    header,
    points,
    stations,
    observations,
    unknownRecords,
  };
}

/**
 * Writes ParsedSurveyData or SurveyPoint[] back into valid fixed-width SDR33 format.
 */
export function writeSDR33(
  points: SurveyPoint[],
  header?: Partial<SDRHeader>,
  unknownRecords: string[] = []
): string {
  const lines: string[] = [];

  const jobName = (header?.jobName || 'JOB').padEnd(16, ' ').substring(0, 16);
  const angUnit = header?.angleUnits === 'GON' ? '2' : header?.angleUnits === 'MIL' ? '3' : '1';
  const distUnit = header?.distanceUnits === 'FT' ? '2' : '1';

  // 00NM Header
  lines.push(
    `00NMSDR33 V04-04.01 11${angUnit.padStart(2, '0')}${distUnit.padStart(2, '0')}11${jobName}`
  );

  // 01NM Job Description Header
  lines.push(`01NM${jobName}`);

  // 08KI Coordinates Records
  for (const pt of points) {
    const ptId = pt.id.padEnd(16, ' ').substring(0, 16);
    const north = pt.northing.toFixed(4).padStart(16, ' ');
    const east = pt.easting.toFixed(4).padStart(16, ' ');
    const elev = pt.elevation.toFixed(4).padStart(16, ' ');
    const code = (pt.code || '').padEnd(16, ' ').substring(0, 16);

    lines.push(`08KI${ptId}${north}${east}${elev}${code}`);
  }

  // Preserve unknown records
  for (const unk of unknownRecords) {
    lines.push(unk);
  }

  return lines.join('\r\n') + '\r\n';
}
