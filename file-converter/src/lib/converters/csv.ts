import type { SurveyPoint } from '../../types/index.ts';

/**
 * Parses CSV/TSV survey point data.
 * Auto-detects delimiter (comma, tab, semicolon) and column headers (Point, Northing, Easting, Elevation, Code).
 */
export function parseCSV(content: string): SurveyPoint[] {
  const lines = content.split(/\r?\n/).map((l) => l.trim()).filter((l) => l.length > 0);
  if (lines.length === 0) return [];

  // Detect delimiter
  const firstLine = lines[0];
  let delimiter = ',';
  if (firstLine.includes('\t')) delimiter = '\t';
  else if (firstLine.includes(';') && !firstLine.includes(',')) delimiter = ';';

  // Check if first row is header
  let startIndex = 0;
  let colIdx = { id: 0, northing: 1, easting: 2, elevation: 3, code: 4 };

  const firstCols = firstLine.split(delimiter).map((c) => c.trim().toLowerCase());
  const hasHeader = firstCols.some((c) =>
    ['point', 'pt', 'id', 'p', 'northing', 'north', 'n', 'easting', 'east', 'e', 'elevation', 'elev', 'z', 'code', 'desc'].includes(c)
  );

  if (hasHeader) {
    startIndex = 1;
    firstCols.forEach((col, i) => {
      if (['point', 'pt', 'id', 'p', 'pnt', 'point_id', 'pointid'].includes(col)) colIdx.id = i;
      else if (['northing', 'north', 'n', 'y'].includes(col)) colIdx.northing = i;
      else if (['easting', 'east', 'e', 'x'].includes(col)) colIdx.easting = i;
      else if (['elevation', 'elev', 'z', 'el', 'height', 'h'].includes(col)) colIdx.elevation = i;
      else if (['code', 'desc', 'description', 'feature'].includes(col)) colIdx.code = i;
    });
  }

  const points: SurveyPoint[] = [];

  for (let i = startIndex; i < lines.length; i++) {
    const rawCols = lines[i].split(delimiter).map((c) => c.trim().replace(/^["']|["']$/g, ''));
    if (rawCols.length < 2) continue;

    const id = rawCols[colIdx.id] || `PT_${i}`;
    const northing = parseFloat(rawCols[colIdx.northing]);
    const easting = parseFloat(rawCols[colIdx.easting]);
    const elevation = parseFloat(rawCols[colIdx.elevation]) || 0;
    const code = rawCols[colIdx.code] || '';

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
 * Writes SurveyPoint[] into clean CSV string.
 */
export function writeCSV(points: SurveyPoint[], delimiter: string = ','): string {
  const lines: string[] = [];
  lines.push(['Point', 'Northing', 'Easting', 'Elevation', 'Code'].join(delimiter));

  for (const pt of points) {
    lines.push(
      [
        pt.id,
        pt.northing.toFixed(4),
        pt.easting.toFixed(4),
        pt.elevation.toFixed(4),
        pt.code || '',
      ].join(delimiter)
    );
  }

  return lines.join('\n') + '\n';
}
