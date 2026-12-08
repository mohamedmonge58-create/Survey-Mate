import fs from 'fs';
import path from 'path';
import { execSync } from 'child_process';
import crypto from 'crypto';
import type { DwgConversionJob, DwgConversionManifest, IDwgConversionProvider } from '../types.ts';
import { DwgManifestManager } from '../manifest.ts';
import { DwgJobCleanupManager } from '../cleanup.ts';

export class LocalDwgProvider implements IDwgConversionProvider {
  readonly providerName = 'local-dwg-provider';

  private jobs = new Map<string, DwgConversionJob>();

  private getDwg2DxfPath(): string | null {
    if (process.env.LIBREDWG_PATH && fs.existsSync(process.env.LIBREDWG_PATH)) {
      return process.env.LIBREDWG_PATH;
    }

    const candidatePaths = [
      path.join(process.cwd(), 'tools', 'libredwg', 'dwg2dxf.exe'),
      path.join(process.cwd(), '..', 'tools', 'libredwg', 'dwg2dxf.exe'),
      'C:\\Monge\\survey_mate\\tools\\libredwg\\dwg2dxf.exe',
    ];

    for (const cand of candidatePaths) {
      if (fs.existsSync(cand)) {
        return cand;
      }
    }

    try {
      execSync('dwg2dxf --version', { stdio: 'ignore' });
      return 'dwg2dxf';
    } catch (e: any) {
      console.warn(`[LOCAL_PROVIDER] dwg2dxf version check notice: ${e.message}`);
      return null;
    }
  }

  async checkHealth(): Promise<{ healthy: boolean; providerName: string; details: string }> {
    const exePath = this.getDwg2DxfPath();
    if (!exePath) {
      return {
        healthy: false,
        providerName: this.providerName,
        details: 'LibreDWG executable (dwg2dxf) not found in environment.',
      };
    }
    return {
      healthy: true,
      providerName: this.providerName,
      details: `Local LibreDWG converter online (${exePath}).`,
    };
  }

