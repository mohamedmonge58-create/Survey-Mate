import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../../../core/widgets/header_widget.dart';

class ProjectsPage extends StatefulWidget {
  const ProjectsPage({super.key});

  @override
  State<ProjectsPage> createState() => _ProjectsPageState();
}

class _ProjectsPageState extends State<ProjectsPage> {
  String _searchQuery = '';

  late List<Map<String, String>> sampleProjects;

  @override
  void initState() {
    super.initState();
    sampleProjects = [
      {
        'id': 'p1',
        'name': 'مشروع مسح الطريق السريع - قطاع 4',
        'date': '2025-05-10',
        'points': '48 نقطة',
        'type': 'ترافيرس وميزانية طرق',
        'status': 'نشط',
      },
      {
        'id': 'p2',
        'name': 'رفع مساحي للمجمع السكني (الرياض)',
        'date': '2025-05-02',
        'points': '125 نقطة',
        'type': 'ميزانية شبكية وحساب كميات',
        'status': 'مكتمل',
      },
      {
        'id': 'p3',
        'name': 'تسوية موقع المستودعات المركزي',
        'date': '2025-04-20',
        'points': '32 نقطة',
        'type': 'ميزانية طولي وحساب حفر/ردم',
        'status': 'مكتمل',
      },
    ];
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final filteredProjects = sampleProjects.where((p) {
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return p['name']!.toLowerCase().contains(q) ||
          p['type']!.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: CustomAppBar(
        title: 'المشاريع والدفتر الميداني',
        subtitle: 'تخزين النقاط والقراءات محلياً بدون إنترنت',
        showBackButton: false,
        actions: [
          IconButton(
            icon: const Icon(
              Icons.add_circle_outline_rounded,
              color: AppColors.goldAccent,
            ),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('إنشاء مشروع جديد محلي...')),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Banner Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primaryNavy, AppColors.secondaryNavy],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppColors.goldAccent.withOpacity(0.35),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryNavy.withOpacity(0.2),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.goldAccent.withOpacity(0.2),
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.goldAccent, width: 1),
                  ),
                  child: const Icon(
                    Icons.sd_storage_rounded,
                    color: AppColors.goldAccent,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'التخزين المحلي الآمن (100% Offline)',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'جميع بيانات مشاريعك والنقاط الميدانية تحفظ مباشرة على ذاكرة الجهاز.',
                        style: TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 12,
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

          // Search Filter Bar
          TextField(
            onChanged: (val) {
              setState(() {
                _searchQuery = val;
              });
            },
            decoration: InputDecoration(
              hintText: 'ابحث في المشاريع المحفوظة...',
              prefixIcon:
                  const Icon(Icons.search_rounded, color: AppColors.goldDark),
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
          const SizedBox(height: 16),

          const SectionHeaderWidget(
            title: 'المشاريع المساحية الحالية',
            subtitle: 'اسحب العناصر لليسار للكتالووج أو الأرشفة',
            icon: Icons.folder_special_rounded,
          ),

          ...filteredProjects.asMap().entries.map((entry) {
            final idx = entry.key;
            final p = entry.value;

            return TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: Duration(milliseconds: 300 + (idx * 80)),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) {
                return Opacity(
                  opacity: value,
                  child: Transform.translate(
                    offset: Offset(0, 20 * (1 - value)),
                    child: Dismissible(
                      key: Key(p['id']!),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        decoration: BoxDecoration(
                          color: AppColors.error.withOpacity(0.85),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        alignment: Alignment.centerLeft,
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              'حذف المشروع',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                            SizedBox(width: 8),
                            Icon(Icons.delete_outline_rounded,
                                color: Colors.white),
                          ],
                        ),
                      ),
                      onDismissed: (direction) {
                        final removedItem = p;
                        setState(() {
                          sampleProjects
                              .removeWhere((item) => item['id'] == p['id']);
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('تم حذف "${removedItem['name']}"'),
                            action: SnackBarAction(
                              label: 'تراجع',
                              onPressed: () {
                                setState(() {
                                  sampleProjects.insert(idx, removedItem);
                                });
                              },
                            ),
                          ),
                        );
                      },
                      child: AppCard(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.secondaryNavy
                                    : AppColors.primaryNavy.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: AppColors.goldAccent.withOpacity(0.3),
                                  width: 1,
                                ),
                              ),
                              child: const Icon(
                                Icons.folder_open_rounded,
                                color: AppColors.goldAccent,
                                size: 26,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          p['name']!,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: isDark
                                                ? AppColors.darkPrimaryText
                                                : AppColors.primaryNavy,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: p['status'] == 'نشط'
                                              ? AppColors.success
                                                  .withOpacity(0.15)
                                              : AppColors.primaryNavy
                                                  .withOpacity(0.1),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          p['status']!,
                                          style: TextStyle(
                                            color: p['status'] == 'نشط'
                                                ? AppColors.success
                                                : AppColors.secondaryText,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Text(
                                        p['type']!,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.goldDark,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '• ${p['points']}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: isDark
                                              ? AppColors.darkSecondaryText
                                              : AppColors.secondaryText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 14,
                              color: AppColors.secondaryText,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          }),
        ],
      ),
    );
  }
}
