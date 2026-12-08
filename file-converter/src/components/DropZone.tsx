'use client';

import React, { useRef, useState } from 'react';
import { Language, translations } from '../lib/i18n';
import { UploadCloud, FileText, FileSpreadsheet, Map, ShieldCheck } from 'lucide-react';

interface DropZoneProps {
  lang: Language;
  onFileSelect: (file: File) => void;
  onLoadSample: (sampleType: 'sdr' | 'csv' | 'txt' | 'dxf') => void;
}

export const DropZone: React.FC<DropZoneProps> = ({
  lang,
  onFileSelect,
  onLoadSample,
}) => {
  const t = translations[lang];
  const inputRef = useRef<HTMLInputElement>(null);
  const [isDragOver, setIsDragOver] = useState(false);

  const handleDragOver = (e: React.DragEvent) => {
    e.preventDefault();
    e.stopPropagation();
    setIsDragOver(true);
  };

  const handleDragLeave = (e: React.DragEvent) => {
    e.preventDefault();
    e.stopPropagation();
    setIsDragOver(false);
  };

  const handleDrop = (e: React.DragEvent) => {
    e.preventDefault();
    e.stopPropagation();
    setIsDragOver(false);

    if (e.dataTransfer.files && e.dataTransfer.files.length > 0) {
      onFileSelect(e.dataTransfer.files[0]);
    }
  };

  const handleChange = (e: React.ChangeEvent<HTMLInputElement>) => {
    if (e.target.files && e.target.files.length > 0) {
      onFileSelect(e.target.files[0]);
    }
  };

  return (
    <div className="w-full space-y-4">
      {/* Big Drop Area */}
      <div
        onDragOver={handleDragOver}
        onDragLeave={handleDragLeave}
        onDrop={handleDrop}
        onClick={() => inputRef.current?.click()}
        className={`relative w-full p-8 sm:p-12 rounded-2xl border-2 border-dashed cursor-pointer transition-all text-center flex flex-col items-center justify-center gap-4 ${
          isDragOver
            ? 'border-blue-500 bg-blue-50/50 dark:bg-blue-950/20 scale-[1.01]'
            : 'border-slate-300 dark:border-slate-700 bg-white/50 dark:bg-slate-900/50 hover:border-blue-400 dark:hover:border-blue-500 hover:bg-slate-50/50 dark:hover:bg-slate-800/50'
        }`}
      >
        <input
          ref={inputRef}
          type="file"
          className="hidden"
          onChange={handleChange}
          accept=".sdr,.sdr33,.dwg,.dxf,.csv,.txt,.pdf"
        />

        <div className="p-4 rounded-full bg-blue-100 dark:bg-blue-950/50 text-blue-600 dark:text-blue-400">
          <UploadCloud className="w-8 h-8 sm:w-10 sm:h-10 animate-pulse" />
        </div>

        <div className="space-y-1 max-w-lg">
          <h3 className="text-base sm:text-lg font-bold text-slate-800 dark:text-slate-100">
            {t.dropZoneTitle}
          </h3>
          <p className="text-xs sm:text-sm text-slate-500 dark:text-slate-400">
            {t.dropZoneSubtitle}
          </p>
        </div>

        <div className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-slate-100 dark:bg-slate-800 text-xs font-medium text-slate-600 dark:text-slate-400">
          <ShieldCheck className="w-3.5 h-3.5 text-emerald-500" />
          <span>{t.browserOnlyNotice}</span>
        </div>
      </div>

      {/* Quick Sample Buttons */}
      <div className="flex flex-wrap items-center justify-center gap-2 pt-2">
        <span className="text-xs font-medium text-slate-500 dark:text-slate-400">
          {t.sampleFilesTitle}
        </span>
        <button
          onClick={() => onLoadSample('sdr')}
          className="inline-flex items-center gap-1 px-2.5 py-1 rounded-lg bg-blue-50 dark:bg-blue-950/40 text-blue-700 dark:text-blue-300 text-xs font-semibold hover:bg-blue-100 dark:hover:bg-blue-900/50 transition-colors border border-blue-200 dark:border-blue-800"
        >
          <Map className="w-3.5 h-3.5" />
          <span>SDR33 Sample</span>
        </button>
        <button
          onClick={() => onLoadSample('csv')}
          className="inline-flex items-center gap-1 px-2.5 py-1 rounded-lg bg-emerald-50 dark:bg-emerald-950/40 text-emerald-700 dark:text-emerald-300 text-xs font-semibold hover:bg-emerald-100 dark:hover:bg-emerald-900/50 transition-colors border border-emerald-200 dark:border-emerald-800"
        >
          <FileSpreadsheet className="w-3.5 h-3.5" />
          <span>CSV Sample</span>
        </button>
        <button
          onClick={() => onLoadSample('dxf')}
          className="inline-flex items-center gap-1 px-2.5 py-1 rounded-lg bg-purple-50 dark:bg-purple-950/40 text-purple-700 dark:text-purple-300 text-xs font-semibold hover:bg-purple-100 dark:hover:bg-purple-900/50 transition-colors border border-purple-200 dark:border-purple-800"
        >
          <FileText className="w-3.5 h-3.5" />
          <span>DXF Sample</span>
        </button>
        <button
          onClick={() => onLoadSample('txt')}
          className="inline-flex items-center gap-1 px-2.5 py-1 rounded-lg bg-amber-50 dark:bg-amber-950/40 text-amber-700 dark:text-amber-300 text-xs font-semibold hover:bg-amber-100 dark:hover:bg-amber-900/50 transition-colors border border-amber-200 dark:border-amber-800"
        >
          <FileText className="w-3.5 h-3.5" />
          <span>TXT Sample</span>
        </button>
      </div>
    </div>
  );
};
