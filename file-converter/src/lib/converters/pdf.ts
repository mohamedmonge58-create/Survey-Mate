import { PDFDocument, StandardFonts, rgb } from 'pdf-lib';
import type { SurveyPoint } from '../../types/index.ts';

/**
 * Creates a clean, professional PDF document from SurveyPoint[] or raw TXT lines.
 * Supports multi-page pagination, headers, footers with page numbers, and tabular formatting.
 */
export async function generatePDFFromPoints(
  points: SurveyPoint[],
  title: string = 'Survey Point Coordinate Report'
): Promise<Uint8Array> {
  const pdfDoc = await PDFDocument.create();
  const font = await pdfDoc.embedFont(StandardFonts.Helvetica);
  const fontBold = await pdfDoc.embedFont(StandardFonts.HelveticaBold);

  const pageSize: [number, number] = [595.28, 841.89]; // A4 Size in points
  const margin = 40;
  const contentWidth = pageSize[0] - margin * 2;
  const rowHeight = 22;

  let page = pdfDoc.addPage(pageSize);
  let y = pageSize[1] - margin;

  // Title Header
  page.drawText(title, {
    x: margin,
    y: y - 10,
    size: 18,
    font: fontBold,
    color: rgb(0.08, 0.18, 0.36),
  });

  page.drawText(`Generated on: ${new Date().toLocaleDateString()} | Total Points: ${points.length}`, {
    x: margin,
    y: y - 28,
    size: 10,
    font,
    color: rgb(0.4, 0.4, 0.4),
  });

  y -= 50;

  // Table Header Box
  page.drawRectangle({
    x: margin,
    y: y - rowHeight,
    width: contentWidth,
    height: rowHeight,
    color: rgb(0.9, 0.94, 0.98),
  });

  const cols = [
    { name: 'Point ID', x: margin + 10, width: 90 },
    { name: 'Northing (N)', x: margin + 110, width: 110 },
    { name: 'Easting (E)', x: margin + 220, width: 110 },
    { name: 'Elevation (Z)', x: margin + 330, width: 90 },
    { name: 'Code', x: margin + 430, width: 80 },
  ];

  for (const col of cols) {
    page.drawText(col.name, {
      x: col.x,
      y: y - 16,
      size: 10,
      font: fontBold,
      color: rgb(0.1, 0.2, 0.4),
    });
  }

  y -= rowHeight + 5;

  let pageCount = 1;

  for (let i = 0; i < points.length; i++) {
    const pt = points[i];

    // Page overflow check
    if (y < margin + 40) {
      // Add Footer Page Number to current page
      page.drawText(`Page ${pageCount}`, {
        x: pageSize[0] / 2 - 15,
        y: margin - 15,
        size: 9,
        font,
        color: rgb(0.5, 0.5, 0.5),
      });

      pageCount++;
      page = pdfDoc.addPage(pageSize);
      y = pageSize[1] - margin - 20;

      // Repeat Table Header
      page.drawRectangle({
        x: margin,
        y: y - rowHeight,
        width: contentWidth,
        height: rowHeight,
        color: rgb(0.9, 0.94, 0.98),
      });

      for (const col of cols) {
        page.drawText(col.name, {
          x: col.x,
          y: y - 16,
          size: 10,
          font: fontBold,
          color: rgb(0.1, 0.2, 0.4),
        });
      }

      y -= rowHeight + 5;
    }

    // Alternating Row Shading
    if (i % 2 === 1) {
      page.drawRectangle({
        x: margin,
        y: y - rowHeight + 4,
        width: contentWidth,
        height: rowHeight,
        color: rgb(0.97, 0.98, 1.0),
      });
    }

    page.drawText(pt.id, { x: cols[0].x, y: y - 14, size: 9, font });
    page.drawText(pt.northing.toFixed(4), { x: cols[1].x, y: y - 14, size: 9, font });
    page.drawText(pt.easting.toFixed(4), { x: cols[2].x, y: y - 14, size: 9, font });
    page.drawText(pt.elevation.toFixed(4), { x: cols[3].x, y: y - 14, size: 9, font });
    page.drawText(pt.code || '-', { x: cols[4].x, y: y - 14, size: 9, font });

    y -= rowHeight;
  }

  // Footer on final page
  page.drawText(`Page ${pageCount}`, {
    x: pageSize[0] / 2 - 15,
    y: margin - 15,
    size: 9,
    font,
    color: rgb(0.5, 0.5, 0.5),
  });

  return await pdfDoc.save();
}

/**
 * Creates PDF from raw text lines with pagination.
 */
export async function generatePDFFromText(
  textLines: string[],
  title: string = 'Survey Document Report'
): Promise<Uint8Array> {
  const pdfDoc = await PDFDocument.create();
  const font = await pdfDoc.embedFont(StandardFonts.Courier);
  const fontBold = await pdfDoc.embedFont(StandardFonts.HelveticaBold);

  const pageSize: [number, number] = [595.28, 841.89];
  const margin = 40;
  const lineSpacing = 16;

  let page = pdfDoc.addPage(pageSize);
  let y = pageSize[1] - margin;

  page.drawText(title, {
    x: margin,
    y: y - 10,
    size: 16,
    font: fontBold,
    color: rgb(0.1, 0.2, 0.4),
  });

  y -= 40;

  for (const line of textLines) {
    if (y < margin + 30) {
      page = pdfDoc.addPage(pageSize);
      y = pageSize[1] - margin;
    }

    page.drawText(line.substring(0, 85), {
      x: margin,
      y: y,
      size: 9,
      font,
      color: rgb(0.15, 0.15, 0.15),
    });

    y -= lineSpacing;
  }

  return await pdfDoc.save();
}
