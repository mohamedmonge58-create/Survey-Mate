'use client';

import React, { useState, useEffect } from 'react';
import { Language, translations } from '../lib/i18n';
import {
  ConversionTarget,
  ConverterOptionConfig,
  DetectedFileInfo,
  ProgressState,
} from '../types';
import { detectFile } from '../lib/detector';
import { convertFile } from '../lib/converters';
import { Header } from '../components/Header';
import { DropZone } from '../components/DropZone';
import { FileCard } from '../components/FileCard';
import { OptionsPanel } from '../components/OptionsPanel';
import { ConversionButtons } from '../components/ConversionButtons';
import { ProgressCard } from '../components/ProgressCard';

export default function HomePage() {
  const [lang, setLang] = useState<Language>('ar');
  const [isDarkMode, setIsDarkMode] = useState<boolean>(false);

  const [fileInfo, setFileInfo] = useState<DetectedFileInfo | null>(null);
  const [selectedTarget, setSelectedTarget] = useState<ConversionTarget | null>(null);

  const [options, setOptions] = useState<ConverterOptionConfig>({
    angleFormat: 'DMS',
    csvDelimiter: ',',
    txtColumnStyle: 'ALIGNED',
    pdfPageOrientation: 'PORTRAIT',
    dxfIncludePolyline: true,
    dxfLayerName: 'POINTS',
  });

  const [progress, setProgress] = useState<ProgressState>({
    status: 'idle',
    uploadProgress: 0,
    conversionProgress: 0,
    downloadProgress: 0,
    currentStep: '',
  });

  const [serverKeyAvailable, setServerKeyAvailable] = useState<boolean>(false);

  // Sync dark class on root html
  useEffect(() => {
    if (isDarkMode) {
      document.documentElement.classList.add('dark');
    } else {
      document.documentElement.classList.remove('dark');
    }
  }, [isDarkMode]);

  // Set document dir attribute based on language
  useEffect(() => {
    document.documentElement.setAttribute('dir', lang === 'ar' ? 'rtl' : 'ltr');
    document.documentElement.setAttribute('lang', lang);
  }, [lang]);

  // Check if server DWG endpoint key is configured
  useEffect(() => {
    fetch('/api/convert/dwg', { method: 'HEAD' })
      .then((res) => {
        // If status is 405 (method not allowed) or 400, endpoint exists
        setServerKeyAvailable(res.status !== 503);
      })
      .catch(() => setServerKeyAvailable(false));
  }, []);

  const t = translations[lang];

  const handleFileSelect = async (file: File) => {
    setProgress({
      status: 'idle',
      uploadProgress: 0,
      conversionProgress: 0,
      downloadProgress: 0,
      currentStep: '',
    });
    setSelectedTarget(null);

    const detected = await detectFile(file);
    setFileInfo(detected);
  };

  const handleLoadSample = async (sampleType: 'sdr' | 'csv' | 'txt' | 'dxf') => {
    try {
      const res = await fetch(`/samples/sample.${sampleType}`);
      const text = await res.text();
      const blob = new Blob([text], { type: 'text/plain' });
      const sampleFile = new File([blob], `sample.${sampleType}`, {
        type: 'text/plain',
      });
      await handleFileSelect(sampleFile);
    } catch (e: any) {
      console.error('[PAGE_ERROR] Sample load failed:', e);
    }
  };

  const triggerDownload = (blob: Blob, fileName: string) => {
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = fileName;
    document.body.appendChild(a);
    a.click();
    document.body.removeChild(a);
    setTimeout(() => URL.revokeObjectURL(url), 1000);
  };

  const executeConversion = async (target: ConversionTarget) => {
    if (!fileInfo) return;

    setSelectedTarget(target);
    setProgress({
      status: 'parsing',
      uploadProgress: 0,
      conversionProgress: 10,
      downloadProgress: 0,
      currentStep: 'Preparing file conversion...',
    });

    try {
      const { blob, fileName } = await convertFile(
        fileInfo.file,
        fileInfo.detectedType,
        target,
        options,
        (updatedState) => {
          setProgress((prev) => ({ ...prev, ...updatedState }));
        }
      );

      triggerDownload(blob, fileName);

      setProgress((prev) => ({
        ...prev,
        status: 'completed',
        convertedBlob: blob,
        convertedFileName: fileName,
        convertedFileSize: blob.size,
        currentStep: 'Conversion completed and file downloaded!',
      }));
    } catch (err: unknown) {
      setProgress((prev) => ({
        ...prev,
        status: 'error',
        errorMessage: err instanceof Error ? err.message : 'Conversion failed.',
      }));
    }
  };

  const handleDownloadAgain = () => {
    if (progress.convertedBlob && progress.convertedFileName) {
      triggerDownload(progress.convertedBlob, progress.convertedFileName);
    }
  };

  const handleReset = () => {
    setFileInfo(null);
    setSelectedTarget(null);
    setProgress({
      status: 'idle',
      uploadProgress: 0,
      conversionProgress: 0,
      downloadProgress: 0,
      currentStep: '',
    });
  };

  return (
    <div className="min-h-screen bg-slate-50 dark:bg-slate-950 text-slate-900 dark:text-slate-100 font-sans transition-colors flex flex-col">
      {/* Header */}
      <Header
        lang={lang}
        onLanguageChange={setLang}
        isDarkMode={isDarkMode}
        onThemeToggle={() => setIsDarkMode(!isDarkMode)}
      />

      {/* Main Content Container */}
      <main className="flex-1 max-w-4xl w-full mx-auto px-4 sm:px-6 py-8 space-y-8">
        {/* Title Hero */}
        <div className="text-center space-y-2 max-w-2xl mx-auto">
          <h2 className="text-2xl sm:text-3xl font-extrabold tracking-tight bg-gradient-to-r from-blue-600 via-indigo-600 to-purple-600 dark:from-blue-400 dark:via-indigo-400 dark:to-purple-400 bg-clip-text text-transparent">
            {t.appTitle}
          </h2>
          <p className="text-xs sm:text-sm text-slate-600 dark:text-slate-400 font-medium leading-relaxed">
            {t.appSubtitle}
          </p>
        </div>

        {/* Workflow State Machine */}
        {!fileInfo ? (
          /* Step 1: Upload / DropZone */
          <DropZone
            lang={lang}
            onFileSelect={handleFileSelect}
            onLoadSample={handleLoadSample}
          />
        ) : (
          /* Steps 2..5: File Selected -> Options -> Convert -> Progress */
          <div className="space-y-6">
            {/* Detected File Card */}
            <FileCard info={fileInfo} lang={lang} onClear={handleReset} />

            {/* Options Panel */}
            <OptionsPanel
              options={options}
              onChange={setOptions}
              lang={lang}
            />

            {/* Conversion Buttons OR Active Progress Card */}
            {progress.status === 'idle' ? (
              <ConversionButtons
                fileInfo={fileInfo}
                lang={lang}
                onSelectConversion={executeConversion}
                serverKeyAvailable={serverKeyAvailable}
              />
            ) : (
              <ProgressCard
                progress={progress}
                lang={lang}
                onDownloadAgain={handleDownloadAgain}
                onReset={handleReset}
                onRetry={() => selectedTarget && executeConversion(selectedTarget)}
              />
            )}
          </div>
        )}
      </main>

      {/* Footer */}
      <footer className="w-full border-t border-slate-200 dark:border-slate-800 py-6 text-center text-xs text-slate-500 dark:text-slate-400">
        <p>{t.footerText}</p>
      </footer>
    </div>
  );
}
