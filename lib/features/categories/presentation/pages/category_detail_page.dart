import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../../../core/widgets/header_widget.dart';
import '../../../../core/widgets/empty_state_widget.dart';
import '../../domain/entities/category_entity.dart';
import '../../domain/entities/tool_entity.dart';
import '../widgets/tool_card.dart';

class CategoryDetailPage extends StatelessWidget {
  final CategoryEntity category;
  final Function(ToolEntity) onToolSelected;

  const CategoryDetailPage({
    super.key,
    required this.category,
    required this.onToolSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: CustomAppBar(
        title: category.title,
        subtitle: '${category.tools.length} حاسبات وأدوات',
      ),
      body: Column(
        children: [
          // Header summary card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCardNavy : AppColors.primaryNavy,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryNavy,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.goldAccent, width: 1.5),
                  ),
                  child: Icon(
                    category.icon,
                    color: AppColors.goldAccent,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        category.description,
                        style: const TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Tools list section
          Expanded(
            child: category.tools.isEmpty
                ? const EmptyStateWidget(
                    title: 'لا توجد حاسبات متاحة حالياً',
                    description:
                        'سيتم إضافة حاسبات هذا القسم في التحديثات القادمة.',
                  )
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      const SectionHeaderWidget(
                        title: 'الأدوات والحاسبات المتاحة',
                        subtitle:
                            'اختر الأداة للبدء في إجراء الحسابات الميدانية',
                      ),
                      ...category.tools.map(
                        (tool) => ToolCard(
                          tool: tool,
                          onTap: () => onToolSelected(tool),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
