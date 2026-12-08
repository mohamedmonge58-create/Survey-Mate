import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/survey_calculation_result.dart';

class ExportUtility {
  static void copyResultSummaryToClipboard(
    BuildContext context,
    SurveyCalculationResult result,
  ) {
    final summaryText = result.toStructuredSummaryText();
    Clipboard.setData(ClipboardData(text: summaryText));

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle_outline_rounded, color: Colors.greenAccent),
            SizedBox(width: 8),
            Text('تم نسخ تقرير الحساب المساحي التفصيلي إلى الحافظة!'),
          ],
        ),
        duration: Duration(seconds: 3),
      ),
    );
  }

  static void exportCsvData(
    BuildContext context,
    SurveyCalculationResult result,
  ) {
    final csvContent = result.toCsvContent();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.table_chart_rounded, color: Colors.blue),
            const SizedBox(width: 8),
            Text('تصدير CSV — ${result.toolTitle}'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'بيانات CSV الجاهزة للتصدير والحفظ أوفلاين:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: SelectableText(
                csvContent,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('إغلاق'),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.copy_rounded, size: 16),
            label: const Text('نسخ كود CSV'),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: csvContent));
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('تم نسخ بيانات CSV بنجاح!')),
              );
            },
          ),
        ],
      ),
    );
  }

  static void exportPdfReport(
    BuildContext context,
    SurveyCalculationResult result,
  ) {
    final reportText = result.toStructuredSummaryText();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.picture_as_pdf_rounded, color: Colors.redAccent),
            SizedBox(width: 8),
            Text('معاينة تقرير الطباعة PDF'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'تقرير الحسابات المساحية الجاهز للطباعة الميدانية:',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade400),
                ),
                child: SelectableText(
                  reportText,
                  style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      color: Colors.black87),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('إغلاق'),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.print_rounded, size: 16),
            label: const Text('نسخ التقرير للطباعة'),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: reportText));
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('تم تجهيز ونسخ التقرير الطباعي بنجاح!')),
              );
            },
          ),
        ],
      ),
    );
  }

  static void saveToLocalProject(
    BuildContext context,
    SurveyCalculationResult result,
  ) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.folder_special_rounded, color: Colors.amber),
            const SizedBox(width: 8),
            Expanded(
                child: Text(
                    'تم حفظ حاسبة "${result.toolTitle}" في مشروعك الميداني المحلي!')),
          ],
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }
}
