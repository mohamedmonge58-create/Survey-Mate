'use client';

import React from 'react';
import { DetectedFileInfo } from '../types';
import { Language, translations } from '../lib/i18n';
import { FileCode, FileSpreadsheet, Map, FileText, CheckCircle2, Eye } from 'lucide-react';

interface FileCardProps {
  info: DetectedFileInfo;
  lang: Language;
  onClear: () => void;
}

export const FileCard: React.FC<FileCardProps> = ({ info, lang, onClear }) => {
  const t = translations[lang];

  const formatSize = (bytes: number): string => {
    if (bytes < 1024) return `${bytes} B`;
    if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)} KB`;
    return `${(bytes / (1024 * 1024)).toFixed(2)} MB`;
  };

  const getFormatIcon = (type: string) => {
    switch (type) {
      case 'SDR':
        return <Map className="w-5 h-5 text-blue-500" />;
      case 'DWG':
      case 'DXF':
        return <FileCode className="w-5 h-5 text-purple-500" />;
      case 'CSV':
        return <FileSpreadsheet className="w-5 h-5 text-emerald-500" />;
      case 'TXT':
      case 'PDF':
      default:
        return <FileText className="w-5 h-5 text-amber-500" />;
    }
  };

  return (
    <div className="w-full bg-white dark:bg-slate-900 rounded-2xl border border-slate-200 dark:border-slate-800 p-5 shadow-sm space-y-4">
      {/* File Meta Header */}
      <div className="flex items-start justify-between gap-4">
        <div className="flex items-center gap-3">
          <div className="p-3 rounded-xl bg-slate-100 dark:bg-slate-800">
            {getFormatIcon(info.detectedType)}
          </div>
          <div>
            <h3 className="text-base font-bold text-slate-800 dark:text-slate-100 truncate max-w-xs sm:max-w-md">
              {info.name}
            </h3>
            <p className="text-xs text-slate-500 dark:text-slate-400">
              {formatSize(info.size)}
            </p>
          </div>
        </div>

        <div className="flex items-center gap-2">
          {/* Detected Format Badge */}
          <div className="inline-flex items-center gap-1 px-3 py-1 rounded-full bg-blue-50 dark:bg-blue-950/60 text-blue-700 dark:text-blue-300 text-xs font-bold border border-blue-200 dark:border-blue-800">
            <CheckCircle2 className="w-3.5 h-3.5 text-blue-500" />
            <span>{info.detectedType}</span>
          </div>

          {/* Remove / Replace Button */}
          <button
            onClick={onClear}
            className="text-xs text-slate-400 hover:text-red-500 transition-colors p-1.5 rounded-lg hover:bg-slate-100 dark:hover:bg-slate-800"
            title="Change File"
          >
            ✕
          </button>
        </div>
      </div>

      {/* Points Data Preview Table */}
      {info.parsedPointsPreview && info.parsedPointsPreview.length > 0 && (
        <div className="pt-2 border-t border-slate-100 dark:border-slate-800 space-y-2">
          <div className="flex items-center gap-1.5 text-xs font-bold text-slate-700 dark:text-slate-300">
            <Eye className="w-3.5 h-3.5 text-blue-500" />
            <span>{t.previewTitle}</span>
          </div>

          <div className="overflow-x-auto rounded-xl border border-slate-200 dark:border-slate-800">
            <table className="w-full text-left text-xs dir-ltr">
              <thead className="bg-slate-50 dark:bg-slate-800/60 text-slate-600 dark:text-slate-400 font-semibold border-b border-slate-200 dark:border-slate-800">
                <tr>
                  <th className="p-2">{t.previewPoint}</th>
                  <th className="p-2">{t.previewNorthing}</th>
                  <th className="p-2">{t.previewEasting}</th>
                  <th className="p-2">{t.previewElevation}</th>
                  <th className="p-2">{t.previewCode}</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100 dark:divide-slate-800 font-mono text-slate-700 dark:text-slate-300">
                {info.parsedPointsPreview.slice(0, 5).map((pt, idx) => (
                  <tr key={idx} className="hover:bg-slate-50/50 dark:hover:bg-slate-800/30">
                    <td className="p-2 font-bold text-blue-600 dark:text-blue-400">{pt.id}</td>
                    <td className="p-2">{pt.northing.toFixed(3)}</td>
                    <td className="p-2">{pt.easting.toFixed(3)}</td>
                    <td className="p-2">{pt.elevation.toFixed(3)}</td>
                    <td className="p-2 text-slate-500">{pt.code || '-'}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      )}
    </div>
  );
};
