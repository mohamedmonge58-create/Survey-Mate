'use client';

import React from 'react';
import { ProgressState } from '../types';
import { Language, translations } from '../lib/i18n';
import { CheckCircle2, AlertCircle, Download, RefreshCw, Loader2, ArrowLeft } from 'lucide-react';

interface ProgressCardProps {
  progress: ProgressState;
  lang: Language;
  onDownloadAgain: () => void;
  onReset: () => void;
  onRetry: () => void;
}

export const ProgressCard: React.FC<ProgressCardProps> = ({
  progress,
  lang,
  onDownloadAgain,
  onReset,
  onRetry,
}) => {
  const t = translations[lang];

  const formatSize = (bytes?: number): string => {
    if (!bytes) return '';
    if (bytes < 1024) return `${bytes} B`;
    if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)} KB`;
    return `${(bytes / (1024 * 1024)).toFixed(2)} MB`;
  };

  const isComplete = progress.status === 'completed';
  const isError = progress.status === 'error';

  return (
    <div className="w-full bg-white dark:bg-slate-900 rounded-2xl border border-slate-200 dark:border-slate-800 p-6 shadow-sm space-y-6">
      {/* Header Status Icon & Step Title */}
      <div className="flex items-center gap-3">
        {isComplete ? (
          <div className="p-3 rounded-full bg-emerald-100 dark:bg-emerald-950/60 text-emerald-600 dark:text-emerald-400">
            <CheckCircle2 className="w-6 h-6" />
          </div>
        ) : isError ? (
          <div className="p-3 rounded-full bg-red-100 dark:bg-red-950/60 text-red-600 dark:text-red-400">
            <AlertCircle className="w-6 h-6" />
          </div>
        ) : (
          <div className="p-3 rounded-full bg-blue-100 dark:bg-blue-950/60 text-blue-600 dark:text-blue-400">
            <Loader2 className="w-6 h-6 animate-spin" />
          </div>
        )}

        <div>
          <h3 className="text-base font-bold text-slate-800 dark:text-slate-100">
            {isComplete ? t.completed : isError ? t.error : t.progressTitle}
          </h3>
          <p className="text-xs text-slate-500 dark:text-slate-400">
            {progress.currentStep}
          </p>
        </div>
      </div>

      {/* Progress Bars (Upload, Conversion, Download) */}
      {!isError && !isComplete && (
        <div className="space-y-4 pt-2">
          {/* Upload Progress Bar */}
          {progress.uploadProgress > 0 && progress.uploadProgress < 100 && (
            <div className="space-y-1.5">
              <div className="flex justify-between text-xs font-semibold text-slate-600 dark:text-slate-400">
                <span>{t.uploading}</span>
                <span>{progress.uploadProgress}%</span>
              </div>
              <div className="w-full h-2 rounded-full bg-slate-100 dark:bg-slate-800 overflow-hidden">
                <div
                  className="h-full bg-blue-600 transition-all duration-300 rounded-full"
                  style={{ width: `${progress.uploadProgress}%` }}
                />
              </div>
            </div>
          )}

          {/* Conversion Progress Bar */}
          <div className="space-y-1.5">
            <div className="flex justify-between text-xs font-semibold text-slate-600 dark:text-slate-400">
              <span>{t.converting}</span>
              <span>{progress.conversionProgress}%</span>
            </div>
            <div className="w-full h-2 rounded-full bg-slate-100 dark:bg-slate-800 overflow-hidden">
              <div
                className="h-full bg-gradient-to-r from-blue-600 to-indigo-600 transition-all duration-300 rounded-full"
                style={{ width: `${progress.conversionProgress}%` }}
              />
            </div>
          </div>
        </div>
      )}

      {/* Error Message Display */}
      {isError && (
        <div className="p-4 rounded-xl bg-red-50 dark:bg-red-950/30 border border-red-200 dark:border-red-800 space-y-3">
          <p className="text-xs text-red-800 dark:text-red-300 font-medium">
            {progress.errorMessage || 'An error occurred during conversion.'}
          </p>
          <div className="flex items-center gap-2">
            <button
              onClick={onRetry}
              className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg bg-red-600 hover:bg-red-700 text-white text-xs font-bold transition-colors"
            >
              <RefreshCw className="w-3.5 h-3.5" />
              <span>{t.tryAgain}</span>
            </button>
            <button
              onClick={onReset}
              className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg bg-slate-200 dark:bg-slate-800 hover:bg-slate-300 dark:hover:bg-slate-700 text-slate-700 dark:text-slate-300 text-xs font-bold transition-colors"
            >
              <span>{t.convertAnother}</span>
            </button>
          </div>
        </div>
      )}

      {/* Conversion Result & Download Action Buttons */}
      {isComplete && (
        <div className="pt-2 border-t border-slate-100 dark:border-slate-800 space-y-4">
          <div className="flex items-center justify-between p-4 rounded-xl bg-slate-50 dark:bg-slate-800/50 border border-slate-200 dark:border-slate-800">
            <div>
              <p className="text-sm font-bold text-slate-800 dark:text-slate-100">
                {progress.convertedFileName}
              </p>
              {progress.convertedFileSize && (
                <p className="text-xs text-slate-500 dark:text-slate-400">
                  {t.resultSize} {formatSize(progress.convertedFileSize)}
                </p>
              )}
            </div>

            <button
              onClick={onDownloadAgain}
              className="px-4 py-2 rounded-xl bg-emerald-600 hover:bg-emerald-700 text-white text-xs font-bold flex items-center gap-2 transition-colors shadow-md shadow-emerald-500/20 active:scale-95"
            >
              <Download className="w-4 h-4" />
              <span>{t.downloadAgain}</span>
            </button>
          </div>

          <div className="flex justify-end pt-2">
            <button
              onClick={onReset}
              className="inline-flex items-center gap-1.5 text-xs font-bold text-blue-600 dark:text-blue-400 hover:underline"
            >
              <span>{t.convertAnother}</span>
              <ArrowLeft className={`w-3.5 h-3.5 ${lang === 'ar' ? 'rotate-180' : ''}`} />
            </button>
          </div>
        </div>
      )}
    </div>
  );
};
