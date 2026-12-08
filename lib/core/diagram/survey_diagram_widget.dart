import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../../features/categories/domain/entities/tool_entity.dart';
import 'engine/diagram_builder.dart';
import 'painter/dynamic_survey_diagram_painter.dart';
import 'painter/survey_3d_painter.dart';

enum DiagramViewMode { plan2D, model3D }

class SurveyDiagramWidget extends StatefulWidget {
  final String toolId;
  final Map<String, double> inputs;
  final Map<String, String> calculatedResults;
  final DiagramType diagramType;
  final double height;
  final String? title;

  const SurveyDiagramWidget({
    super.key,
    required this.toolId,
    required this.inputs,
    this.calculatedResults = const {},
    this.diagramType = DiagramType.none,
    this.height = 260,
    this.title,
  });

  @override
  State<SurveyDiagramWidget> createState() => _SurveyDiagramWidgetState();
}

class _SurveyDiagramWidgetState extends State<SurveyDiagramWidget> {
  final TransformationController _transformationController2D =
      TransformationController();

  DiagramViewMode _viewMode = DiagramViewMode.plan2D;

  double _yawRad = 0.6;
  double _pitchRad = -0.4;
  final double _zoom3D = 1.0;
  final Offset _panOffset3D = Offset.zero;

  @override
  void dispose() {
    _transformationController2D.dispose();
    super.dispose();
  }

  void _resetCamera() {
    setState(() {
      _transformationController2D.value = Matrix4.identity();
      _yawRad = 0.6;
      _pitchRad = -0.4;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.diagramType == DiagramType.none ||
        widget.toolId == 'level_diff') {
      return const SizedBox.shrink();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final diagramData = DiagramBuilder.buildDiagram(
      toolId: widget.toolId,
      inputs: widget.inputs,
      results: widget.calculatedResults,
    );

    return Container(
      width: double.infinity,
      height: widget.height,
      margin: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCardNavy : AppColors.whiteCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: diagramData.isValid
              ? (isDark ? AppColors.borderDark : AppColors.borderLight)
              : AppColors.error,
          width: diagramData.isValid ? 1.0 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header & View Mode Switcher Toolbar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isDark ? AppColors.secondaryNavy : AppColors.primaryNavy,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(15),
                topRight: Radius.circular(15),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.draw_rounded,
                  color: AppColors.goldAccent,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  widget.title ?? diagramData.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),

                // 2D / 3D Mode Switcher Segmented Control
                if (diagramData.isValid && diagramData.supports3D) ...[
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.primaryNavy,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: AppColors.goldAccent.withOpacity(0.5)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          onTap: () {
                            setState(() {
                              _viewMode = DiagramViewMode.plan2D;
                            });
                          },
                          borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(7),
                              bottomLeft: Radius.circular(7)),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: _viewMode == DiagramViewMode.plan2D
                                  ? AppColors.goldAccent
                                  : Colors.transparent,
                              borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(7),
                                  bottomLeft: Radius.circular(7)),
                            ),
                            child: Text(
                              '2D أفقي',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: _viewMode == DiagramViewMode.plan2D
                                    ? AppColors.primaryNavy
                                    : Colors.white,
                              ),
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () {
                            setState(() {
                              _viewMode = DiagramViewMode.model3D;
                            });
                          },
                          borderRadius: const BorderRadius.only(
                              topRight: Radius.circular(7),
                              bottomRight: Radius.circular(7)),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: _viewMode == DiagramViewMode.model3D
                                  ? AppColors.goldAccent
                                  : Colors.transparent,
                              borderRadius: const BorderRadius.only(
                                  topRight: Radius.circular(7),
                                  bottomRight: Radius.circular(7)),
                            ),
                            child: Text(
                              '3D مجسم',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: _viewMode == DiagramViewMode.model3D
                                    ? AppColors.primaryNavy
                                    : Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                ],

                // Reset Camera Button
                if (diagramData.isValid)
                  IconButton(
                    icon: const Icon(Icons.center_focus_strong_rounded,
                        color: AppColors.goldAccent, size: 18),
                    onPressed: _resetCamera,
                    tooltip: 'إعادة الضبط الشاشي',
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                  ),
              ],
            ),
          ),

          // Interactive Canvas
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(15),
                bottomRight: Radius.circular(15),
              ),
              child:
                  _viewMode == DiagramViewMode.plan2D || !diagramData.supports3D
                      ? InteractiveViewer(
                          transformationController: _transformationController2D,
                          minScale: 0.5,
                          maxScale: 5.0,
                          child: CustomPaint(
                            size: Size.infinite,
                            painter: DynamicSurveyDiagramPainter(
                              data: diagramData,
                              isDarkMode: isDark,
                            ),
                          ),
                        )
                      : GestureDetector(
                          onPanUpdate: (details) {
                            setState(() {
                              _yawRad += details.delta.dx * 0.01;
                              _pitchRad += details.delta.dy * 0.01;
                              _pitchRad = _pitchRad.clamp(-1.2, 0.2);
                            });
                          },
                          child: CustomPaint(
                            size: Size.infinite,
                            painter: Survey3DPainter(
                              data: diagramData,
                              isDarkMode: isDark,
                              yawRad: _yawRad,
                              pitchRad: _pitchRad,
                              zoom: _zoom3D,
                              panOffset: _panOffset3D,
                            ),
                          ),
                        ),
            ),
          ),
        ],
      ),
    );
  }
}
