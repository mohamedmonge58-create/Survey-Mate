import fs from 'fs';
import path from 'path';
import os from 'os';

export class DwgJobCleanupManager {
  private static get baseTempDir(): string {
    const dir = path.join(os.tmpdir(), 'survey_mate_dwg_jobs');
    if (!fs.existsSync(dir)) {
      fs.mkdirSync(dir, { recursive: true });
    }
    return dir;
  }

  /** Gets temporary job directory path for a specific jobId */
  static getJobDir(jobId: string): string {
    const jobDir = path.join(this.baseTempDir, jobId);
    if (!fs.existsSync(jobDir)) {
      fs.mkdirSync(jobDir, { recursive: true });
    }
    return jobDir;
  }

  /** Safely writes file to job temporary directory */
  static writeJobFile(jobId: string, filename: string, data: Buffer | string): string {
    const filePath = path.join(this.getJobDir(jobId), filename);
    fs.writeFileSync(filePath, data);
    return filePath;
  }

  /** Safely reads file from job temporary directory */
  static readJobFile(jobId: string, filename: string): Buffer | null {
    const filePath = path.join(this.getJobDir(jobId), filename);
    if (!fs.existsSync(filePath)) return null;
    return fs.readFileSync(filePath);
  }

  /** Cleans up temporary storage directory for a single job */
  static removeJob(jobId: string): boolean {
    try {
      const jobDir = path.join(this.baseTempDir, jobId);
      if (fs.existsSync(jobDir)) {
        fs.rmSync(jobDir, { recursive: true, force: true });
        return true;
      }
    } catch (e: any) {
      console.warn(`[CLEANUP_LOG] removeJob notice for ${jobId}:`, e.message);
    }
    return false;
  }

  /** Cleans up expired jobs older than retentionMs (default: 1 hour) */
  static purgeExpiredJobs(retentionMs: number = 3600000): number {
    let purgedCount = 0;
    const now = Date.now();
    try {
      const entries = fs.readdirSync(this.baseTempDir);
      for (const entry of entries) {
        const entryPath = path.join(this.baseTempDir, entry);
        const stats = fs.statSync(entryPath);
        if (now - stats.mtimeMs > retentionMs) {
          fs.rmSync(entryPath, { recursive: true, force: true });
          purgedCount++;
        }
      }
    } catch (e: any) {
      console.warn('[CLEANUP_LOG] purgeExpiredJobs notice:', e.message);
    }
    return purgedCount;
  }
}
