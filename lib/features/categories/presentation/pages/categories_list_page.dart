import 'package:flutter/material.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../domain/entities/category_entity.dart';
import '../../domain/entities/tool_entity.dart';
import '../../../home/presentation/widgets/category_card.dart';

class CategoriesListPage extends StatefulWidget {
  final Function(CategoryEntity) onCategorySelected;
  final Function(ToolEntity) onToolSelected;

  const CategoriesListPage({
    super.key,
    required this.onCategorySelected,
    required this.onToolSelected,
  });

  @override
  State<CategoriesListPage> createState() => _CategoriesListPageState();
}

class _CategoriesListPageState extends State<CategoriesListPage> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final allCategories = CategoryEntity.allCategories;
    final filteredCategories = allCategories.where((cat) {
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return cat.title.toLowerCase().contains(q) ||
          cat.description.toLowerCase().contains(q) ||
          cat.tools.any((t) => t.title.toLowerCase().contains(q));
    }).toList();

    return Scaffold(
      appBar: CustomAppBar(
        title: 'جميع الحاسبات المساحية',
        subtitle: '${allCategories.length} أقسام هندسية متكاملة',
        showBackButton: false,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              onChanged: (val) {
                setState(() {
                  _searchQuery = val;
                });
              },
              decoration: InputDecoration(
                hintText:
                    'ابحث عن أداة أو حساب مساحي (مثال: منسوب، ترافيرس، مثلث)...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          setState(() {
                            _searchQuery = '';
                          });
                        },
                      )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: filteredCategories.length,
              itemBuilder: (context, index) {
                final category = filteredCategories[index];
                return TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: Duration(milliseconds: 200 + (index * 60)),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, child) {
                    return Opacity(
                      opacity: value,
                      child: Transform.translate(
                        offset: Offset(0, 15 * (1 - value)),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: CategoryCard(
                            category: category,
                            onTap: () => widget.onCategorySelected(category),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
