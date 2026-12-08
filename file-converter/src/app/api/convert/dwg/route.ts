import { NextRequest, NextResponse } from 'next/server';
import { parseSDR33 } from '../../../../lib/converters/sdr33.ts';
import { convertSdrToDwgServer } from '../../../../lib/converters/dwg.ts';

// Rate limiting in-memory map
const rateLimitMap = new Map<string, { count: number; lastReset: number }>();

function checkRateLimit(ip: string, limit: number = 20, windowMs: number = 60000): boolean {
  const now = Date.now();
  const entry = rateLimitMap.get(ip) || { count: 0, lastReset: now };

  if (now - entry.lastReset > windowMs) {
    entry.count = 1;
    entry.lastReset = now;
  } else {
    entry.count += 1;
  }

  rateLimitMap.set(ip, entry);
  return entry.count <= limit;
}

export async function POST(req: NextRequest) {
  const clientIp = req.headers.get('x-forwarded-for') || '127.0.0.1';

  // Basic rate limiting
  if (!checkRateLimit(clientIp)) {
    return NextResponse.json(
      { error: 'Rate limit exceeded. Please wait a minute before trying again.' },
      { status: 429 }
    );
  }

  try {
    const formData = await req.formData();
    const file = formData.get('file') as File | null;

    if (!file) {
      return NextResponse.json({ error: 'No file uploaded.' }, { status: 400 });
    }

    // Limit serverless body size check (4.5 MB)
    if (file.size > 4.5 * 1024 * 1024) {
      return NextResponse.json(
        {
          error:
            'File size exceeds the 4.5 MB serverless upload limit. Please use client-side DXF conversion or a smaller file.',
        },
        { status: 413 }
      );
    }

    const text = await file.text();
    const sdrData = parseSDR33(text);

    if (sdrData.points.length === 0) {
      return NextResponse.json(
        { error: 'No valid survey points found in the SDR file.' },
        { status: 400 }
      );
    }

    const result = await convertSdrToDwgServer(
      sdrData.points,
      sdrData.header.jobName || 'SURVEY'
    );

    if (!result.success) {
      return NextResponse.json(
        {
          error: result.errorMessage,
          requiredEnvVar: result.requiredEnvVar,
          fallbackOptionAvailable: result.fallbackOptionAvailable,
        },
        { status: 503 }
      );
    }

    const fileName = `${file.name.replace(/\.[^/.]+$/, '')}.dwg`;

    return new NextResponse(result.dwgBuffer, {
      status: 200,
      headers: {
        'Content-Type': 'application/x-dwg',
        'Content-Disposition': `attachment; filename="${fileName}"`,
      },
    });
  } catch (err: unknown) {
    return NextResponse.json(
      { error: err instanceof Error ? err.message : 'DWG conversion failed.' },
      { status: 500 }
    );
  }
}
