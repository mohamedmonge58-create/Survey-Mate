# Survey & CAD File Converter (محول الملفات المساحية والهندسية)

A modern, fast, and secure file converter built specifically for land surveyors and civil engineers using **Next.js App Router**, **TypeScript**, and **Tailwind CSS**.

---

## ⚡ Features & Supported Conversions

### Supported File Formats:
- **SDR33 → DWG** (Server API Route with CloudConvert/ODA Adapter or instant DXF fallback)
- **DWG → SDR** (Extracts points and converts to Sokkia SDR33 format)
- **SDR33 → CSV** (Extracts coordinate points to Excel/Spreadsheet CSV)
- **SDR33 → DXF** (Generates AutoCAD ASCII DXF with POINT, TEXT, and LWPOLYLINE layers)
- **DXF → SDR** (Parses DXF entities and converts back to Sokkia SDR33)
- **DXF → CSV** (Converts DXF drawing points to CSV table)
- **CSV → SDR** (Converts CSV points to Sokkia SDR33 format)
- **CSV → TXT** (Formatted tab-separated or aligned column text)
- **TXT → PDF** (Generates formatted PDF report with pagination and UTF-8 support)

---

## 📐 Angle Formats (Degrees / Minutes / Seconds)

The converter detects and converts angles between:
1. **Decimal Degrees** (`123.758333°`)
2. **Degrees / Minutes / Seconds (DMS)** (`123°45'30"`)
3. **Total Station DDD.MMSS Style** (`123.4530` where `123` = Deg, `45` = Min, `30` = Sec)

---

## 🚀 How to Run Locally

```bash
# 1. Navigate to directory
cd file-converter

# 2. Run dev server
npm run dev

# 3. Run unit test suite
npm test

# 4. Build for production
npm run build
```

---

## 🔐 Environment Variables

Create a `.env.local` file based on `.env.example`:

```env
CLOUDCONVERT_API_KEY=your_cloudconvert_api_key_here
```

If `CLOUDCONVERT_API_KEY` is not set, the **SDR → DWG** button is disabled with an explanatory message, and an instant **"Download DXF Instead"** button is offered (DXF opens natively in AutoCAD and can be saved as DWG).

---

## 🧩 How to Add a New Converter

To add a new file format converter:

1. **Create Converter File**: Add a new file in `src/lib/converters/myformat.ts` implementing `parse` and `write` functions.
2. **Register Converter**: Add the new format route in `getAvailableConversions` inside `src/lib/detector.ts` and dispatch it in `src/lib/converters/index.ts`.

---

## ☁️ Deployment on Vercel

```bash
vercel --prod
```

Vercel serverless request body limit is 4.5 MB. All browser-compatible conversions (SDR, CSV, TXT, DXF, PDF) process 100% client-side in the browser up to 50 MB.
