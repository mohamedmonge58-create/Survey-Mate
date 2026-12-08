import type { Metadata } from 'next';
import { Tajawal } from 'next/font/google';
import './globals.css';

const tajawal = Tajawal({
  weight: ['400', '500', '700', '800'],
  subsets: ['arabic', 'latin'],
  variable: '--font-tajawal',
});

export const metadata: Metadata = {
  title: 'محول الملفات المساحية والهندسية - Survey & CAD File Converter',
  description:
    'محول ملفات SDR33 و DWG و DXF و CSV و TXT و PDF للمساحين والمهندسين مع تحويل صيغ الزوايا والمحطات',
};

export default function RootLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <html lang="ar" dir="rtl" className={`${tajawal.variable} font-sans`}>
      <body className="min-h-screen bg-slate-50 dark:bg-slate-950 text-slate-900 dark:text-slate-100 transition-colors">
        {children}
      </body>
    </html>
  );
}
