import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme/app_theme.dart';
import 'core/constants/app_constants.dart';
import 'core/constants/app_localizations.dart';
import 'features/auth/presentation/pages/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SurveyMateApp());
}

class SurveyMateApp extends StatefulWidget {
  const SurveyMateApp({super.key});

  @override
  State<SurveyMateApp> createState() => _SurveyMateAppState();
}

class _SurveyMateAppState extends State<SurveyMateApp> {
  ThemeMode _themeMode = ThemeMode.light;
  Locale _locale = const Locale('ar', 'EG');

  @override
  void initState() {
    super.initState();
    _loadSavedPreferences();
  }

  void _loadSavedPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedTheme = prefs.getString('survey_mate_theme_mode');
      final savedLang = prefs.getString('survey_mate_language_code');

      if (mounted) {
        setState(() {
          if (savedTheme == 'dark') {
            _themeMode = ThemeMode.dark;
          } else if (savedTheme == 'light') {
            _themeMode = ThemeMode.light;
          }

          if (savedLang == 'en') {
            _locale = const Locale('en', 'US');
          } else if (savedLang == 'ar') {
            _locale = const Locale('ar', 'EG');
          }
        });
      }
    } catch (e) {
      debugPrint('[MAIN_LOG] Initial preferences load notice: $e');
    }
  }

  void _updateThemeMode(ThemeMode mode) async {
    setState(() {
      _themeMode = mode;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'survey_mate_theme_mode',
        mode == ThemeMode.dark ? 'dark' : 'light',
      );
    } catch (e) {
      debugPrint('[MAIN_LOG] Theme preference save notice: $e');
    }
  }

  void updateLocale(Locale locale) async {
    setState(() {
      _locale = locale;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'survey_mate_language_code',
        locale.languageCode,
      );
    } catch (e) {
      debugPrint('[MAIN_LOG] Language preference save notice: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: _themeMode,
      locale: _locale,
      supportedLocales: const [
        Locale('ar', 'EG'),
        Locale('ar'),
        Locale('en', 'US'),
        Locale('en'),
      ],
      localizationsDelegates: const [
        AppLocalizationsDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: SplashScreen(
        onThemeModeChanged: _updateThemeMode,
        currentThemeMode: _themeMode,
      ),
    );
  }
}
