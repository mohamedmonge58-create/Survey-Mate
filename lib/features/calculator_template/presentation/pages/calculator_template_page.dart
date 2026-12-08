import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../../../core/widgets/header_widget.dart';
import '../../../../core/widgets/survey_tables.dart';
import '../../../../core/models/survey_calculation_result.dart';
import '../../../../core/engine/survey_calculator_engine.dart';
import '../../../../core/utils/export_utility.dart';
import '../../../categories/domain/entities/tool_entity.dart';

class CalculatorTemplatePage extends StatefulWidget {
  final ToolEntity tool;

  const CalculatorTemplatePage({
    super.key,
    required this.tool,
  });

  @override
  State<CalculatorTemplatePage> createState() => _CalculatorTemplatePageState();
}

class _CalculatorTemplatePageState extends State<CalculatorTemplatePage> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, FocusNode> _focusNodes = {};
  final Map<String, double> _inputValues = {};

  bool _hasCalculated = false;
  SurveyCalculationResult? _calculationResult;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    for (var input in widget.tool.inputs) {
      final controller = TextEditingController(text: input.defaultValue);
      _controllers[input.id] = controller;
      _focusNodes[input.id] = FocusNode();
      final val = double.tryParse(input.defaultValue) ?? 0.0;
      _inputValues[input.id] = val;
    }

    // Trigger initial calculation on frame build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tryLiveCalculate();
    });
  }

  @override
  void dispose() {
    for (var controller in _controllers.values) {
      controller.dispose();
    }
    for (var node in _focusNodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  void _onInputChanged(String inputId, String textValue) {
    final val = double.tryParse(textValue.trim());
    if (val != null) {
      setState(() {
        _inputValues[inputId] = val;
      });
    }
    _tryLiveCalculate();
  }

  void _tryLiveCalculate() {
    final parsedValues = <String, double>{};
    for (var entry in _controllers.entries) {
      final val = double.tryParse(entry.value.text.trim());
      if (val == null) return;

      // Validate positive distance requirements
      if ((entry.key == 'dist' || entry.key == 'step') && val <= 0) {
        return;
      }

      parsedValues[entry.key] = val;
    }

    final result = SurveyCalculatorEngine.calculate(
      toolId: widget.tool.id,
      toolTitle: widget.tool.title,
      inputs: parsedValues,
    );

    if (result.isValid) {
      setState(() {
        _calculationResult = result;
        _hasCalculated = true;
        _errorMessage = null;
      });
    }
  }

  void _calculate() {
    FocusScope.of(context).unfocus();
    if (_formKey.currentState != null && !_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _errorMessage = null;
    });

    try {
      final parsedValues = <String, double>{};
      for (var entry in _controllers.entries) {
        final val = double.tryParse(entry.value.text.trim());
        if (val == null) {
          throw FormatException(
              'الرجاء إدخال قيمة رقمية صحيحة في الحقل: ${entry.key}');
        }

        if ((entry.key == 'dist' || entry.key == 'step') && val <= 0) {
          throw const FormatException(
              'المسافة الكلية والفاصل يجب أن يكونا بقيم موجبة أكبر من الصفر.');
        }

        parsedValues[entry.key] = val;
        _inputValues[entry.key] = val;
      }

      final result = SurveyCalculatorEngine.calculate(
        toolId: widget.tool.id,
        toolTitle: widget.tool.title,
        inputs: parsedValues,
      );

      if (!result.isValid) {
        setState(() {
          _errorMessage = result.errorMessage ?? 'المعطيات غير مقبولة هندسياً.';
          _hasCalculated = false;
        });
        return;
      }

      setState(() {
        _calculationResult = result;
        _hasCalculated = true;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e is FormatException
            ? e.message
            : 'حدث خطأ أثناء الحساب: ${e.toString()}';
        _hasCalculated = false;
      });
    }
  }

  String? _validateInputField(String inputId, String? val) {
    if (val == null || val.trim().isEmpty) {
      return 'هذا الحقل مطلوب';
    }
    final numVal = double.tryParse(val.trim());
    if (numVal == null) {
      return 'الرجاء إدخال رقم صحيح أو عشري مقبول';
    }
    if ((inputId == 'dist' || inputId == 'step') && numVal <= 0) {
      return 'المسافة يجب أن تكون أكبر من الصفر';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final inputList = widget.tool.inputs;

    return Scaffold(
      appBar: CustomAppBar(
        title: widget.tool.title,
        subtitle: 'دفتر حسابات وتقارير هندسية',
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Tool Header Banner
            AppCard(
              hasGoldBorder: true,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primaryNavy,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      widget.tool.icon,
                      color: AppColors.goldAccent,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.tool.title,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: isDark
                                ? AppColors.darkPrimaryText
                                : AppColors.primaryNavy,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.tool.description,
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? AppColors.darkSecondaryText
                                : AppColors.secondaryText,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Inputs Form Section
            if (inputList.isNotEmpty) ...[
              const SectionHeaderWidget(
                title: 'بيانات الإدخال والرصد الميداني',
                subtitle:
                    'أدخل المعطيات المقاسة لحساب التقرير والجدول تلقائياً',
                icon: Icons.edit_note_rounded,
              ),
              AppCard(
                child: Column(
                  children: inputList.asMap().entries.map((entry) {
                    final index = entry.key;
                    final input = entry.value;
                    final isLast = index == inputList.length - 1;

                    return AppTextField(
                      label: input.label,
                      hintText: input.hint,
                      unit: input.unit,
                      controller: _controllers[input.id],
                      focusNode: _focusNodes[input.id],
                      textInputAction:
                          isLast ? TextInputAction.done : TextInputAction.next,
                      onChanged: (val) => _onInputChanged(input.id, val),
                      onFieldSubmitted: (_) {
                        if (isLast) {
                          _calculate();
                        } else {
                          final nextInput = inputList[index + 1];
                          _focusNodes[nextInput.id]?.requestFocus();
                        }
                      },
                      validator: (val) => _validateInputField(input.id, val),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 16),
              AppButton(
                text: 'حساب وتوليد التقرير الميداني',
                icon: Icons.calculate_rounded,
                onPressed: _calculate,
              ),
              const SizedBox(height: 20),
            ],

            // Error Display
            if (_errorMessage != null)
              Container(
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.error.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.error, width: 1),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded,
                        color: AppColors.error),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(
                          color: AppColors.error,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // Main Results Card & Action Toolbar
            if (_hasCalculated && _calculationResult != null) ...[
              const SectionHeaderWidget(
                title: 'النتيجة الرئيسية والتقرير النهائي',
                subtitle: 'نتيجة الحساب الدقيقة المعتمدة ميدانياً',
                icon: Icons.verified_rounded,
              ),
              // Main Prominent Answer Box
              Container(
                padding: const EdgeInsets.all(20),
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
                    Text(
                      _calculationResult!.mainResultLabel,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      transitionBuilder:
                          (Widget child, Animation<double> animation) {
                        return FadeTransition(
                          opacity: animation,
                          child:
                              ScaleTransition(scale: animation, child: child),
                        );
                      },
                      child: Row(
                        key: ValueKey<String>(
                            _calculationResult!.mainResultValue),
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            _calculationResult!.mainResultValue,
                            style: const TextStyle(
                              color: AppColors.goldAccent,
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (_calculationResult!
                              .mainResultUnit.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Text(
                              _calculationResult!.mainResultUnit,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Action Toolbar
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        side: const BorderSide(
                            color: AppColors.goldDark, width: 1.2),
                        backgroundColor: AppColors.goldAccent.withOpacity(0.08),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.copy_rounded,
                          size: 16, color: AppColors.goldDark),
                      label: const Text('نسخ النتائج والجدول',
                          style: TextStyle(
                              color: AppColors.goldDark,
                              fontWeight: FontWeight.bold,
                              fontSize: 12)),
                      onPressed: () =>
                          ExportUtility.copyResultSummaryToClipboard(
                              context, _calculationResult!),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        side: const BorderSide(
                            color: AppColors.primaryNavy, width: 1.2),
                        backgroundColor:
                            AppColors.primaryNavy.withOpacity(0.06),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.table_chart_rounded,
                          size: 16, color: AppColors.primaryNavy),
                      label: const Text('تصدير CSV',
                          style: TextStyle(
                              color: AppColors.primaryNavy,
                              fontWeight: FontWeight.bold,
                              fontSize: 12)),
                      onPressed: () => ExportUtility.exportCsvData(
                          context, _calculationResult!),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        side: const BorderSide(
                            color: Colors.redAccent, width: 1.2),
                        backgroundColor: Colors.redAccent.withOpacity(0.06),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.picture_as_pdf_rounded,
                          size: 16, color: Colors.redAccent),
                      label: const Text('تقرير PDF',
                          style: TextStyle(
                              color: Colors.redAccent,
                              fontWeight: FontWeight.bold,
                              fontSize: 12)),
                      onPressed: () => ExportUtility.exportPdfReport(
                          context, _calculationResult!),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        side: const BorderSide(color: Colors.amber, width: 1.2),
                        backgroundColor: Colors.amber.withOpacity(0.08),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.folder_special_rounded,
                          size: 16, color: Colors.amber),
                      label: const Text('حفظ بمشروعي',
                          style: TextStyle(
                              color: Colors.amber,
                              fontWeight: FontWeight.bold,
                              fontSize: 12)),
                      onPressed: () => ExportUtility.saveToLocalProject(
                          context, _calculationResult!),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Slope Stations Table Widget if available
              if (_calculationResult!.slopeStations.isNotEmpty) ...[
                const SectionHeaderWidget(
                  title: 'جدول توزيع المناسيب الميداني على المسافة',
                  subtitle: 'مناسيب المحطات الإنشائية المحسوبة على الطريق',
                  icon: Icons.table_chart_rounded,
                ),
                SlopeStationsTableWidget(
                    stations: _calculationResult!.slopeStations),
                const SizedBox(height: 16),
              ],

              // Detailed Summary Table
              const SectionHeaderWidget(
                title: 'جدول المعاملات التفصيلي',
                subtitle: 'استعراض قيم الإدخال والمعاملات المساحية',
                icon: Icons.table_rows_rounded,
              ),
              SurveyResultTableWidget(rows: _calculationResult!.summaryTable),

              // Leveling Fieldbook Table if available
              if (_calculationResult!.levelingRows.isNotEmpty) ...[
                const SectionHeaderWidget(
                  title: 'دفتر الميزانية الميداني (Leveling Fieldbook)',
                  subtitle: 'جدول قراءات القامة والمناسيب الحسابية',
                  icon: Icons.menu_book_rounded,
                ),
                LevelingFieldbookTableWidget(
                    rows: _calculationResult!.levelingRows),
              ],

              // Points Table if available
              if (_calculationResult!.pointsTable.isNotEmpty) ...[
                const SectionHeaderWidget(
                  title: 'جدول النقاط والإحداثيات (Points Database)',
                  subtitle: 'إحداثيات الشرقيات والشماليات والارتفاعات',
                  icon: Icons.pin_drop_rounded,
                ),
                SurveyPointsTableWidget(
                    points: _calculationResult!.pointsTable),
              ],
            ],

            // Surveyor Notes Section
            if (_hasCalculated &&
                _calculationResult != null &&
                _calculationResult!.surveyorNotes.isNotEmpty) ...[
              const SectionHeaderWidget(
                title: 'ملاحظات وتوصيات المسّاح الميداني',
                subtitle: 'حدود الدقة وتنبيهات الإقفال والميول',
                icon: Icons.assignment_late_rounded,
              ),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: _calculationResult!.surveyorNotes.map((note) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.arrow_right_rounded,
                              color: AppColors.goldAccent, size: 20),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              note,
                              style: TextStyle(
                                fontSize: 13,
                                color: isDark
                                    ? AppColors.darkPrimaryText
                                    : AppColors.primaryNavy,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Formula Explanation Section
            const SectionHeaderWidget(
              title: 'القانون والمعادلة المساحية',
              subtitle: 'طريقة الحساب الرياضية المعتمدة',
              icon: Icons.functions_rounded,
            ),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.secondaryNavy
                          : AppColors.lightBackground,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: AppColors.goldAccent.withOpacity(0.4)),
                    ),
                    child: Text(
                      widget.tool.formulaText,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.goldDark,
                        height: 1.4,
                      ),
                      textAlign: TextAlign.left,
                      textDirection: TextDirection.ltr,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.tool.formulaExplanation,
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark
                          ? AppColors.darkSecondaryText
                          : AppColors.primaryText,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
