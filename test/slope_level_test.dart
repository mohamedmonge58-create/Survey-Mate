import 'package:flutter_test/flutter_test.dart';
import 'package:survey_mate/core/engine/survey_calculator_engine.dart';
import 'package:survey_mate/features/categories/domain/entities/category_entity.dart';
import 'package:survey_mate/features/categories/domain/entities/tool_entity.dart';

void main() {
  group('Slope & Level Station Distribution Tests', () {
    test('1. level_diff tool has diagramType set to DiagramType.none', () {
      final levelingCat =
          CategoryEntity.allCategories.firstWhere((c) => c.id == 'leveling');
      final levelDiffTool =
          levelingCat.tools.firstWhere((t) => t.id == 'level_diff');

      expect(levelDiffTool.diagramType, equals(DiagramType.none));
    });

    test(
        '2. Real Example 1 Descending Slope (Z_start=10.000m, Z_end=9.500m, Dist=15m, Step=5m)',
        () {
      final inputs = {
        'e1': 10.000,
        'e2': 9.500,
        'dist': 15.0,
        'step': 5.0,
      };

      final result = SurveyCalculatorEngine.calculate(
        toolId: 'level_diff',
        toolTitle: 'حساب المناسيب ونسبة الميل',
        inputs: inputs,
      );

      expect(result.isValid, isTrue);
      expect(result.slopeStations.length, equals(4));

      // P0: 0m -> 10.000m, change 0.0m
      expect(result.slopeStations[0].pointId, equals('P0'));
      expect(result.slopeStations[0].distFromStart, equals(0.0));
      expect(result.slopeStations[0].designElevation, equals(10.000));
      expect(result.slopeStations[0].elevationChange, equals(0.0));

      // P1: 5m -> 9.8333m -> rounded 9.833m
      expect(result.slopeStations[1].pointId, equals('P1'));
      expect(result.slopeStations[1].distFromStart, equals(5.0));
      expect(result.slopeStations[1].designElevation, closeTo(9.833, 0.001));
      expect(result.slopeStations[1].elevationChange, closeTo(-0.167, 0.001));

      // P2: 10m -> 9.6667m -> rounded 9.667m
      expect(result.slopeStations[2].pointId, equals('P2'));
      expect(result.slopeStations[2].distFromStart, equals(10.0));
      expect(result.slopeStations[2].designElevation, closeTo(9.667, 0.001));
      expect(result.slopeStations[2].elevationChange, closeTo(-0.166, 0.001));

      // P3: 15m -> 9.500m -> 9.500m
      expect(result.slopeStations[3].pointId, equals('P3'));
      expect(result.slopeStations[3].distFromStart, equals(15.0));
      expect(result.slopeStations[3].designElevation, equals(9.500));
      expect(result.slopeStations[3].elevationChange, closeTo(-0.167, 0.001));
    });

    test(
        '3. Real Example 2 Ascending Slope (Z_start=9.500m, Z_end=10.000m, Dist=15m, Step=5m)',
        () {
      final inputs = {
        'e1': 9.500,
        'e2': 10.000,
        'dist': 15.0,
        'step': 5.0,
      };

      final result = SurveyCalculatorEngine.calculate(
        toolId: 'level_diff',
        toolTitle: 'حساب المناسيب ونسبة الميل',
        inputs: inputs,
      );

      expect(result.isValid, isTrue);
      expect(result.slopeStations.length, equals(4));

      // P0: 0m -> 9.500m
      expect(result.slopeStations[0].designElevation, equals(9.500));

      // P1: 5m -> 9.667m
      expect(result.slopeStations[1].designElevation, closeTo(9.667, 0.001));
      expect(result.slopeStations[1].elevationChange, closeTo(0.167, 0.001));

      // P2: 10m -> 9.833m
      expect(result.slopeStations[2].designElevation, closeTo(9.833, 0.001));
      expect(result.slopeStations[2].elevationChange, closeTo(0.166, 0.001));

      // P3: 15m -> 10.000m
      expect(result.slopeStations[3].designElevation, equals(10.000));
      expect(result.slopeStations[3].elevationChange, closeTo(0.167, 0.001));
    });

    test('4. Non-evenly divisible total distance (Dist=17m, Step=5m)', () {
      final inputs = {
        'e1': 10.000,
        'e2': 9.500,
        'dist': 17.0,
        'step': 5.0,
      };

      final result = SurveyCalculatorEngine.calculate(
        toolId: 'level_diff',
        toolTitle: 'حساب المناسيب ونسبة الميل',
        inputs: inputs,
      );

      expect(result.isValid, isTrue);
      // Stations: P0 (0m), P1 (5m), P2 (10m), P3 (15m), P4 (17m)
      expect(result.slopeStations.length, equals(5));
      expect(result.slopeStations.last.distFromStart, equals(17.0));
      expect(result.slopeStations.last.designElevation, equals(9.500));
      expect(result.slopeStations.last.interval, equals(2.0)); // 17 - 15 = 2m
    });
  });
}
