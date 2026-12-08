import { NextRequest, NextResponse } from 'next/server';
import { DwgManifestManager } from '../../../../lib/dwg-converter/manifest.ts';
import { DwgJobCleanupManager } from '../../../../lib/dwg-converter/cleanup.ts';
import { LocalDwgProvider } from '../../../../lib/dwg-converter/providers/local-provider.ts';

// Configurable Max Upload Size (10 MB)
const MAX_UPLOAD_SIZE_BYTES = 10 * 1024 * 1024;

// Active DWG Converter Provider Instance
const dwgProvider = new LocalDwgProvider();

// Basic rate limiter
const rateLimitMap = new Map<string, { count: number; lastReset: number }>();
function checkRateLimit(ip: string, limit: number = 30, windowMs: number = 60000): boolean {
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

export async function GET(req: NextRequest) {
  const { searchParams } = new URL(req.url);
  const jobId = searchParams.get('jobId');
  const action = searchParams.get('action');

  if (action === 'health') {
    const health = await dwgProvider.checkHealth();
    return NextResponse.json(health, { status: 200 });
  }

  if (!jobId) {
    return NextResponse.json({ error: 'Missing jobId parameter' }, { status: 400 });
  }

  // Purge old expired jobs
  DwgJobCleanupManager.purgeExpiredJobs();

  const result = await dwgProvider.getConversionResult(jobId);
  if (!result || !result.manifest) {
    return NextResponse.json({ error: `Conversion job ${jobId} not found or expired` }, { status: 404 });
  }

  return NextResponse.json(
    {
      manifest: result.manifest,
      dxfContent: result.dxfContent,
    },
    { status: 200 }
  );
}

export async function POST(req: NextRequest) {
  const clientIp = req.headers.get('x-forwarded-for') || '127.0.0.1';
  if (!checkRateLimit(clientIp)) {
    return NextResponse.json(
      { error: 'Rate limit exceeded. Please wait a minute before retrying.' },
      { status: 429 }
    );
  }

  try {
    const formData = await req.formData();
    const file = formData.get('file') as File | null;

    if (!file) {
      return NextResponse.json({ error: 'No DWG file uploaded.' }, { status: 400 });
    }

    if (file.size > MAX_UPLOAD_SIZE_BYTES) {
      return NextResponse.json(
        {
          error: `File size (${(file.size / 1024 / 1024).toFixed(1)}MB) exceeds maximum limit of 10MB.`,
        },
        { status: 413 }
      );
    }

    const arrayBuffer = await file.arrayBuffer();
    const dwgBuffer = Buffer.from(arrayBuffer);

    // Validate binary signature (AC10xx)
    const header = DwgManifestManager.detectDwgHeader(dwgBuffer);
    if (header === 'NON_DWG' || !header.startsWith('AC10')) {
      return NextResponse.json(
        {
          error: 'Invalid DWG file signature. File does not start with valid AC10xx header bytes.',
        },
        { status: 400 }
      );
    }

    const dwgSha256 = DwgManifestManager.computeSha256(dwgBuffer);
    const sanitizedFileName = DwgManifestManager.sanitizeFilename(file.name);

    // Submit conversion job to active local provider
    const job = await dwgProvider.submitConversion(
      dwgBuffer,
      sanitizedFileName,
      dwgSha256,
      header
    );

    // Verify integrity of output against manifest
    const dxfBuffer = job.dxfContent ? Buffer.from(job.dxfContent, 'utf-8') : undefined;
    const integrity = DwgManifestManager.verifyIntegrity(job.manifest, dwgBuffer, dxfBuffer);

    if (!integrity.valid) {
      return NextResponse.json(
        {
          error: `Conversion integrity verification failed: ${integrity.reason}`,
        },
        { status: 500 }
      );
    }

    return NextResponse.json(
      {
        success: true,
        manifest: job.manifest,
        dxfContent: job.dxfContent,
      },
      { status: 200 }
    );
  } catch (err: unknown) {
    return NextResponse.json(
      { error: err instanceof Error ? err.message : 'DWG conversion failed.' },
      { status: 500 }
    );
  }
}

export async function DELETE(req: NextRequest) {
  const { searchParams } = new URL(req.url);
  const jobId = searchParams.get('jobId');

  if (!jobId) {
    return NextResponse.json({ error: 'Missing jobId parameter' }, { status: 400 });
  }

  const cancelled = await dwgProvider.cancelConversion(jobId);
  if (cancelled) {
    return NextResponse.json({ success: true, message: `Job ${jobId} cancelled and cleaned up` }, { status: 200 });
  }

  return NextResponse.json({ error: `Job ${jobId} not found` }, { status: 404 });
}
