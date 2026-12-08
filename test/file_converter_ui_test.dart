import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:survey_mate/core/constants/app_localizations.dart';
import 'package:survey_mate/core/theme/app_theme.dart';
import 'package:survey_mate/features/file_converter/domain/models/file_converter_models.dart';
import 'package:survey_mate/features/file_converter/presentation/pages/file_converter_page.dart';
import 'package:survey_mate/features/file_converter/presentation/widgets/empty_converter_state.dart';
import 'package:survey_mate/features/file_converter/presentation/widgets/file_format_badge.dart';
import 'package:survey_mate/features/file_converter/presentation/widgets/picked_file_header_card.dart';
import 'package:survey_mate/features/file_converter/presentation/widgets/survey_preview_card.dart';
import 'package:survey_mate/features/file_converter/presentation/widgets/target_format_grid.dart';

Widget createTestableWidget(Widget child, {Locale locale = const Locale('ar', 'EG')}) {
  return MaterialApp(
    locale: locale,
    theme: AppTheme.lightTheme,
    darkTheme: AppTheme.darkTheme,
    themeMode: ThemeMode.light,
    localizationsDelegates: const [
      AppLocalizationsDelegate(),
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const [
      Locale('ar', 'EG'),
      Locale('en', 'US'),
    ],
    home: child,
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('File Converter UI & Widget Tests', () {
    testWidgets('1. Renders FileConverterPage in Empty State initially',
        (WidgetTester tester) async {
      await tester.pumpWidget(createTestableWidget(const FileConverterPage()));
      await tester.pumpAndSettle();

      expect(find.byType(EmptyConverterState), findsOneWidget);
      expect(find.text('اختر ملفًا للتحويل'), findsOneWidget);
      expect(find.text('اختيار ملف'), findsOneWidget);

      expect(find.text('SDR'), findsWidgets);
      expect(find.text('DWG'), findsWidgets);
      expect(find.text('DXF'), findsWidgets);
      expect(find.text('CSV'), findsWidgets);
    });

    testWidgets('2. Renders Picked File Header Card with file info & badge',
        (WidgetTester tester) async {
      final fileInfo = DetectedFileInfo(
        file: File('/path/test_job.sdr'),
        name: 'test_job.sdr',
        size: 10240,
        extension: 'sdr',
        detectedFormat: FileFormat.sdr,
      );

      await tester.pumpWidget(
        createTestableWidget(
          Scaffold(
            body: PickedFileHeaderCard(
              fileInfo: fileInfo,
              onChangeFile: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('test_job.sdr'), findsOneWidget);
      expect(find.text('10.0 KB'), findsOneWidget);
      expect(find.text('تغيير الملف'), findsOneWidget);
      expect(find.byType(FileFormatBadge), findsOneWidget);
    });

    testWidgets('3. Renders Survey Preview Card with points count & table',
        (WidgetTester tester) async {
      final fileInfo = DetectedFileInfo(
        file: File('/path/test_job.sdr'),
        name: 'test_job.sdr',
        size: 10240,
        extension: 'sdr',
        detectedFormat: FileFormat.sdr,
        parsedPointsPreview: const [
          SurveyPoint(
            id: 'P101',
            northing: 1000.5,
            easting: 2000.25,
            elevation: 10.0,
            code: 'STN',
          ),
        ],
      );

      await tester.pumpWidget(
        createTestableWidget(
          Scaffold(
            body: SurveyPreviewCard(fileInfo: fileInfo),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('معاينة النقاط المساحية'), findsOneWidget);
      expect(find.text('1 نقاط'), findsOneWidget);
      expect(find.text('P101'), findsOneWidget);
      expect(find.text('1000.500'), findsOneWidget);
    });

    testWidgets('4. TargetFormatGrid shows available target conversion cards',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        createTestableWidget(
          Scaffold(
            body: SingleChildScrollView(
              child: TargetFormatGrid(
                sourceFormat: FileFormat.sdr,
                onSelectTarget: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('تحويل إلى'), findsOneWidget);
      expect(find.text('SDR → points DXF (generated from survey points)'), findsOneWidget);
      expect(find.text('SDR → CSV (Excel Spreadsheet)'), findsOneWidget);
    });
  });
}
