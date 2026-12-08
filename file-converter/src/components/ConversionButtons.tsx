'use client';

import React from 'react';
import { ConversionTarget, DetectedFileInfo } from '../types';
import { Language, translations } from '../lib/i18n';
import { getAvailableConversions } from '../lib/detector';
import { ArrowRight, AlertTriangle, Download, Zap } from 'lucide-react';

interface ConversionButtonsProps {
  fileInfo: DetectedFileInfo;
  lang: Language;
  onSelectConversion: (target: ConversionTarget) => void;
  serverKeyAvailable: boolean;
}

export const ConversionButtons: React.FC<ConversionButtonsProps> = ({
  fileInfo,
  lang,
  onSelectConversion,
  serverKeyAvailable,
}) => {
  const t = translations[lang];
  const conversions = getAvailableConversions(fileInfo.detectedType);

  if (conversions.length === 0) {
    return (
      <div className="p-4 rounded-xl bg-amber-50 dark:bg-amber-950/30 border border-amber-200 dark:border-amber-800 text-xs text-amber-800 dark:text-amber-200">
        {lang === 'ar'
          ? 'لم نتمكن من التعرف على صيغ التحويل المناسبة لهذا الملف. يرجى اختيار ملف SDR أو DWG أو DXF أو CSV أو TXT.'
          : 'No conversion options found for this file. Please select an SDR, DWG, DXF, CSV, or TXT file.'}
      </div>
    );
  }

  return (
    <div className="w-full bg-white dark:bg-slate-900 rounded-2xl border border-slate-200 dark:border-slate-800 p-5 shadow-sm space-y-4">
      <h3 className="text-sm font-bold text-slate-800 dark:text-slate-200">
        {t.availableConversions}
      </h3>

      <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
        {conversions.map((item) => {
          const isDisabled = item.isServerOnly && !serverKeyAvailable;

          return (
            <div key={item.target} className="flex flex-col gap-2">
              <button
                disabled={isDisabled}
                onClick={() => onSelectConversion(item.target as ConversionTarget)}
                className={`w-full p-4 rounded-xl text-start flex items-center justify-between border transition-all ${
                  isDisabled
                    ? 'opacity-60 bg-slate-100 dark:bg-slate-800/50 border-slate-200 dark:border-slate-800 cursor-not-allowed'
                    : 'bg-gradient-to-r from-blue-600 to-indigo-600 hover:from-blue-700 hover:to-indigo-700 text-white shadow-md shadow-blue-500/10 hover:shadow-blue-500/20 active:scale-[0.99]'
                }`}
              >
                <div className="space-y-0.5">
                  <div className="text-sm font-bold flex items-center gap-2">
                    <span>{item.label}</span>
                  </div>
                  {item.isServerOnly && (
                    <span className="text-[10px] opacity-80 flex items-center gap-1">
                      <Zap className="w-3 h-3 text-amber-300" />
                      <span>{t.dwgKeyNotice}</span>
                    </span>
                  )}
                </div>
                <ArrowRight className={`w-5 h-5 ${lang === 'ar' ? 'rotate-180' : ''}`} />
              </button>

              {/* SDR -> DWG Disabled Fallback Card */}
              {isDisabled && item.target === 'DWG' && (
                <div className="p-3 rounded-xl bg-amber-50 dark:bg-amber-950/40 border border-amber-200 dark:border-amber-800 space-y-2 text-xs">
                  <div className="flex items-start gap-2 text-amber-800 dark:text-amber-200 font-medium">
                    <AlertTriangle className="w-4 h-4 text-amber-500 shrink-0 mt-0.5" />
                    <span>{t.dwgDisabledMsg}</span>
                  </div>
                  <p className="text-slate-600 dark:text-slate-400 text-[11px]">
                    {t.dwgFallbackAction}
                  </p>
                  <button
                    onClick={() => onSelectConversion('DXF')}
                    className="w-full py-2 px-3 rounded-lg bg-emerald-600 hover:bg-emerald-700 text-white font-bold flex items-center justify-center gap-2 transition-colors shadow-sm"
                  >
                    <Download className="w-3.5 h-3.5" />
                    <span>{t.downloadDxfFallback}</span>
                  </button>
                </div>
              )}
            </div>
          );
        })}
      </div>
    </div>
  );
};
