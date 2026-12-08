import crypto from 'crypto';
import type { DwgConversionManifest } from './types.ts';

export class DwgManifestManager {
  /** Computes SHA-256 hash of a buffer */
  static computeSha256(buffer: Buffer): string {
    return crypto.createHash('sha256').update(buffer).digest('hex').toUpperCase();
  }

  /** Detects DWG header version string (e.g. AC1032, AC1027) */
  static detectDwgHeader(buffer: Buffer): string {
    if (buffer.length < 6) return 'UNKNOWN';
    const header = buffer.subarray(0, 6).toString('ascii');
    if (header.startsWith('AC10')) {
      return header;
    }
    return 'NON_DWG';
  }

  /** Sanitize filenames against path traversal attacks */
  static sanitizeFilename(rawFilename: string): string {
    const basename = rawFilename.replace(/^.*[\\/]/, '');
    return basename.replace(/[^a-zA-Z0-9_\-\.]/g, '_');
  }

  /** Verifies that a manifest matches a given source DWG buffer and output DXF buffer */
  static verifyIntegrity(
    manifest: DwgConversionManifest,
    dwgBuffer: Buffer,
    dxfBuffer?: Buffer
  ): { valid: boolean; reason?: string } {
    const computedDwgHash = this.computeSha256(dwgBuffer);
    if (computedDwgHash !== manifest.sourceDwgSha256) {
      return {
        valid: false,
        reason: `Source DWG SHA-256 mismatch. Manifest: ${manifest.sourceDwgSha256}, Actual: ${computedDwgHash}`,
      };
    }

    if (dwgBuffer.length !== manifest.sourceFileSizeBytes) {
      return {
        valid: false,
        reason: `Source DWG file size mismatch. Manifest: ${manifest.sourceFileSizeBytes}, Actual: ${dwgBuffer.length}`,
      };
    }

    if (dxfBuffer && manifest.outputDxfSha256) {
      const computedDxfHash = this.computeSha256(dxfBuffer);
      if (computedDxfHash !== manifest.outputDxfSha256) {
        return {
          valid: false,
          reason: `Output DXF SHA-256 mismatch. Manifest: ${manifest.outputDxfSha256}, Actual: ${computedDxfHash}`,
        };
      }
    }

    return { valid: true };
  }
}
