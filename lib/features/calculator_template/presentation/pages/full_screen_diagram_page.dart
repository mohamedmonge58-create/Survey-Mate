import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/diagram/engine/diagram_builder.dart';
import '../../../../core/diagram/painter/dynamic_survey_diagram_painter.dart';
import '../../../../core/diagram/painter/survey_3d_painter.dart';

class FullScreenDiagramPage extends StatefulWidget {
  final String toolId;
  final Map<String, double> inputs;
  final Map<String, String> calculatedResults;
  final String title;

  const FullScreenDiagramPage({
    super.key,
    required this.toolId,
    required this.inputs,
    required this.calculatedResults,
    required this.title,
  });

  @override
  State<FullScreenDiagramPage> createState() => _FullScreenDiagramPageState();
}

class _FullScreenDiagramPageState extends State<FullScreenDiagramPage> {
  final TransformationController _transformationController2D =
      TransformationController();

  bool _is3DMode = true;

  // 3D Camera State
  double _yawRad = 0.6;
  double _pitchRad = -0.4;
  final double _zoom3D = 1.2;

  void _resetCamera() {
    setState(() {
      _transformationController2D.value = Matrix4.identity();
      _yawRad = 0.6;
      _pitchRad = -0.4;
    });
  }

  @override
  void dispose() {
    _transformationController2D.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final diagramData = DiagramBuilder.buildDiagram(
      toolId: widget.toolId,
      inputs: widget.inputs,
      results: widget.calculatedResults,
    );

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primaryNavy,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white),
            ),
            Text(
              _is3DMode
                  ? 'النموذج المجسم 3D التفاعلي الكامل'
                  : 'المخطط المساحي الأفقي 2D الكامل',
              style: const TextStyle(fontSize: 11, color: AppColors.goldAccent),
            ),
          ],
        ),
        actions: [
          if (diagramData.supports3D)
            IconButton(
              icon: Icon(
                  _is3DMode
                      ? Icons.layers_clear_rounded
                      : Icons.view_in_ar_rounded,
                  color: AppColors.goldAccent),
              onPressed: () {
                setState(() {
                  _is3DMode = !_is3DMode;
                });
              },
              tooltip: _is3DMode ? 'التحويل إلى 2D' : 'التحويل إلى 3D',
            ),
          IconButton(
            icon: const Icon(Icons.center_focus_strong_rounded,
                color: AppColors.goldAccent),
            onPressed: _resetCamera,
            tooltip: 'إعادة الضبط الشاشي',
          ),
        ],
      ),
      body: Container(
        color: isDark ? AppColors.darkBackground : AppColors.lightBackground,
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkCardNavy : AppColors.whiteCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.goldAccent, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: !_is3DMode || !diagramData.supports3D
                      ? InteractiveViewer(
                          transformationController: _transformationController2D,
                          minScale: 0.3,
                          maxScale: 6.0,
                          child: CustomPaint(
                            size: Size.infinite,
                            painter: DynamicSurveyDiagramPainter(
                              data: diagramData,
                              isDarkMode: isDark,
                              padding: 48.0,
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
                            ),
                          ),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primaryNavy,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.touch_app_rounded,
                      color: AppColors.goldAccent, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    _is3DMode
                        ? 'اسحب بأصبعك لتدوير المجسم الـ 3D في الفضاء المساحي'
                        : 'استخدم القرصة للتكبير والتصغير وسحب الشاشة',
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
