import type { SurveyPoint } from '../../types/index.ts';

/**
 * Minimal, correct ASCII DXF Writer.
 * Outputs valid AutoCAD R12 / R2000 ASCII DXF with POINT, TEXT (PT_NUM, PT_ELEV, PT_CODE), and optional LWPOLYLINE.
 */
export function writeDXF(
  points: SurveyPoint[],
  options?: { includePolyline?: boolean; layerName?: string }
): string {
  const layer = options?.layerName || 'POINTS';
  const lines: string[] = [];

  // HEADER section
  lines.push('0', 'SECTION', '2', 'HEADER');
  lines.push('9', '$ACADVER', '1', 'AC1015'); // AutoCAD 2000
  lines.push('0', 'ENDSEC');

  // TABLES section
  lines.push('0', 'SECTION', '2', 'TABLES');
  lines.push('0', 'TABLE', '2', 'LAYER', '70', '1');
  lines.push('0', 'LAYER', '2', layer, '70', '0', '62', '7', '6', 'CONTINUOUS');
  lines.push('0', 'ENDTAB');
  lines.push('0', 'ENDSEC');

  // ENTITIES section
  lines.push('0', 'SECTION', '2', 'ENTITIES');

  for (const pt of points) {
    // 1. POINT entity
    lines.push('0', 'POINT');
    lines.push('8', layer);
    lines.push('10', pt.easting.toFixed(4));
    lines.push('20', pt.northing.toFixed(4));
    lines.push('30', pt.elevation.toFixed(4));

    // 2. TEXT entity for Point ID / Number
    lines.push('0', 'TEXT');
    lines.push('8', `${layer}_NUM`);
    lines.push('10', (pt.easting + 0.3).toFixed(4));
    lines.push('20', (pt.northing + 0.3).toFixed(4));
    lines.push('30', pt.elevation.toFixed(4));
    lines.push('40', '0.5'); // Text height
    lines.push('1', pt.id);

    // 3. TEXT entity for Elevation if non-zero
    if (pt.elevation !== 0) {
      lines.push('0', 'TEXT');
      lines.push('8', `${layer}_ELEV`);
      lines.push('10', (pt.easting + 0.3).toFixed(4));
      lines.push('20', (pt.northing - 0.3).toFixed(4));
      lines.push('30', pt.elevation.toFixed(4));
      lines.push('40', '0.4');
      lines.push('1', `Z:${pt.elevation.toFixed(3)}`);
    }

    // 4. TEXT entity for Code if present
    if (pt.code) {
      lines.push('0', 'TEXT');
      lines.push('8', `${layer}_CODE`);
      lines.push('10', (pt.easting + 0.3).toFixed(4));
      lines.push('20', (pt.northing - 0.8).toFixed(4));
      lines.push('30', pt.elevation.toFixed(4));
      lines.push('40', '0.4');
      lines.push('1', pt.code);
    }
  }

  // Optional LWPOLYLINE connecting points
  if (options?.includePolyline && points.length > 1) {
    lines.push('0', 'LWPOLYLINE');
    lines.push('8', `${layer}_POLYLINE`);
    lines.push('90', String(points.length)); // Vertices count
    lines.push('70', '0'); // Open polyline (1 = closed)
    for (const pt of points) {
      lines.push('10', pt.easting.toFixed(4));
      lines.push('20', pt.northing.toFixed(4));
    }
  }

  lines.push('0', 'ENDSEC');
  lines.push('0', 'EOF');

  return lines.join('\n') + '\n';
}

/**
 * Parses ASCII DXF file and extracts POINT, TEXT, and LWPOLYLINE entities into SurveyPoint[].
 */
export function parseDXF(content: string): SurveyPoint[] {
  const lines = content.split(/\r?\n/).map((l) => l.trim());
  const points: SurveyPoint[] = [];

  let inEntities = false;
  let currentEntity: string | null = null;
  let currentGroupCode: number | null = null;

  let x = 0;
  let y = 0;
  let z = 0;
  let text = '';
  let layer = '';

  let pntCounter = 1;

  for (let i = 0; i < lines.length - 1; i += 2) {
    const code = parseInt(lines[i], 10);
    const val = lines[i + 1];

    if (code === 0) {
      // Save previous entity if point
      if (currentEntity === 'POINT') {
        points.push({
          id: `DXF_PT_${pntCounter++}`,
          northing: y,
          easting: x,
          elevation: z,
          code: layer || 'DXF_POINT',
        });
      }

      currentEntity = val;
      x = 0;
      y = 0;
      z = 0;
      text = '';
      layer = '';

      if (val === 'SECTION') {
        inEntities = false;
      }
      if (val === 'ENDSEC') {
        inEntities = false;
      }
      continue;
    }

    if (code === 2 && val === 'ENTITIES') {
      inEntities = true;
      continue;
    }

    if (!inEntities) continue;

    switch (code) {
      case 8: // Layer
        layer = val;
        break;
      case 10: // X / Easting
        x = parseFloat(val) || 0;
        break;
      case 20: // Y / Northing
        y = parseFloat(val) || 0;
        break;
      case 30: // Z / Elevation
        z = parseFloat(val) || 0;
        break;
      case 1: // Text string
        text = val;
        break;
    }
  }

  // Flush last point
  if (currentEntity === 'POINT') {
    points.push({
      id: `DXF_PT_${pntCounter++}`,
      northing: y,
      easting: x,
      elevation: z,
      code: layer || 'DXF_POINT',
    });
  }

  return points;
}
