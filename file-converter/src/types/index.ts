export type FileType = 'SDR' | 'DWG' | 'DXF' | 'CSV' | 'TXT' | 'PDF' | 'UNKNOWN';

export type ConversionTarget = 'SDR' | 'DWG' | 'DXF' | 'CSV' | 'TXT' | 'PDF';

export type AngleFormat = 'DECIMAL' | 'DMS' | 'DDD_MMSS';

export interface AngleValue {
  decimalDegrees: number;
  degrees: number;
  minutes: number;
  seconds: number;
  isNegative: boolean;
  formattedDMS: string;
  formattedDDDMMSS: string;
}

export interface SurveyPoint {
  id: string;
  northing: number;
  easting: number;
  elevation: number;
  code: string;
  rawRecord?: string;
}

export interface SDRHeader {
  jobName: string;
  instrument: string;
  serialNumber: string;
  version: string;
  angleUnits: 'DEG' | 'GON' | 'MIL';
  distanceUnits: 'M' | 'FT';
  pressureUnits: string;
  temperatureUnits: string;
  rawRecord?: string;
}

export interface SDRStation {
  pointId: string;
  northing: number;
  easting: number;
  elevation: number;
  instrumentHeight: number;
  code: string;
  rawRecord?: string;
}

export interface SDRObservation {
  stationId: string;
  targetId: string;
  slopeDistance?: number;
  horizontalDistance?: number;
  verticalAngle?: number;
  horizontalAngle?: number;
  targetHeight?: number;
  code?: string;
  rawRecord?: string;
}

export interface ParsedSurveyData {
  header: SDRHeader;
  points: SurveyPoint[];
  stations: SDRStation[];
  observations: SDRObservation[];
  unknownRecords: string[];
}

export interface DetectedFileInfo {
  file: File;
  name: string;
  size: number;
  extension: string;
  detectedType: FileType;
  mimeType: string;
  confidence: number;
  parsedPointsPreview?: SurveyPoint[];
  textPreview?: string[];
  sdrHeader?: SDRHeader;
  detectedAngleFormat?: AngleFormat;
}

export type ConversionStatus =
  | 'idle'
  | 'uploading'
  | 'parsing'
  | 'converting'
  | 'downloading'
  | 'completed'
  | 'error';

export interface ProgressState {
  status: ConversionStatus;
  uploadProgress: number; // 0-100
  conversionProgress: number; // 0-100
  downloadProgress: number; // 0-100
  currentStep: string;
  errorMessage?: string;
  convertedBlob?: Blob;
  convertedFileName?: string;
  convertedFileSize?: number;
  targetFormat?: ConversionTarget;
}

export interface ConverterOptionConfig {
  angleFormat: AngleFormat;
  csvDelimiter: ',' | ';' | '\t';
  txtColumnStyle: 'TAB' | 'ALIGNED';
  pdfPageOrientation: 'PORTRAIT' | 'LANDSCAPE';
  dxfIncludePolyline: boolean;
  dxfLayerName: string;
}