  async submitConversion(
    dwgBuffer: Buffer,
    fileName: string,
    dwgSha256: string,
    dwgHeader: string
  ): Promise<DwgConversionJob> {
    const startTime = Date.now();
    const jobId = `dwg_job_${Date.now()}_${crypto.randomBytes(4).toString('hex')}`;
    const sanitizedName = DwgManifestManager.sanitizeFilename(fileName);

    const exePath = this.getDwg2DxfPath();
    if (!exePath) {
      throw new Error('LibreDWG conversion engine (dwg2dxf.exe) is not installed in the environment.');
    }

    // Save input DWG in job temp storage
    const dwgPath = DwgJobCleanupManager.writeJobFile(jobId, 'input.dwg', dwgBuffer);
    const jobDir = DwgJobCleanupManager.getJobDir(jobId);
    const tempDxfPath = path.join(jobDir, 'converted.dxf');

    // 1. Delete tempDxfPath BEFORE running dwg2dxf
    if (fs.existsSync(tempDxfPath)) {
      try {
        fs.unlinkSync(tempDxfPath);
      } catch (e: any) {
        console.warn(`[LOCAL_PROVIDER] Pre-execution temp file unlink notice: ${e.message}`);
      }
    }

    let processExitCode = 0;
    let processStderr = '';

    // 2. Execute LibreDWG binary dwg2dxf -y -o out.dxf input.dwg
    try {
      execSync(`"${exePath}" -y -o "${tempDxfPath}" "${dwgPath}"`, {
        timeout: 60000,
        encoding: 'utf-8',
        maxBuffer: 30 * 1024 * 1024,
      });
    } catch (err: any) {
      processExitCode = err.status || 1;
      processStderr = err.stderr || err.message || '';
    }

    // 3. Treat processExitCode != 0 as FAILED even if a file exists on disk
    if (processExitCode !== 0) {
      throw new Error(`LibreDWG dwg2dxf execution failed for ${sanitizedName} (Exit code ${processExitCode}): ${processStderr}`);
    }

    if (!fs.existsSync(tempDxfPath)) {
      throw new Error(`LibreDWG dwg2dxf output file missing for ${sanitizedName}`);
    }

    const dxfContent = fs.readFileSync(tempDxfPath, 'utf-8');

    // 4. Validate DXF output size and re-open with ezdxf via Python validator
    if (!dxfContent || dxfContent.length < 100 * 1024) {
      throw new Error(`Generated DXF payload for ${sanitizedName} is below minimum size threshold (${dxfContent?.length || 0} bytes).`);
    }

    try {
      const pyEscapedPath = tempDxfPath.replace(/\\/g, '/');
      const validatorScript = `import ezdxf; from ezdxf import recover; doc, auditor = recover.readfile('${pyEscapedPath}'); print(int(auditor.has_errors)); print(len(doc.modelspace()))`;
      const valOutput = execSync(`python -c "${validatorScript}"`, { encoding: 'utf-8', timeout: 15000 }).trim().split('\n');
      const errorVal = parseInt(valOutput[0], 10);
      const mspCount = parseInt(valOutput[1], 10);

      if (Number.isNaN(errorVal) || Number.isNaN(mspCount)) {
        throw new Error(`DXF validation failed for ${sanitizedName}: validator returned NaN/invalid numbers.`);
      }

      if (errorVal === 1) {
        throw new Error(`DXF validation failed for ${sanitizedName}: ezdxf auditor reported errors.`);
      }

      if (mspCount < 100) {
        throw new Error(`DXF validation failed for ${sanitizedName}: modelspace entity count (${mspCount}) is lower than required threshold.`);
      }
    } catch (e: any) {
      throw new Error(`DXF validator failure for ${sanitizedName}: ${e.message || e}`);
    }

    const dxfBuffer = Buffer.from(dxfContent, 'utf-8');
    const dxfSha256 = DwgManifestManager.computeSha256(dxfBuffer);

    DwgJobCleanupManager.writeJobFile(jobId, 'output.dxf', dxfBuffer);

    const manifest: DwgConversionManifest = {
      jobId,
      sourceFileName: sanitizedName,
      sourceFileSizeBytes: dwgBuffer.length,
      sourceDwgSha256: dwgSha256,
      sourceDwgHeader: dwgHeader,
      outputDxfSha256: dxfSha256,
      outputDxfSizeBytes: dxfBuffer.length,
      providerIdentifier: this.providerName,
      providerVersion: 'LibreDWG 0.13.3',
      conversionTimestamp: new Date().toISOString(),
      completionStatus: 'completed',
      processingTimeMs: Date.now() - startTime,
    };

    DwgJobCleanupManager.writeJobFile(jobId, 'manifest.json', JSON.stringify(manifest, null, 2));

    const job: DwgConversionJob = {
      manifest,
      dxfContent,
    };

    this.jobs.set(jobId, job);
    return job;
  }

  async getJobStatus(jobId: string): Promise<DwgConversionJob | null> {
    if (this.jobs.has(jobId)) {
      return this.jobs.get(jobId)!;
    }

    const manifestBuffer = DwgJobCleanupManager.readJobFile(jobId, 'manifest.json');
    if (manifestBuffer) {
      const manifest = JSON.parse(manifestBuffer.toString('utf-8')) as DwgConversionManifest;
      return { manifest };
    }

    return null;
  }

  async getConversionResult(jobId: string): Promise<{ dxfContent?: string; manifest?: DwgConversionManifest } | null> {
    const job = await this.getJobStatus(jobId);
    if (!job) return null;

    const dxfBuffer = DwgJobCleanupManager.readJobFile(jobId, 'output.dxf');
    if (dxfBuffer) {
      return {
        dxfContent: dxfBuffer.toString('utf-8'),
        manifest: job.manifest,
      };
    }

    return null;
  }

  async cancelConversion(jobId: string): Promise<boolean> {
    if (this.jobs.has(jobId)) {
      DwgJobCleanupManager.removeJob(jobId);
      this.jobs.delete(jobId);
      return true;
    }
    return false;
  }
}
