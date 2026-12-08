import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../../../core/widgets/header_widget.dart';
import '../../domain/entities/control_point_entity.dart';
import '../../domain/entities/pdf_cad_drawing_entity.dart';
import '../../domain/services/pdf_cad_converter_service.dart';

class CalibrationScreen extends StatefulWidget {
  final PdfCadDrawingEntity drawing;
  final ValueChanged<CalibrationResult>? onCalibrationComplete;

  const CalibrationScreen({
    super.key,
    required this.drawing,
    this.onCalibrationComplete,
  });

  @override
  State<CalibrationScreen> createState() => _CalibrationScreenState();
}

class _CalibrationScreenState extends State<CalibrationScreen> {
  late List<ControlPointEntity> _controlPoints;
  CalibrationResult? _calibrationResult;

  final _nameController = TextEditingController(text: 'CP-1');
  final _pxController = TextEditingController(text: '120.0');
  final _pyController = TextEditingController(text: '150.0');
  final _eastController = TextEditingController(text: '500120.500');
  final _northController = TextEditingController(text: '2700150.800');
  final _elevController = TextEditingController(text: '654.320');

  @override
  void initState() {
    super.initState();
    _controlPoints = widget.drawing.controlPoints.isNotEmpty
        ? List.from(widget.drawing.controlPoints)
        : [
            const ControlPointEntity(
              id: 'cp_1',
              name: 'CP-1 (ركن الشمال الشرقي)',
              pixelOffset: Offset(120.0, 150.0),
              easting: 500120.500,
              northing: 2700150.800,
              elevation: 654.320,
              code: 'CP',
            ),
            const ControlPointEntity(
              id: 'cp_2',
              name: 'CP-2 (ركن الجنوب الغربي)',
              pixelOffset: Offset(380.0, 390.0),
              easting: 500380.200,
              northing: 2700390.400,
              elevation: 652.180,
              code: 'CP',
            ),
          ];

    if (_controlPoints.length >= 2) {
      _computeCalibration();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _pxController.dispose();
    _pyController.dispose();
    _eastController.dispose();
    _northController.dispose();
    _elevController.dispose();
    super.dispose();
  }

  void _addControlPoint() {
    final px = double.tryParse(_pxController.text.trim());
    final py = double.tryParse(_pyController.text.trim());
    final e = double.tryParse(_eastController.text.trim());
    final n = double.tryParse(_northController.text.trim());
    final elev = double.tryParse(_elevController.text.trim()) ?? 0.0;

    if (px == null || py == null || e == null || n == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يرجى إدخال قيم إحداثيات بكسل وميدانية صحيحة للجميع!'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final newPoint = ControlPointEntity(
      id: 'cp_${DateTime.now().millisecondsSinceEpoch}',
      name: _nameController.text.trim().isNotEmpty
          ? _nameController.text.trim()
          : 'CP-${_controlPoints.length + 1}',
      pixelOffset: Offset(px, py),
      easting: e,
      northing: n,
      elevation: elev,
      code: 'CP',
    );

    setState(() {
      _controlPoints.add(newPoint);
      _nameController.text = 'CP-${_controlPoints.length + 1}';
    });

    _computeCalibration();
  }

  void _deleteControlPoint(String id) {
    if (_controlPoints.length <= 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يلزم وجود نقطتي تحكم على الأقل لمعايرة اللوحة.'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    setState(() {
      _controlPoints.removeWhere((cp) => cp.id == id);
    });

    _computeCalibration();
  }

