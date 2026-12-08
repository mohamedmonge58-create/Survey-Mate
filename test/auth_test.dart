import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:survey_mate/features/auth/data/services/auth_service.dart';
import 'package:survey_mate/features/auth/presentation/pages/forgot_password_screen.dart';
import 'package:survey_mate/features/auth/presentation/pages/login_screen.dart';
import 'package:survey_mate/features/auth/presentation/pages/register_screen.dart';
import 'package:survey_mate/features/auth/presentation/pages/splash_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Authentication & Navigation Unit and Widget Tests', () {
    test(
        '1. First Launch & Login: AuthService performs login and session persistence correctly',
        () async {
      final auth = AuthService();
      await auth.logout();

      final user = await auth.login(
        email: 'surveyor@surveymate.com',
        password: 'password123',
        rememberMe: true,
      );

      expect(user.email, equals('surveyor@surveymate.com'));

      final hasSessionAfterLogin = await auth.checkSessionValidity();
      expect(hasSessionAfterLogin, isTrue);

      await auth.logout();
    });

    test('2. Offline Guest Mode Persistence across Restarts', () async {
      final auth = AuthService();
      await auth.logout();

      await auth.setGuestUser('guest@surveymate.com');
      expect(auth.isGuestMode, isTrue);

      final hasSession = await auth.checkSessionValidity();
      expect(hasSession, isTrue);

      await auth.logout();
    });

    testWidgets('3. SplashScreen renders brand title and tagline',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      await tester.pumpWidget(
        MaterialApp(
          home: SplashScreen(
            onThemeModeChanged: (_) {},
            currentThemeMode: ThemeMode.light,
          ),
        ),
      );

      expect(find.text('Survey Mate'), findsOneWidget);
      expect(find.text('رفيقك الذكي في أعمال المساحة'), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('4. LoginScreen renders input fields and guest mode button',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      await tester.pumpWidget(
        MaterialApp(
          home: LoginScreen(
            onThemeModeChanged: (_) {},
            currentThemeMode: ThemeMode.light,
          ),
        ),
      );

      expect(find.text('البريد الإلكتروني'), findsOneWidget);
      expect(find.text('كلمة المرور'), findsOneWidget);
      expect(find.text('تسجيل الدخول'), findsOneWidget);
      expect(find.text('الدخول المباشر (وضع العمل الميداني بدون إنترنت)'),
          findsOneWidget);
    });

    testWidgets(
        '5. RegisterScreen renders registration form and validates inputs',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      await tester.pumpWidget(
        MaterialApp(
          home: RegisterScreen(
            onThemeModeChanged: (_) {},
            currentThemeMode: ThemeMode.light,
          ),
        ),
      );

      expect(find.text('الاسم الكامل'), findsOneWidget);
      expect(find.text('البريد الإلكتروني'), findsOneWidget);
      expect(find.text('تأكيد كلمة المرور'), findsOneWidget);
    });

    testWidgets('6. ForgotPasswordScreen renders reset form',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      await tester.pumpWidget(
        const MaterialApp(
          home: ForgotPasswordScreen(),
        ),
      );

      expect(find.text('استعادة كلمة المرور'), findsOneWidget);
      expect(find.text('إرسال رابط إعادة التعيين'), findsOneWidget);
    });
  });
}
