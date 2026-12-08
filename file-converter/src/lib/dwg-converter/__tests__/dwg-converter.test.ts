import fs from 'fs';
import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { DwgManifestManager } from '../manifest.ts';
import { DwgJobCleanupManager } from '../cleanup.ts';
import { LocalDwgProvider } from '../providers/local-provider.ts';

describe('DWG Converter Backend Infrastructure & Local Provider Tests', () => {
  const sampleDwgBuffer = Buffer.from('AC1032\x00\x00\x00\x00\x00\x00BINARY_DWG_HEADER_PAYLOAD');
  const sampleSha256 = DwgManifestManager.computeSha256(sampleDwgBuffer);

  it('1. DwgManifestManager calculates SHA-256 and detects AC10xx DWG header', () => {
    const header = DwgManifestManager.detectDwgHeader(sampleDwgBuffer);
    assert.equal(header, 'AC1032');
    assert.equal(sampleSha256.length, 64);

    const nonDwgHeader = DwgManifestManager.detectDwgHeader(Buffer.from('INVALID_HEADER'));
    assert.equal(nonDwgHeader, 'NON_DWG');
  });

  it('2. LocalDwgProvider health check returns health details', async () => {
    const provider = new LocalDwgProvider();
    assert.equal(provider.providerName, 'local-dwg-provider');

    const health = await provider.checkHealth();
    assert.ok(health.providerName === 'local-dwg-provider');
  });

  it('3. DwgJobCleanupManager manages job temp files and cleanup', () => {
    const testJobId = `temp_job_${Date.now()}`;
    const filePath = DwgJobCleanupManager.writeJobFile(testJobId, 'test.txt', 'TEMP_DATA');
    assert.ok(filePath.includes(testJobId));

    const readData = DwgJobCleanupManager.readJobFile(testJobId, 'test.txt');
    assert.ok(readData);
    assert.equal(readData.toString('utf-8'), 'TEMP_DATA');

    const removed = DwgJobCleanupManager.removeJob(testJobId);
    assert.equal(removed, true);

    const readAfterRemove = DwgJobCleanupManager.readJobFile(testJobId, 'test.txt');
    assert.equal(readAfterRemove, null);
  });

  it('4. LocalDwgProvider converts real GSAT.dwg binary file to valid DXF', async () => {
    const gsatPath = 'C:\\Users\\HP - Z440\\Downloads\\GSAT.dwg';
    if (!fs.existsSync(gsatPath)) return;

    const gsatBuffer = fs.readFileSync(gsatPath);
    const gsatSha256 = DwgManifestManager.computeSha256(gsatBuffer);
    const header = DwgManifestManager.detectDwgHeader(gsatBuffer);

    assert.equal(gsatBuffer.length, 870350);
    assert.equal(gsatSha256, 'EA828BC2647E423EC3498F9389C3D6FFE71C216BEB22CBB3B4A192D2DE086ACF');
    assert.equal(header, 'AC1032');

    const provider = new LocalDwgProvider();
    const health = await provider.checkHealth();
    assert.equal(health.healthy, true);

    const job = await provider.submitConversion(gsatBuffer, 'GSAT.dwg', gsatSha256, header);
    assert.equal(job.manifest.completionStatus, 'completed');
    assert.equal(job.manifest.providerVersion, 'LibreDWG 0.13.3');
    assert.ok(job.dxfContent && job.dxfContent.length > 500000);
    assert.ok(job.dxfContent.includes('SECTION'));
    assert.ok(job.dxfContent.includes('ENTITIES'));

    // Verify integrity
    const dxfBuffer = Buffer.from(job.dxfContent, 'utf-8');
    const integrity = DwgManifestManager.verifyIntegrity(job.manifest, gsatBuffer, dxfBuffer);
    assert.equal(integrity.valid, true);

    // Clean up
    DwgJobCleanupManager.removeJob(job.manifest.jobId);
  });
});
