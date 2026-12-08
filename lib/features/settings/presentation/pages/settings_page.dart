import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../../../core/widgets/header_widget.dart';
import '../../../auth/data/services/auth_service.dart';
import '../../../auth/presentation/pages/login_screen.dart';

class SettingsPage extends StatefulWidget {
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ThemeMode currentThemeMode;

  const SettingsPage({
    super.key,
    required this.onThemeModeChanged,
    required this.currentThemeMode,
  });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String _selectedAngleUnit = 'الدرجات الستينية (°)';
  int _selectedPrecision = 3;

  void _handleLogout(BuildContext context) async {
    await AuthService().logout();

    if (!context.mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (ctx) => LoginScreen(
          onThemeModeChanged: widget.onThemeModeChanged,
          currentThemeMode: widget.currentThemeMode,
        ),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentUser = AuthService().currentUser;
    final isGuest = AuthService().isGuestMode;

    return Scaffold(
      appBar: const CustomAppBar(
        title: 'إعدادات التطبيق',
        subtitle: 'تفضيلات وحدات الحساب والواجهة والجلسة',
        showBackButton: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // User Session Info Header Card
          if (currentUser != null) ...[
            const SectionHeaderWidget(
              title: 'حساب المستخدم والجلسة الحالية',
              subtitle: 'معلومات المستخدم المسجل وحالة الاتصال الميداني',
              icon: Icons.account_circle_rounded,
            ),
            AppCard(
              hasGoldBorder: true,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primaryNavy,
                      shape: BoxShape.circle,
                      border:
                          Border.all(color: AppColors.goldAccent, width: 1.5),
                    ),
                    child: Icon(
                      isGuest
                          ? Icons.offline_pin_rounded
                          : Icons.person_rounded,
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
                          currentUser.name,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: isDark
                                ? AppColors.darkPrimaryText
                                : AppColors.primaryNavy,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          currentUser.email,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.logout_rounded,
                        color: AppColors.error),
                    tooltip: 'تسجيل الخروج',
                    onPressed: () => _handleLogout(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          const SectionHeaderWidget(
            title: 'المظهر والواجهة',
            subtitle: 'تخصيص ثيم التطبيق',
            icon: Icons.palette_outlined,
          ),
          AppCard(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      isDark
                          ? Icons.dark_mode_rounded
                          : Icons.light_mode_rounded,
                      color: AppColors.goldAccent,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'الوضع الداكن (Dark Theme)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: isDark
                            ? AppColors.darkPrimaryText
                            : AppColors.primaryNavy,
                      ),
                    ),
                  ],
                ),
                Switch(
                  value: isDark,
                  activeColor: AppColors.goldAccent,
                  activeTrackColor: AppColors.secondaryNavy,
                  onChanged: (val) {
                    widget.onThemeModeChanged(
                      val ? ThemeMode.dark : ThemeMode.light,
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          const SectionHeaderWidget(
            title: 'وحدات الهندسة المساحية',
            subtitle: 'ضبط وحدات القياس والدقة العشرية',
            icon: Icons.square_foot_rounded,
          ),
          AppCard(
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'وحدة قياس الزوايا:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    DropdownButton<String>(
                      value: _selectedAngleUnit,
                      dropdownColor:
                          isDark ? AppColors.darkCardNavy : Colors.white,
                      underline: const SizedBox.shrink(),
                      items: [
                        'الدرجات الستينية (°)',
                        'الجراد (Grad)',
                        'الراديان (Rad)',
                      ]
                          .map(
                            (unit) => DropdownMenuItem(
                              value: unit,
                              child: Text(
                                unit,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _selectedAngleUnit = val;
                          });
                        }
                      },
                    ),
                  ],
                ),
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'عدد الخانات العشرية للمناسيب:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    DropdownButton<int>(
                      value: _selectedPrecision,
                      dropdownColor:
                          isDark ? AppColors.darkCardNavy : Colors.white,
                      underline: const SizedBox.shrink(),
                      items: [2, 3, 4]
                          .map(
                            (prec) => DropdownMenuItem(
                              value: prec,
                              child: Text(
                                '$prec خانات (0.000)',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _selectedPrecision = val;
                          });
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),
          // App About Card
          AppCard(
            hasGoldBorder: true,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryNavy,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.goldAccent, width: 1.5),
                  ),
                  child: const Icon(
                    Icons.architecture_rounded,
                    color: AppColors.goldAccent,
                    size: 36,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  AppConstants.appName,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.goldDark,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  AppConstants.appTagline,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.secondaryText,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'الإصدار: ${AppConstants.appVersion}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryNavy,
                  ),
                ),
                const Divider(height: 24),
                const Text(
                  AppConstants.copyright,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.secondaryText,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
