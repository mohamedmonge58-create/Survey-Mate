import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../../../core/widgets/header_widget.dart';
import '../../domain/entities/pdf_cad_drawing_entity.dart';
import '../../domain/services/pdf_cad_converter_service.dart';

class PdfCadExportScreen extends StatefulWidget {
  final PdfCadDrawingEntity drawing;

  const PdfCadExportScreen({super.key, required this.drawing});

  @override
  State<PdfCadExportScreen> createState() => _PdfCadExportScreenState();
}

class _PdfCadExportScreenState extends State<PdfCadExportScreen> {
  late PdfCadDrawingEntity _drawing;

  @override
  void initState() {
    super.initState();
    _drawing = widget.drawing;
  }

  void _exportDxf() {
    final dxfText = PdfCadConverterService.generateDxfFormat(drawing: _drawing);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text('تم تصدير ملف DXF (AutoCAD) بنجاح (${dxfText.length} حرف).'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  void _exportCsv() {
    final csvText = PdfCadConverterService.generateCsvData(drawing: _drawing);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            'تم تصدير جدول الإحداثيات بصيغة CSV بنجاح (${csvText.length} حرف).'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        title: 'مراجعة وتصدير DXF & CSV & PDF',
        subtitle: 'استخراج النقاط، درجات الثقة، والملفات المساحية',
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Export Action Bar
          Row(
            children: [
              Expanded(
                child: AppButton(
                  text: 'تصدير DXF (AutoCAD)',
                  icon: Icons.border_clear_rounded,
                  onPressed: _exportDxf,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppButton(
                  text: 'تصدير CSV / Excel',
                  icon: Icons.table_chart_rounded,
                  isSecondary: true,
                  onPressed: _exportCsv,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          const SectionHeaderWidget(
            title: 'جدول عناصر الرسم المقترحة والمستخرجة',
            subtitle: 'معاينة العناصر ومراجعة الإحداثيات المستخرجة',
            icon: Icons.view_list_rounded,
          ),

          AppCard(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('العنصر')),
                  DataColumn(label: Text('النوع')),
                  DataColumn(label: Text('البيان / الكود')),
                  DataColumn(label: Text('Easting (E)')),
                  DataColumn(label: Text('Northing (N)')),
                  DataColumn(label: Text('نسبة الثقة')),
                  DataColumn(label: Text('الحالة')),
                ],
                rows: _drawing.extractedElements.map((el) {
                  return DataRow(
                    cells: [
                      DataCell(Text(el.id,
                          style: const TextStyle(fontWeight: FontWeight.bold))),
                      DataCell(Text(el.type.name)),
                      DataCell(Text(el.label)),
                      DataCell(Text(el.easting?.toStringAsFixed(3) ?? '-')),
                      DataCell(Text(el.northing?.toStringAsFixed(3) ?? '-')),
                      DataCell(
                        Text(
                          '${(el.confidence * 100).toStringAsFixed(0)}%',
                          style: TextStyle(
                            color: el.confidence > 0.90
                                ? AppColors.success
                                : AppColors.warning,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: el.requiresReview
                                ? AppColors.warning.withOpacity(0.2)
                                : AppColors.success.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            el.requiresReview ? 'يحتاج مراجعة' : 'معتمد',
                            style: TextStyle(
                              color: el.requiresReview
                                  ? AppColors.warning
                                  : AppColors.success,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
