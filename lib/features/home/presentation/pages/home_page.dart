import 'package:flutter/material.dart';
import '../../../../core/widgets/header_widget.dart';
import '../../../categories/domain/entities/category_entity.dart';
import '../../../categories/domain/entities/tool_entity.dart';
import '../widgets/brand_header.dart';
import '../widgets/welcome_banner.dart';
import '../widgets/quick_access_card.dart';
import '../widgets/category_grid.dart';

class HomePage extends StatelessWidget {
  final Function(CategoryEntity) onCategorySelected;
  final Function(ToolEntity) onToolSelected;

  const HomePage({
    super.key,
    required this.onCategorySelected,
    required this.onToolSelected,
  });

  @override
  Widget build(BuildContext context) {
    final categories = CategoryEntity.allCategories;
    final featuredTool = categories.first.tools.firstWhere(
      (t) => t.id == 'level_diff',
      orElse: () => categories.first.tools.first,
    );

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            BrandHeader(
              onSearchTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('ابحث عن أداة أو حساب مساحي...'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
              onSettingsTap: () {
                // Settings action trigger
              },
            ),
            Expanded(
              child: ListView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                children: [
                  WelcomeBanner(
                    onExploreTap: () {
                      if (categories.isNotEmpty) {
                        onCategorySelected(categories.first);
                      }
                    },
                  ),
                  QuickAccessCard(
                    featuredTool: featuredTool,
                    onTap: () => onToolSelected(featuredTool),
                  ),
                  const SectionHeaderWidget(
                    title: 'الأقسام المساحية الرئيسية',
                    subtitle:
                        'اختر القسم المطلوب للوصول إلى أدوات وحاسبات الهندسة المساحية',
                    icon: Icons.grid_view_rounded,
                  ),
                  CategoryGrid(
                    categories: categories,
                    onCategoryTap: onCategorySelected,
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
