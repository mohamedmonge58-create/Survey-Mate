'use client';

import React from 'react';
import { AngleFormat, ConverterOptionConfig } from '../types';
import { Language, translations } from '../lib/i18n';
import { Sliders, Compass } from 'lucide-react';

interface OptionsPanelProps {
  options: ConverterOptionConfig;
  onChange: (updated: ConverterOptionConfig) => void;
  lang: Language;
}

export const OptionsPanel: React.FC<OptionsPanelProps> = ({
  options,
  onChange,
  lang,
}) => {
  const t = translations[lang];

  return (
    <div className="w-full bg-white dark:bg-slate-900 rounded-2xl border border-slate-200 dark:border-slate-800 p-5 shadow-sm space-y-4">
      <div className="flex items-center gap-2 text-sm font-bold text-slate-800 dark:text-slate-200">
        <Sliders className="w-4 h-4 text-blue-600 dark:text-blue-400" />
        <span>{t.optionsTitle}</span>
      </div>

      <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 pt-1">
        {/* Angle Format Choice */}
        <div className="space-y-1.5">
          <label className="text-xs font-semibold text-slate-600 dark:text-slate-400 flex items-center gap-1.5">
            <Compass className="w-3.5 h-3.5 text-blue-500" />
            <span>{t.angleFormatLabel}</span>
          </label>
          <select
            value={options.angleFormat}
            onChange={(e) =>
              onChange({ ...options, angleFormat: e.target.value as AngleFormat })
            }
            className="w-full text-xs font-medium bg-slate-50 dark:bg-slate-800 border border-slate-200 dark:border-slate-700 rounded-xl p-2.5 text-slate-800 dark:text-slate-200 focus:ring-2 focus:ring-blue-500 focus:outline-none"
          >
            <option value="DMS">{t.dmsFormat}</option>
            <option value="DECIMAL">{t.decimalDeg}</option>
            <option value="DDD_MMSS">{t.dddmmssFormat}</option>
          </select>
        </div>

        {/* CSV Delimiter / TXT Formatting Options */}
        <div className="space-y-1.5">
          <label className="text-xs font-semibold text-slate-600 dark:text-slate-400">
            {lang === 'ar' ? 'فاصل الأعمدة في CSV / TXT:' : 'CSV Delimiter / TXT Style:'}
          </label>
          <div className="flex items-center gap-2">
            <select
              value={options.csvDelimiter}
              onChange={(e) =>
                onChange({ ...options, csvDelimiter: e.target.value as ',' | ';' | '\t' })
              }
              className="w-1/2 text-xs font-medium bg-slate-50 dark:bg-slate-800 border border-slate-200 dark:border-slate-700 rounded-xl p-2.5 text-slate-800 dark:text-slate-200 focus:ring-2 focus:ring-blue-500 focus:outline-none"
            >
              <option value=",">Comma (,)</option>
              <option value=";">Semicolon (;)</option>
              <option value="	">Tab (\t)</option>
            </select>

            <select
              value={options.txtColumnStyle}
              onChange={(e) =>
                onChange({
                  ...options,
                  txtColumnStyle: e.target.value as 'TAB' | 'ALIGNED',
                })
              }
              className="w-1/2 text-xs font-medium bg-slate-50 dark:bg-slate-800 border border-slate-200 dark:border-slate-700 rounded-xl p-2.5 text-slate-800 dark:text-slate-200 focus:ring-2 focus:ring-blue-500 focus:outline-none"
            >
              <option value="ALIGNED">Aligned Columns</option>
              <option value="TAB">Tab Separated</option>
            </select>
          </div>
        </div>
      </div>
    </div>
  );
};
