import type { SurveyPoint } from '../../types/index.ts';

/**
 * Parses space-aligned or tab-separated text survey data.
 */
export function parseTXT(content: string): SurveyPoint[] {
  const lines = content.split(/\r?\n/).map((l) => l.trim()).filter((l) => l.length > 0);
  const points: SurveyPoint[] = [];

  for (let i = 0; i < lines.length; i++) {
    const line = lines[i];
    // Skip comment lines
    if (line.startsWith('#') || line.startsWith('//') || line.startsWith(';')) continue;

    // Split by multiple spaces or tabs
    const cols = line.split(/\s+/).map((c) => c.trim());
    if (cols.length < 3) continue;

    // Check if line is header
    if (i === 0 && (cols[0].toLowerCase().includes('point') || cols[0].toLowerCase() === 'p')) {
      continue;
    }

    const id = cols[0];
    const northing = parseFloat(cols[1]);
    const easting = parseFloat(cols[2]);
    const elevation = parseFloat(cols[3]) || 0;
    const code = cols.slice(4).join(' ');

    if (!isNaN(northing) && !isNaN(easting)) {
      points.push({
        id,
        northing,
        easting,
        elevation,
        code,
      });
    }
  }

  return points;
}

/**
 * Writes SurveyPoint[] into formatted text (Tab-separated or Aligned fixed-width columns).
 */
export function writeTXT(
  points: SurveyPoint[],
  style: 'TAB' | 'ALIGNED' = 'ALIGNED'
): string {
  const lines: string[] = [];

  if (style === 'TAB') {
    lines.push('Point\tNorthing\tEasting\tElevation\tCode');
    for (const pt of points) {
      lines.push(
        `${pt.id}\t${pt.northing.toFixed(4)}\t${pt.easting.toFixed(4)}\t${pt.elevation.toFixed(4)}\t${pt.code || ''}`
      );
    }
  } else {
    // Aligned fixed-width columns
    lines.push(
      'Point'.padEnd(16, ' ') +
        'Northing'.padStart(16, ' ') +
        'Easting'.padStart(16, ' ') +
        'Elevation'.padStart(16, ' ') +
        '  Code'
    );
    lines.push('-'.repeat(72));

    for (const pt of points) {
      const idStr = pt.id.padEnd(16, ' ').substring(0, 16);
      const northStr = pt.northing.toFixed(4).padStart(16, ' ');
      const eastStr = pt.easting.toFixed(4).padStart(16, ' ');
      const elevStr = pt.elevation.toFixed(4).padStart(16, ' ');
      const codeStr = pt.code ? `  ${pt.code}` : '';

      lines.push(`${idStr}${northStr}${eastStr}${elevStr}${codeStr}`);
    }
  }

  return lines.join('\n') + '\n';
}
