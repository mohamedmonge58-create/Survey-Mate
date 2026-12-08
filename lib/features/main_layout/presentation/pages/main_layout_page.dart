import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../categories/domain/entities/category_entity.dart';
import '../../../categories/domain/entities/tool_entity.dart';
import '../../../home/presentation/pages/home_page.dart';
import '../../../categories/presentation/pages/categories_list_page.dart';
import '../../../categories/presentation/pages/category_detail_page.dart';
import '../../../calculator_template/presentation/pages/calculator_template_page.dart';
import '../../../projects/presentation/pages/projects_page.dart';
import '../../../settings/presentation/pages/settings_page.dart';
import '../../../pdf_to_cad/presentation/pages/pdf_to_cad_main_page.dart';
import '../../../file_converter/presentation/pages/file_converter_page.dart';

class MainLayoutPage extends StatefulWidget {
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ThemeMode currentThemeMode;

  const MainLayoutPage({
    super.key,
    required this.onThemeModeChanged,
    required this.currentThemeMode,
  });

  @override
  State<MainLayoutPage> createState() => _MainLayoutPageState();
}

class _MainLayoutPageState extends State<MainLayoutPage> {
  int _currentIndex = 0;

  void _navigateToCategory(CategoryEntity category) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => CategoryDetailPage(
          category: category,
          onToolSelected: _navigateToTool,
        ),
      ),
    );
  }

  void _navigateToTool(ToolEntity tool) {
    if (tool.id == 'file_converter') {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => const FileConverterPage(),
        ),
      );
      return;
    }
    if (tool.id == 'pdf_to_cad') {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => const PdfToCadMainPage(),
        ),
      );
      return;
    }
    if (!tool.isAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'أداة "${tool.title}" قيد التطوير وستكون متاحة قريباً!',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => CalculatorTemplatePage(tool: tool),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    final pages = [
      HomePage(
        onCategorySelected: _navigateToCategory,
        onToolSelected: _navigateToTool,
      ),
      CategoriesListPage(
        onCategorySelected: _navigateToCategory,
        onToolSelected: _navigateToTool,
      ),
      const ProjectsPage(),
      SettingsPage(
        onThemeModeChanged: widget.onThemeModeChanged,
        currentThemeMode: widget.currentThemeMode,
      ),
    ];

    final navItems = [
      {
        'activeIcon': Icons.home_rounded,
        'inactiveIcon': Icons.home_outlined,
        'label': AppConstants.navHome,
      },
      {
        'activeIcon': Icons.calculate_rounded,
        'inactiveIcon': Icons.calculate_outlined,
        'label': AppConstants.navCalculators,
      },
      {
        'activeIcon': Icons.folder_special_rounded,
        'inactiveIcon': Icons.folder_special_outlined,
        'label': AppConstants.navProjects,
      },
      {
        'activeIcon': Icons.tune_rounded,
        'inactiveIcon': Icons.tune_outlined,
        'label': AppConstants.navSettings,
      },
    ];

    final navBgColor = isDark ? AppColors.darkCardNavy : AppColors.primaryNavy;

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: pages),
      bottomNavigationBar: ColoredBox(
        color: navBgColor,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final navWidth = constraints.maxWidth;
            final itemWidth = navWidth / 4;
            final bottomPadding = MediaQuery.of(context).padding.bottom;

            return TweenAnimationBuilder<double>(
              tween: Tween<double>(
                begin: _currentIndex.toDouble(),
                end: _currentIndex.toDouble(),
              ),
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              builder: (context, animValue, child) {
                // Correctly resolve active X position accounting for RTL text direction
                final effectiveAnimValue =
                    isRtl ? (3.0 - animValue) : animValue;
                final currentActiveX = (effectiveAnimValue + 0.5) * itemWidth;

                return Container(
                  height: 68 + bottomPadding,
                  padding: EdgeInsets.only(bottom: bottomPadding),
                  color: navBgColor,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Navy Blue Curved Wave Painter Background attached flush to top and bottom edges
                      CustomPaint(
                        size: Size(navWidth, 68 + bottomPadding),
                        painter: CurvedNavBarPainter(
                          animationValue: effectiveAnimValue,
                          totalItems: 4,
                          backgroundColor: navBgColor,
                          borderColor: isDark
                              ? AppColors.borderDark.withOpacity(0.5)
                              : Colors.white12,
                        ),
                      ),

                      // Metallic Gold Active Circle Floating Button
                      Positioned(
                        left: currentActiveX - 25,
                        top: -16,
                        child: AnimatedScale(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOutBack,
                          scale: 1.05,
                          child: Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: AppColors.goldAccent,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: navBgColor,
                                width: 2.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.goldAccent.withOpacity(0.4),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Icon(
                              navItems[_currentIndex]['activeIcon'] as IconData,
                              color: AppColors.primaryNavy,
                              size: 24,
                            ),
                          ),
                        ),
                      ),

                      // Interactive Tap Targets & Navigation Labels
                      Row(
                        children: List.generate(4, (index) {
                          final isSelected = _currentIndex == index;
                          final item = navItems[index];

                          return Expanded(
                            child: GestureDetector(
                              onTap: () {
                                if (_currentIndex != index) {
                                  setState(() {
                                    _currentIndex = index;
                                  });
                                }
                              },
                              behavior: HitTestBehavior.opaque,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  if (!isSelected)
                                    Icon(
                                      item['inactiveIcon'] as IconData,
                                      color: Colors.white70,
                                      size: 22,
                                    )
                                  else
                                    const SizedBox(height: 22),
                                  const SizedBox(height: 4),
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8.0),
                                    child: Text(
                                      item['label'] as String,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: isSelected
                                            ? AppColors.goldAccent
                                            : Colors.white70,
                                        fontWeight: isSelected
                                            ? FontWeight.bold
                                            : FontWeight.w600,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// Custom Painter for Curved Wave Notch Bottom Navigation Bar attached flush to bottom
class CurvedNavBarPainter extends CustomPainter {
  final double animationValue;
  final int totalItems;
  final Color backgroundColor;
  final Color borderColor;

  CurvedNavBarPainter({
    required this.animationValue,
    required this.totalItems,
    required this.backgroundColor,
    required this.borderColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final fillPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final itemWidth = size.width / totalItems;
    final activeX = (animationValue + 0.5) * itemWidth;

    final path = Path();
    const curveWidth = 75.0;
    const curveHeight = 22.0;

    final startX = activeX - (curveWidth / 2);
    final endX = activeX + (curveWidth / 2);

    // Start top-left flush at (0, 0)
    path.moveTo(0, 0);

    // Line to curve start
    path.lineTo(startX, 0);

    // Raised wave curve upwards over active tab
    path.cubicTo(
      startX + 12,
      0,
      activeX - 20,
      -curveHeight,
      activeX,
      -curveHeight,
    );
    path.cubicTo(
      activeX + 20,
      -curveHeight,
      endX - 12,
      0,
      endX,
      0,
    );

    // Line to top-right flush at (size.width, 0)
    path.lineTo(size.width, 0);

    // Straight down past bottom edge to cover safe area completely
    path.lineTo(size.width, size.height + 100);

    // Straight left along bottom edge
    path.lineTo(0, size.height + 100);

    path.close();

    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(covariant CurvedNavBarPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.borderColor != borderColor;
  }
}
