export type DwgJobState = 'pending' | 'processing' | 'completed' | 'failed' | 'cancelled' | 'expired';

export interface DwgConversionManifest {
  jobId: string;
  sourceFileName: string;
  sourceFileSizeBytes: number;
  sourceDwgSha256: string;
  sourceDwgHeader: string; // e.g. "AC1032"
  outputDxfSha256?: string;
  outputDxfSizeBytes?: number;
  providerIdentifier: string;
  providerVersion?: string;
  conversionTimestamp: string; // ISO-8601
  completionStatus: DwgJobState;
  errorDetails?: string;
  processingTimeMs?: number;
}

export interface DwgConversionJob {
  manifest: DwgConversionManifest;
  dxfContent?: string;
}

export interface IDwgConversionProvider {
  readonly providerName: string;

  /** Checks health and status of conversion provider */
  checkHealth(): Promise<{ healthy: boolean; providerName: string; details: string }>;

  /** Submits binary DWG buffer for conversion */
  submitConversion(
    dwgBuffer: Buffer,
    fileName: string,
    dwgSha256: string,
    dwgHeader: string
  ): Promise<DwgConversionJob>;

  /** Retrieves current status and manifest of conversion job */
  getJobStatus(jobId: string): Promise<DwgConversionJob | null>;

  /** Retrieves converted DXF content string for a completed job */
  getConversionResult(jobId: string): Promise<{ dxfContent?: string; manifest?: DwgConversionManifest } | null>;

  /** Cancels an in-flight conversion job */
  cancelConversion(jobId: string): Promise<boolean>;
}