  void _computeCalibration() {
    if (_controlPoints.length < 2) return;
    try {
      final res = PdfCadConverterService.calibrateDrawing(
        controlPoints: _controlPoints,
      );
      setState(() {
        _calibrationResult = res;
      });
      widget.onCalibrationComplete?.call(res);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ في معايرة الإحداثيات: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        title: 'معايرة اللوحة المساحية',
        subtitle: 'تحويل 2D Helmert Affine بواسطة نقاط التحكم (Control Points)',
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Calibration Status Card
          if (_calibrationResult != null) ...[
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primaryNavy, AppColors.secondaryNavy],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.goldAccent, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.goldAccent.withOpacity(0.2),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  const Text(
                    'نسبة الخطأ الكلي في المعايرة (RMS Error)',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${_calibrationResult!.rmsError.toStringAsFixed(4)} m',
                        style: const TextStyle(
                          color: AppColors.goldAccent,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: _calibrationResult!.rmsError < 0.05
                              ? AppColors.success.withOpacity(0.2)
                              : AppColors.warning.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          _calibrationResult!.rmsError < 0.05
                              ? 'دقة عالية معتمدة'
                              : 'دقة متوسطة',
                          style: TextStyle(
                            color: _calibrationResult!.rmsError < 0.05
                                ? AppColors.success
                                : AppColors.warning,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 20, color: Colors.white24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Column(
                        children: [
                          const Text('مقياس الرسم Scale',
                              style: TextStyle(
                                  color: Colors.white60, fontSize: 11)),
                          Text(
                            _calibrationResult!.scaleFactor.toStringAsFixed(4),
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13),
                          ),
                        ],
                      ),
                      Column(
                        children: [
                          const Text('زاوية الدوران Rotation',
                              style: TextStyle(
                                  color: Colors.white60, fontSize: 11)),
                          Text(
                            '${(_calibrationResult!.rotationAngleRad * 180 / 3.14159).toStringAsFixed(2)}°',
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
          ],

          // Add Control Point Card Form
          const SectionHeaderWidget(
            title: 'إضافة نقطة تحكم جديدة (Control Point)',
            subtitle:
                'ربط إحداثيات Pixel باللوحة مع الإحداثيات الميدانية الحقيقية',
            icon: Icons.add_location_alt_rounded,
          ),
          AppCard(
            child: Column(
              children: [
                AppTextField(
                  label: 'اسم نقطة التحكم',
                  hintText: 'CP-1',
                  controller: _nameController,
                ),
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        label: 'إحداثي اللوحة Pixel X',
                        hintText: '120.0',
                        unit: 'px',
                        controller: _pxController,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppTextField(
                        label: 'إحداثي اللوحة Pixel Y',
                        hintText: '150.0',
                        unit: 'px',
                        controller: _pyController,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        label: 'الشرقيات الحقيقية Easting (E)',
                        hintText: '500120.500',
                        unit: 'm',
                        controller: _eastController,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppTextField(
                        label: 'الشماليات الحقيقية Northing (N)',
                        hintText: '2700150.800',
                        unit: 'm',
                        controller: _northController,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                AppTextField(
                  label: 'المنسوب الميداني Elevation (Z)',
                  hintText: '654.320',
                  unit: 'm',
                  controller: _elevController,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 12),
                AppButton(
                  text: 'إضافة نقطة التحكم وإعادة الحساب',
                  icon: Icons.add_circle_outline_rounded,
                  onPressed: _addControlPoint,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Control Points List Table
          const SectionHeaderWidget(
            title: 'جدول نقاط التحكم المعايرة',
            subtitle: 'نقاط المرجعية ونسب الأخطاء المتبقية',
            icon: Icons.table_chart_rounded,
          ),

          AppCard(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('النقطة')),
                  DataColumn(label: Text('Pixel (X, Y)')),
                  DataColumn(label: Text('Easting (E)')),
                  DataColumn(label: Text('Northing (N)')),
                  DataColumn(label: Text('Elev (Z)')),
                  DataColumn(label: Text('الخطأ (Residual)')),
                  DataColumn(label: Text('إجراء')),
                ],
                rows: _controlPoints.map((cp) {
                  return DataRow(
                    cells: [
                      DataCell(Text(cp.name,
                          style: const TextStyle(fontWeight: FontWeight.bold))),
                      DataCell(Text(
                          '${cp.pixelOffset.dx.toStringAsFixed(0)}, ${cp.pixelOffset.dy.toStringAsFixed(0)}')),
                      DataCell(Text(cp.easting.toStringAsFixed(3))),
                      DataCell(Text(cp.northing.toStringAsFixed(3))),
                      DataCell(Text(cp.elevation.toStringAsFixed(3))),
                      DataCell(
                        Text(
                          '${cp.errorResidual.toStringAsFixed(3)} m',
                          style: TextStyle(
                            color: cp.errorResidual < 0.05
                                ? AppColors.success
                                : AppColors.error,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      DataCell(
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded,
                              color: AppColors.error, size: 20),
                          onPressed: () => _deleteControlPoint(cp.id),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Confirm & Apply Calibration Button
          AppButton(
            text: 'اعتماد المعايرة وتحديث اللوحة',
            icon: Icons.check_circle_rounded,
            onPressed: () {
              if (_calibrationResult != null) {
                Navigator.of(context).pop(_calibrationResult);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('يرجى إضافة نقطتي تحكم على الأقل.'),
                    backgroundColor: AppColors.warning,
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }
}
