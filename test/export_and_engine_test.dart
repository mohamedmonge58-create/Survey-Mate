import 'package:flutter_test/flutter_test.dart';
import 'package:survey_mate/core/engine/survey_calculator_engine.dart';

void main() {
  group('Professional Surveying Engine & Export Utility Tests', () {
    test('1. Leveling H.I calculator produces structured fieldbook result', () {
      final inputs = {'bm': 100.0, 'bs': 1.45, 'fs': 0.85};
      final result = SurveyCalculatorEngine.calculate(
        toolId: 'level_hi',
        toolTitle: 'منسوب سطح الميزان (H.I)',
        inputs: inputs,
      );

      expect(result.isValid, isTrue);
      expect(result.mainResultValue, equals('101.450'));
      expect(result.levelingRows.length, equals(2));
      expect(result.levelingRows.first.pointId, equals('BM1'));
      expect(result.levelingRows.last.reducedLevel, closeTo(100.600, 0.001));

      final textReport = result.toStructuredSummaryText();
      expect(textReport, contains('SURVEY MATE — تقرير حساب مساحي ميداني'));
      expect(textReport, contains('منسوب سطح الميزان (H.I)'));

      final csvContent = result.toCsvContent();
      expect(csvContent, contains('Parameter,Value,Unit'));
    });

    test(
        '2. Slope Level Calculator (slope_calc) calculates target RL from distance and grade',
        () {
      final inputs = {
        'start_lvl': 50.0,
        'dist': 100.0,
        'grade': 2.5,
      };
      final result = SurveyCalculatorEngine.calculate(
        toolId: 'slope_calc',
        toolTitle: 'حساب منسوب بالميل',
        inputs: inputs,
      );

      expect(result.isValid, isTrue);
      expect(result.mainResultValue, equals('52.500'));
    });

    test(
        '3. Profile Leveling Sheet (level_sheet) calculates leveling rows and closing check',
        () {
      final inputs = {
        'bm': 100.0,
        'bs': 1.45,
        'is1': 1.20,
        'is2': 0.95,
        'fs': 0.75,
      };
      final result = SurveyCalculatorEngine.calculate(
        toolId: 'level_sheet',
        toolTitle: 'جدول الميزانية الطولية',
        inputs: inputs,
      );

      expect(result.isValid, isTrue);
      expect(result.mainResultValue, equals('100.700'));
      expect(result.levelingRows.length, equals(4));
    });

    test(
        '4. Circle Base Area & Rise Volume (circle_segment) calculates area and required cubic volume',
        () {
      final inputs = {
        'radius': 5.0,
        'rise_height': 3.0,
      };
      final result = SurveyCalculatorEngine.calculate(
        toolId: 'circle_segment',
        toolTitle: 'مساحة الدائرة والكمية المطلوبة للصعود',
        inputs: inputs,
      );

      expect(result.isValid, isTrue);
      // R = 5, H = 3 => Area = 78.540 m², Volume = 235.619 m³
      expect(result.mainResultValue, equals('235.619'));
    });

    test(
        '5. Quadrilateral Area & Rise Volume (polygon_area) calculates area and cubic quantity',
        () {
      final inputs = {
        'length': 20.0,
        'width': 15.0,
        'rise_height': 3.0,
      };
      final result = SurveyCalculatorEngine.calculate(
        toolId: 'polygon_area',
        toolTitle: 'مساحة الشكل الرباعي والكمية المطلوبة للصعود',
        inputs: inputs,
      );

      expect(result.isValid, isTrue);
      // Area = 20 * 15 = 300 m², Volume = 300 * 3 = 900 m³
      expect(result.mainResultValue, equals('900.000'));
    });

    test(
        '6. Regular & Irregular Polygon Volume (regular_polygon, irregular_polygon) calculates required cubic quantity',
        () {
      final regInputs = {
        'sides_count': 6.0,
        'side_length': 10.0,
        'rise_height': 3.0,
      };
      final regResult = SurveyCalculatorEngine.calculate(
        toolId: 'regular_polygon',
        toolTitle: 'المضلع المنتظم والكمية المطلوبة',
        inputs: regInputs,
      );
      expect(regResult.isValid, isTrue);

      final irregInputs = {
        'avg_length': 25.0,
        'avg_width': 18.0,
        'rise_height': 3.0,
      };
      final irregResult = SurveyCalculatorEngine.calculate(
        toolId: 'irregular_polygon',
        toolTitle: 'المضلع غير المنتظم والكمية المطلوبة',
        inputs: irregInputs,
      );
      expect(irregResult.isValid, isTrue);
      // Area = 25 * 18 = 450 m², Volume = 450 * 3 = 1350 m³
      expect(irregResult.mainResultValue, equals('1350.000'));
    });

    test(
        '7. Polar to Rectangular coordinates calculation produces point rows and CSV export',
        () {
      final inputs = {
        'e1': 500000.0,
        'n1': 2700000.0,
        'dist': 100.0,
        'az': 90.0,
      };
      final result = SurveyCalculatorEngine.calculate(
        toolId: 'polar_to_rect',
        toolTitle: 'حساب الإحداثيات من الانحراف',
        inputs: inputs,
      );

      expect(result.isValid, isTrue);
      expect(result.pointsTable.length, equals(2));
      expect(result.pointsTable.last.easting, closeTo(500100.0, 0.001));
      expect(result.pointsTable.last.northing, closeTo(2700000.0, 0.001));

      final csv = result.toCsvContent();
      expect(csv, contains('Point_ID,Easting_E,Northing_N,Elevation_Z,Code'));
      expect(csv, contains('P2,500100.000,2700000.000'));
    });

    test('8. Invalid inputs return error message in calculation result', () {
      final inputs = {
        'side_a': 10.0,
        'side_b': 10.0,
        'side_c': 50.0,
        'rise_height': 3.0
      };
      final result = SurveyCalculatorEngine.calculate(
        toolId: 'triangle_area',
        toolTitle: 'مساحة المثلث',
        inputs: inputs,
      );

      expect(result.isValid, isFalse);
      expect(result.errorMessage,
          contains('أطوال الأضلاع المدخلة لا تشكل مثلثاً مغلقاً'));
    });
  });
}
