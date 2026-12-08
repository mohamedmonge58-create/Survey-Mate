import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:survey_mate/main.dart';
import 'package:survey_mate/core/constants/app_constants.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'survey_mate_is_guest_mode': true,
      'survey_mate_user_email': 'guest@surveymate.com',
      'survey_mate_user_name': 'مسّاح محترف (زائر)',
    });
  });

  testWidgets('Survey Mate app renders correctly with Arabic RTL layout',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    await tester.pumpWidget(const SurveyMateApp());
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    // Verify Brand Title & Subtitle on MainLayoutPage
    expect(find.text(AppConstants.appName), findsOneWidget);
    expect(find.text(AppConstants.appTagline), findsOneWidget);

    // Verify Bottom Navigation Items
    expect(find.text(AppConstants.navHome), findsOneWidget);
    expect(find.text(AppConstants.navCalculators), findsOneWidget);
    expect(find.text(AppConstants.navProjects), findsOneWidget);
    expect(find.text(AppConstants.navSettings), findsOneWidget);
  });

  testWidgets('Navigation between bottom navigation tabs works seamlessly',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    await tester.pumpWidget(const SurveyMateApp());
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    // Tap on Calculators tab
    await tester.tap(find.text(AppConstants.navCalculators));
    await tester.pumpAndSettle();
    expect(find.text('جميع الحاسبات المساحية'), findsOneWidget);

    // Tap on Projects tab
    await tester.tap(find.text(AppConstants.navProjects));
    await tester.pumpAndSettle();
    expect(find.text('المشاريع والدفتر الميداني'), findsOneWidget);

    // Tap on Settings tab
    await tester.tap(find.text(AppConstants.navSettings));
    await tester.pumpAndSettle();
    expect(find.text('إعدادات التطبيق'), findsOneWidget);
  });

  testWidgets('Opening category detail screen renders sub-tools',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    await tester.pumpWidget(const SurveyMateApp());
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    // Tap on first category "المناسيب والميزانية"
    await tester.tap(find.text('المناسيب والميزانية').first,
        warnIfMissed: false);
    await tester.pumpAndSettle();

    // Verify tool "حساب المناسيب ونسبة الميل (Slope & Levels)" is displayed
    expect(find.text('حساب المناسيب ونسبة الميل (Slope & Levels)'),
        findsOneWidget);
  });
}
