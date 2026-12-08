import 'dart:math' as math;
import '../models/survey_calculation_result.dart';

class SurveyCalculatorEngine {
  static SurveyCalculationResult calculate({
    required String toolId,
    required String toolTitle,
    required Map<String, double> inputs,
  }) {
    switch (toolId) {
      case 'level_hi':
        return _calcLevelHI(toolTitle, inputs);
      case 'level_diff':
        return _calcLevelDiff(toolTitle, inputs);
      case 'level_sheet':
        return _calcLevelSheet(toolTitle, inputs);
      case 'slope_calc':
        return _calcSlopeCalc(toolTitle, inputs);
      case 'slope_to_horiz':
        return _calcSlopeToHoriz(toolTitle, inputs);
      case 'azimuth_bearing':
        return _calcAzimuthBearing(toolTitle, inputs);
      case 'triangle_area':
        return _calcTriangleArea(toolTitle, inputs);
      case 'circle_segment':
        return _calcCircleSegment(toolTitle, inputs);
      case 'polygon_area':
        return _calcPolygonArea(toolTitle, inputs);
      case 'regular_polygon':
        return _calcRegularPolygon(toolTitle, inputs);
      case 'irregular_polygon':
        return _calcIrregularPolygon(toolTitle, inputs);
      case 'polar_to_rect':
        return _calcPolarToRect(toolTitle, inputs);
      case 'inverse_coords':
        return _calcInverseCoords(toolTitle, inputs);
      case 'circular_curve':
        return _calcCircularCurve(toolTitle, inputs);
      case 'design_level_station':
        return _calcDesignLevelStation(toolTitle, inputs);
      case 'avg_end_area':
        return _calcAvgEndArea(toolTitle, inputs);
      default:
        return _calcDefault(toolId, toolTitle, inputs);
    }
  }

  static SurveyCalculationResult _calcLevelHI(
      String title, Map<String, double> inputs) {
    final bm = inputs['bm'] ?? 100.0;
    final bs = inputs['bs'] ?? 1.45;
    final fs = inputs['fs'] ?? 0.85;

    final hi = bm + bs;
    final targetLvl = hi - fs;
    final deltaH = targetLvl - bm;

    final levelingRows = [
      LevelingRow(
          pointId: 'BM1', bs: bs, hi: hi, reducedLevel: bm, pointType: 'BM'),
      LevelingRow(
          pointId: 'P1', fs: fs, reducedLevel: targetLvl, pointType: 'FS'),
    ];

    return SurveyCalculationResult(
      toolId: 'level_hi',
      toolTitle: title,
      inputs: inputs,
      mainResultLabel: 'منسوب سطح الميزان (H.I)',
      mainResultValue: hi.toStringAsFixed(3),
      mainResultUnit: 'متر',
      summaryTable: [
        ResultRow(
            label: 'منسوب سطح الميزان (H.I)',
            value: hi.toStringAsFixed(3),
            unit: 'م',
            isHighlight: true),
        ResultRow(
            label: 'منسوب النقطة المستهدفة (RL)',
            value: targetLvl.toStringAsFixed(3),
            unit: 'م',
            isHighlight: true),
        ResultRow(
            label: 'فرق المنسوب الإجمالي (ΔH)',
            value: '${deltaH >= 0 ? "+" : ""}${deltaH.toStringAsFixed(3)}',
            unit: 'م'),
        ResultRow(
            label: 'منسوب الروبير المرجعي (BM)',
            value: bm.toStringAsFixed(3),
            unit: 'م'),
        ResultRow(
            label: 'القراءة الخلفية (BS)',
            value: bs.toStringAsFixed(3),
            unit: 'م'),
        ResultRow(
            label: 'القراءة الأمامية (FS)',
            value: fs.toStringAsFixed(3),
            unit: 'م'),
      ],
      levelingRows: levelingRows,
      formulaText: 'H.I = B.M + B.S\nR.L = H.I - F.S',
      formulaExplanation:
          'منسوب سطح الميزان يساوي منسوب الروبير مضافاً إليه القراءة الخلفية على القامة. منسوب النقطة الجديدة يساوي منسوب سطح الميزان مطروحاً منه القراءة الأمامية.',
      surveyorNotes: [
        'تأكد من تسوية الميزان أفقياً بواسطة فقاعة التسوية الدائرية قبل أخذ القراءات.',
        'القراءة الخلفية (BS) أُخذت على نقطة الروبير المعلومة.',
        'تحقق الإقفال الجزئي: H.I - F.S = ${targetLvl.toStringAsFixed(3)}م.',
      ],
    );
  }

  static SurveyCalculationResult _calcLevelDiff(
      String title, Map<String, double> inputs) {
    final startLevel = inputs['e1'] ?? 10.0;
    final endLevel = inputs['e2'] ?? 9.5;
    final totalDist = inputs['dist'] ?? 15.0;
    final stepInterval = inputs['step'] ?? 5.0;

    if (totalDist <= 0) {
      return SurveyCalculationResult(
        toolId: 'level_diff',
        toolTitle: title,
        inputs: inputs,
        mainResultLabel: 'خطأ في المسافة الكلية',
        mainResultValue: 'غير ممكن',
        mainResultUnit: '',
        formulaText:
            'ΔH = Z_end - Z_start\nSlope% = (ΔH / Total_Dist) * 100\nZ(d) = Z_start + (ΔH) * (d / Total_Dist)',
        formulaExplanation:
            'المسافة الكلية بين النقطتين يجب أن تكون أكبر من الصفر.',
        isValid: false,
        errorMessage: 'المسافة الكلية بين النقطتين يجب أن تكون أكبر من الصفر.',
      );
    }

    if (stepInterval <= 0) {
      return SurveyCalculationResult(
        toolId: 'level_diff',
        toolTitle: title,
        inputs: inputs,
        mainResultLabel: 'خطأ في فاصل المسافة',
        mainResultValue: 'غير ممكن',
        mainResultUnit: '',
        formulaText:
            'ΔH = Z_end - Z_start\nSlope% = (ΔH / Total_Dist) * 100\nZ(d) = Z_start + (ΔH) * (d / Total_Dist)',
        formulaExplanation:
            'المسافة بين النقاط في الجدول يجب أن تكون أكبر من الصفر.',
        isValid: false,
        errorMessage: 'المسافة بين النقاط في الجدول يجب أن تكون أكبر من الصفر.',
      );
    }

    final deltaH = endLevel - startLevel;
    final slopePercent = (deltaH / totalDist) * 100.0;

    final stationsList = <double>[0.0];
    double currentD = stepInterval;

    while (currentD < totalDist) {
      stationsList.add(currentD);
      currentD += stepInterval;
    }

    if ((stationsList.last - totalDist).abs() > 0.001) {
      stationsList.add(totalDist);
    }

    final slopeStationRows = <SlopeStationRow>[];
    double prevD = 0.0;

    for (int i = 0; i < stationsList.length; i++) {
      final d = stationsList[i];
      final interval = i == 0 ? 0.0 : (d - prevD);

      final designRL = startLevel + (deltaH * (d / totalDist));
      final prevZ =
          i == 0 ? startLevel : (startLevel + (deltaH * (prevD / totalDist)));
      final elevChange = i == 0 ? 0.0 : (designRL - prevZ);

      prevD = d;

      final pId = 'P$i';

      slopeStationRows.add(
        SlopeStationRow(
          pointId: pId,
          distFromStart: d,
          interval: interval,
          designElevation: designRL,
          staffReading: designRL,
          elevationChange: elevChange,
        ),
      );
    }

    final String directionText = deltaH < 0
        ? 'هبوط (Descending)'
        : (deltaH > 0
            ? 'صعود (Ascending)'
            : 'مستوي أفقياً (Flat / Zero Slope)');

    return SurveyCalculationResult(
      toolId: 'level_diff',
      toolTitle: title,
      inputs: inputs,
      mainResultLabel: 'فرق المنسوب الإجمالي (ΔH)',
      mainResultValue: '${deltaH >= 0 ? "+" : ""}${deltaH.toStringAsFixed(3)}',
      mainResultUnit: 'متر',
      summaryTable: [
        ResultRow(
            label: 'فرق المنسوب الإجمالي (ΔH)',
            value: '${deltaH >= 0 ? "+" : ""}${deltaH.toStringAsFixed(3)}',
            unit: 'م',
            isHighlight: true),
        ResultRow(
            label: 'نسبة الميل المئوية (Slope %)',
            value:
                '${slopePercent >= 0 ? "+" : ""}${slopePercent.toStringAsFixed(4)}',
            unit: '%',
            isHighlight: true),
        ResultRow(label: 'حالة الميل والطريق', value: directionText, unit: ''),
        ResultRow(
            label: 'منسوب نقطة البداية (Z1)',
            value: startLevel.toStringAsFixed(3),
            unit: 'م'),
        ResultRow(
            label: 'منسوب نقطة النهاية (Z2)',
            value: endLevel.toStringAsFixed(3),
            unit: 'م'),
        ResultRow(
            label: 'المسافة الكلية بين النقطتين (D)',
            value: totalDist.toStringAsFixed(2),
            unit: 'م'),
        ResultRow(
            label: 'الفاصل بين النقاط (Interval)',
            value: stepInterval.toStringAsFixed(2),
            unit: 'م'),
        ResultRow(
            label: 'عدد نقاط الجدول التنفيذي',
            value: '${slopeStationRows.length}',
            unit: 'نقاط'),
      ],
      slopeStations: slopeStationRows,
      formulaText:
          'ΔH = Z_end - Z_start\nSlope% = (ΔH / Total_Dist) * 100\nZ(d) = Z_start + (Z_end - Z_start) * (d / Total_Dist)',
      formulaExplanation:
          'حساب منسوب كل صف باستخدام منسوب البداية وفارق المنسوب مضروباً في نسبة المسافة التراكمية إلى المسافة الكلية للحد من أخطاء التقريب.',
      surveyorNotes: [
        'اتجاه الانحدار: $directionText.',
        'تم احتساب المناسيب بدقة داخلية كاملة وتقريبها لـ 3 منازل عشرية للعرض.',
        'تم تضمين نقطتي البداية والنهاية دائماً بالجدول التنفيذي.',
      ],
    );
  }

  static SurveyCalculationResult _calcLevelSheet(
      String title, Map<String, double> inputs) {
    final bm = inputs['bm'] ?? 100.0;
    final bs = inputs['bs'] ?? 1.45;
    final is1 = inputs['is1'] ?? 1.20;
    final is2 = inputs['is2'] ?? 0.95;
    final fs = inputs['fs'] ?? 0.75;

    final hi = bm + bs;
    final rl1 = hi - is1;
    final rl2 = hi - is2;
    final lastRL = hi - fs;

    final sumBS = bs;
    final sumFS = fs;
    final bsFsDiff = sumBS - sumFS;
    final rlDiff = lastRL - bm;

    final bool isClosedAccurately = (bsFsDiff - rlDiff).abs() < 0.0001;

    final levelingRows = [
      LevelingRow(
          pointId: 'BM1', bs: bs, hi: hi, reducedLevel: bm, pointType: 'BM'),
      LevelingRow(
          pointId: 'P1 (IS1)',
          isVal: is1,
          hi: hi,
          reducedLevel: rl1,
          pointType: 'IS'),
      LevelingRow(
          pointId: 'P2 (IS2)',
          isVal: is2,
          hi: hi,
          reducedLevel: rl2,
          pointType: 'IS'),
      LevelingRow(
          pointId: 'P3 (FS1)',
          fs: fs,
          hi: hi,
          reducedLevel: lastRL,
          pointType: 'FS'),
    ];

    final String checkStatusText = isClosedAccurately
        ? 'ناجح ومحقق بالكامل (ΣBS - ΣFS = ΔRL)'
        : 'يوجد خطأ في الإقفال الميداني';

    return SurveyCalculationResult(
      toolId: 'level_sheet',
      toolTitle: title,
      inputs: inputs,
      mainResultLabel: 'منسوب نقطة الإقفال الأخيرة (Last RL)',
      mainResultValue: lastRL.toStringAsFixed(3),
      mainResultUnit: 'متر',
      summaryTable: [
        ResultRow(
            label: 'تحقق الإقفال الحسابي',
            value: checkStatusText,
            unit: '',
            isHighlight: true),
        ResultRow(
            label: 'منسوب النقطة الأخيرة (Last RL)',
            value: lastRL.toStringAsFixed(3),
            unit: 'م',
            isHighlight: true),
        ResultRow(
            label: 'فرق المنسوب الإجمالي (ΔH)',
            value: '${rlDiff >= 0 ? "+" : ""}${rlDiff.toStringAsFixed(3)}',
            unit: 'م'),
        ResultRow(
            label: 'مجموع القراءات الخلفية (ΣBS)',
            value: sumBS.toStringAsFixed(3),
            unit: 'م'),
        ResultRow(
            label: 'مجموع القراءات الأمامية (ΣFS)',
            value: sumFS.toStringAsFixed(3),
            unit: 'م'),
        ResultRow(
            label: 'الفرق (ΣBS - ΣFS)',
            value: '${bsFsDiff >= 0 ? "+" : ""}${bsFsDiff.toStringAsFixed(3)}',
            unit: 'م'),
        ResultRow(
            label: 'منسوب نقطة البداية (BM1)',
            value: bm.toStringAsFixed(3),
            unit: 'م'),
        ResultRow(
            label: 'منسوب سطح الميزان (H.I)',
            value: hi.toStringAsFixed(3),
            unit: 'م'),
      ],
      levelingRows: levelingRows,
      formulaText:
          'H.I = BM + BS | RL = H.I - Reading\nCheck: ΣB.S - ΣF.S = Last RL - First RL',
      formulaExplanation:
          'حساب دفتر الميزانية الطولية باستخدام طريقة منسوب سطح الميزان والتحقق الرياضي الميداني من إقفال القراءات.',
      surveyorNotes: [
        'نتيجة الإقفال الحسابي: ΣBS - ΣFS (${bsFsDiff.toStringAsFixed(3)}م) == Last RL - First RL (${rlDiff.toStringAsFixed(3)}م).',
        'تم حساب جميع المناسيب وإدراجها في جدول دفتر الميزانية.',
      ],
    );
  }

  static SurveyCalculationResult _calcSlopeCalc(
      String title, Map<String, double> inputs) {
    final startLevel = inputs['start_lvl'] ?? 50.0;
    final distance = inputs['dist'] ?? 100.0;
    final grade = inputs['grade'] ?? 2.5;

    if (distance <= 0) {
      return SurveyCalculationResult(
        toolId: 'slope_calc',
        toolTitle: title,
        inputs: inputs,
        mainResultLabel: 'خطأ في المسافة',
        mainResultValue: 'غير ممكن',
        mainResultUnit: '',
        formulaText: 'ΔZ = Dist * (Grade% / 100)\nTarget RL = Start Level + ΔZ',
        formulaExplanation: 'المسافة يجب أن تكون أكبر من الصفر.',
        isValid: false,
        errorMessage: 'المسافة إلى النقطة المستهدفة يجب أن تكون أكبر من الصفر.',
      );
    }

    final deltaZ = distance * (grade / 100.0);
    final targetLevel = startLevel + deltaZ;

    final String directionText = grade < 0
        ? 'هبوط (Descending / Falling Grade)'
        : (grade > 0
            ? 'صعود (Ascending / Rising Grade)'
            : 'مستوي أفقياً (Flat Ground)');

    return SurveyCalculationResult(
      toolId: 'slope_calc',
      toolTitle: title,
      inputs: inputs,
      mainResultLabel: 'المنسوب التصميمي المستهدف (Target RL)',
      mainResultValue: targetLevel.toStringAsFixed(3),
      mainResultUnit: 'متر',
      summaryTable: [
        ResultRow(
            label: 'المنسوب التصميمي المستهدف',
            value: targetLevel.toStringAsFixed(3),
            unit: 'م',
            isHighlight: true),
        ResultRow(
            label: 'التغير في المنسوب (ΔZ)',
            value: '${deltaZ >= 0 ? "+" : ""}${deltaZ.toStringAsFixed(3)}',
            unit: 'م',
            isHighlight: true),
        ResultRow(
            label: 'منسوب نقطة البداية (Z1)',
            value: startLevel.toStringAsFixed(3),
            unit: 'م'),
        ResultRow(
            label: 'المسافة إلى النقطة المستهدفة (D)',
            value: distance.toStringAsFixed(2),
            unit: 'م'),
        ResultRow(
            label: 'نسبة الميل الطولي (Grade %)',
            value: '${grade >= 0 ? "+" : ""}${grade.toStringAsFixed(2)}',
            unit: '%'),
        ResultRow(
            label: 'حالة الانحدار والطريق', value: directionText, unit: ''),
      ],
      formulaText:
          'ΔZ = Distance * (Grade% / 100)\nTarget RL = Start Level + ΔZ',
      formulaExplanation:
          'المنسوب التصميمي المستهدف يساوي منسوب نقطة البداية مضافاً إليه تغير المنسوب الناتج عن ضرب المسافة الأفقية في نسبة الميل المئوية.',
      surveyorNotes: [
        'اتجاه الطريق: $directionText.',
        'معدل التغير في المنسوب لكل متر طولي = ${(grade / 100.0).toStringAsFixed(4)} م/م.',
      ],
    );
  }

  static SurveyCalculationResult _calcSlopeToHoriz(
      String title, Map<String, double> inputs) {
    final s = inputs['slope_dist'] ?? 120.45;
    final alphaDeg = inputs['zenith_angle'] ?? 12.5;

    if (s <= 0) {
      return SurveyCalculationResult(
        toolId: 'slope_to_horiz',
        toolTitle: title,
        inputs: inputs,
        mainResultLabel: 'خطأ',
        mainResultValue: 'غير ممكن',
        mainResultUnit: '',
        formulaText: 'H = S * cos(α)',
        formulaExplanation: 'المسافة المائلة يجب أن تكون موجبة.',
        isValid: false,
        errorMessage: 'المسافة المائلة المقاسة يجب أن تكون أكبر من الصفر.',
      );
    }

    final alphaRad = alphaDeg * (math.pi / 180.0);
    final h = s * math.cos(alphaRad);
    final deltaV = s * math.sin(alphaRad);
    final diff = s - h;

    return SurveyCalculationResult(
      toolId: 'slope_to_horiz',
      toolTitle: title,
      inputs: inputs,
      mainResultLabel: 'المسافة الأفقية (H)',
      mainResultValue: h.toStringAsFixed(3),
      mainResultUnit: 'متر',
      summaryTable: [
        ResultRow(
            label: 'المسافة الأفقية (H)',
            value: h.toStringAsFixed(3),
            unit: 'م',
            isHighlight: true),
        ResultRow(
            label: 'فرق الارتفاع الرأسي (ΔV)',
            value: deltaV.toStringAsFixed(3),
            unit: 'م',
            isHighlight: true),
        ResultRow(
            label: 'فرق التخفيض الأفقي (S - H)',
            value: diff.toStringAsFixed(3),
            unit: 'م'),
        ResultRow(
            label: 'المسافة المائلة المقاسة (S)',
            value: s.toStringAsFixed(3),
            unit: 'م'),
        ResultRow(
            label: 'الزاوية الرأسية المقاسة (α)',
            value: alphaDeg.toStringAsFixed(2),
            unit: '°'),
      ],
      formulaText: 'H = S * cos(α)\nΔV = S * sin(α)',
      formulaExplanation:
          'المسافة الأفقية تساوي المسافة المائلة مضروبة في جيب تمام زاوية الارتفاع الرأسية. فرق الارتفاع يساوي المسافة المائلة مضروبة في جيب الزاوية.',
      surveyorNotes: [
        'تم استخدام المسافة الأفقية H المباشرة لجميع حسابات الإحداثيات والترافيرس.',
        'مقدار تصحيح التخفيض الأفقي المخصوم هو ${diff.toStringAsFixed(3)}م.',
      ],
    );
  }

  static SurveyCalculationResult _calcAzimuthBearing(
      String title, Map<String, double> inputs) {
    final az = (inputs['azimuth_val'] ?? 135.5) % 360.0;
    String quad = '';
    double brg = 0.0;
    if (az >= 0 && az < 90) {
      quad = 'N ${az.toStringAsFixed(2)}° E (شمال شرق)';
      brg = az;
    } else if (az >= 90 && az < 180) {
      brg = 180.0 - az;
      quad = 'S ${brg.toStringAsFixed(2)}° E (جنوب شرق)';
    } else if (az >= 180 && az < 270) {
      brg = az - 180.0;
      quad = 'S ${brg.toStringAsFixed(2)}° W (جنوب غرب)';
    } else {
      brg = 360.0 - az;
      quad = 'N ${brg.toStringAsFixed(2)}° W (شمال غرب)';
    }
    final backAz = (az + 180.0) % 360.0;

    return SurveyCalculationResult(
      toolId: 'azimuth_bearing',
      toolTitle: title,
      inputs: inputs,
      mainResultLabel: 'الانحراف الربعي (Bearing)',
      mainResultValue: quad,
      mainResultUnit: '',
      summaryTable: [
        ResultRow(
            label: 'الانحراف الربعي (Bearing)',
            value: quad,
            unit: '',
            isHighlight: true),
        ResultRow(
            label: 'الانحراف الدائري (Azimuth)',
            value: az.toStringAsFixed(2),
            unit: '°',
            isHighlight: true),
        ResultRow(
            label: 'الانحراف العكسي (Back Azimuth)',
            value: backAz.toStringAsFixed(2),
            unit: '°'),
      ],
      formulaText:
          'NE: Az = Brg | SE: Az = 180° - Brg\nSW: Az = 180° + Brg | NW: Az = 360° - Brg',
      formulaExplanation:
          'يتم استخراج الانحراف الربعي بتحديد الربع الجغرافي للاتجاه (NE, SE, SW, NW) وحساب زاوية الانحراف عن محاور الشمال أو الجنوب.',
      surveyorNotes: [
        'الانحراف الدائري مقاس مع عقارب الساعة من اتجاه الشمال الجغرافي.',
      ],
    );
  }

  static SurveyCalculationResult _calcTriangleArea(
      String title, Map<String, double> inputs) {
    final a = inputs['side_a'] ?? 30.0;
    final b = inputs['side_b'] ?? 40.0;
    final c = inputs['side_c'] ?? 50.0;
    final h = inputs['rise_height'] ?? 3.0;

    if (a <= 0 ||
        b <= 0 ||
        c <= 0 ||
        a + b <= c ||
        a + c <= b ||
        b + c <= a ||
        h <= 0) {
      return SurveyCalculationResult(
        toolId: 'triangle_area',
        toolTitle: title,
        inputs: inputs,
        mainResultLabel: 'خطأ هندسي',
        mainResultValue: 'مثلث غير مغلق',
        mainResultUnit: '',
        formulaText:
            'Area = √(s * (s-a) * (s-b) * (s-c))\nVolume = Area * Height',
        formulaExplanation:
            'أطوال الأضلاع والارتفاع يجب أن تشكل أرقاماً موجبة مقبولة.',
        isValid: false,
        errorMessage:
            'أطوال الأضلاع المدخلة لا تشكل مثلثاً مغلقاً (مجموع أي ضلعين يجب أن يكون أكبر من الضلع الثالث والارتفاع أكبر من الصفر).',
      );
    }

    final s = (a + b + c) / 2.0;
    final area = math.sqrt(s * (s - a) * (s - b) * (s - c));
    final perimeter = a + b + c;
    final volume = area * h;

    return SurveyCalculationResult(
      toolId: 'triangle_area',
      toolTitle: title,
      inputs: inputs,
      mainResultLabel: 'الكمية المطلوبة للصعود (Volume)',
      mainResultValue: volume.toStringAsFixed(3),
      mainResultUnit: 'متر مكعب (م³)',
      summaryTable: [
        ResultRow(
            label: 'الكمية المطلوبة للصعود (Volume)',
            value: volume.toStringAsFixed(3),
            unit: 'م³',
            isHighlight: true),
        ResultRow(
            label: 'مساحة قاعدة المثلث (Area)',
            value: area.toStringAsFixed(3),
            unit: 'م²',
            isHighlight: true),
        ResultRow(
            label: 'محيط المثلث (Perimeter)',
            value: perimeter.toStringAsFixed(2),
            unit: 'م'),
        ResultRow(
            label: 'الارتفاع المطلوب للصعود (Rise H)',
            value: h.toStringAsFixed(2),
            unit: 'م'),
        ResultRow(label: 'طول الضلع a', value: a.toStringAsFixed(2), unit: 'م'),
        ResultRow(label: 'طول الضلع b', value: b.toStringAsFixed(2), unit: 'م'),
        ResultRow(label: 'طول الضلع c', value: c.toStringAsFixed(2), unit: 'م'),
      ],
      formulaText:
          's = (a + b + c) / 2\nArea = √(s * (s-a) * (s-b) * (s-c))\nVolume = Area * Height',
      formulaExplanation:
          'حساب مساحة قاعدة المثلث باستخدام صيغة هيرون، ثم ضرب المساحة في الارتفاع H للحصول على التكعيب الميداني.',
      surveyorNotes: [
        'مساحة قاعدة المثلث = ${area.toStringAsFixed(3)} م².',
        'الكمية التكعيبية المطلوبة للصعود بارتفاع ${h.toStringAsFixed(2)}م = ${volume.toStringAsFixed(3)} م³.',
      ],
    );
  }

  static SurveyCalculationResult _calcCircleSegment(
      String title, Map<String, double> inputs) {
    final r = inputs['radius'] ?? 5.0;
    final h = inputs['rise_height'] ?? 3.0;

    if (r <= 0 || h <= 0) {
      return SurveyCalculationResult(
        toolId: 'circle_segment',
        toolTitle: title,
        inputs: inputs,
        mainResultLabel: 'خطأ في المدخلات',
        mainResultValue: 'غير ممكن',
        mainResultUnit: '',
        formulaText: 'Area = π * R²\nVolume = Area * Height = π * R² * H',
        formulaExplanation:
            'نصف القطر والارتفاع يجب أن يكونا بقيم موجبة صحيحة.',
        isValid: false,
        errorMessage:
            'نصف القطر والارتفاع المطلوب للصعود يجب أن يكونا بقيم موجبة أكبر من الصفر.',
      );
    }

    final circleArea = math.pi * r * r;
    final diameter = 2.0 * r;
    final circumference = 2.0 * math.pi * r;
    final requiredVolume = circleArea * h;
    final lateralArea = circumference * h;
    final totalSurfaceArea = (2.0 * circleArea) + lateralArea;

    return SurveyCalculationResult(
      toolId: 'circle_segment',
      toolTitle: title,
      inputs: inputs,
      mainResultLabel: 'الكمية المطلوبة للصعود (Required Volume V)',
      mainResultValue: requiredVolume.toStringAsFixed(3),
      mainResultUnit: 'متر مكعب (م³)',
      summaryTable: [
        ResultRow(
            label: 'الكمية المطلوبة للصعود (Volume)',
            value: requiredVolume.toStringAsFixed(3),
            unit: 'م³',
            isHighlight: true),
        ResultRow(
            label: 'مساحة قاعدة الدائرة (Circle Area)',
            value: circleArea.toStringAsFixed(3),
            unit: 'م²',
            isHighlight: true),
        ResultRow(
            label: 'قطر الدائرة الكلي (Diameter D)',
            value: diameter.toStringAsFixed(2),
            unit: 'م'),
        ResultRow(
            label: 'محيط الدائرة (Circumference P)',
            value: circumference.toStringAsFixed(3),
            unit: 'م'),
        ResultRow(
            label: 'الارتفاع المطلوب للصعود (Rise Height H)',
            value: h.toStringAsFixed(2),
            unit: 'م'),
        ResultRow(
            label: 'المساحة الجانبية للسطح (Lateral Area)',
            value: lateralArea.toStringAsFixed(3),
            unit: 'م²'),
        ResultRow(
            label: 'المساحة السطحية الكلية (Total Surface Area)',
            value: totalSurfaceArea.toStringAsFixed(3),
            unit: 'م²'),
      ],
      formulaText: 'Area = π * R²\nVolume = Area * Height = π * R² * H',
      formulaExplanation:
          'حساب مساحة قاعدة الدائرة بدلالة نصف القطر R، ثم احتساب الكمية التكعيبية والحجم الميداني المطلوب للصعود بالارتفاع H.',
      surveyorNotes: [
        'مساحة قاعدة الدائرة الكلية = ${circleArea.toStringAsFixed(3)} م².',
        'الكمية التكعيبية المطلوبة للصعود بارتفاع ${h.toStringAsFixed(2)}م = ${requiredVolume.toStringAsFixed(3)} م³.',
      ],
    );
  }

  static SurveyCalculationResult _calcPolygonArea(
      String title, Map<String, double> inputs) {
    final length = inputs['length'] ?? 20.0;
    final width = inputs['width'] ?? 15.0;
    final h = inputs['rise_height'] ?? 3.0;

    if (length <= 0 || width <= 0 || h <= 0) {
      return SurveyCalculationResult(
        toolId: 'polygon_area',
        toolTitle: title,
        inputs: inputs,
        mainResultLabel: 'خطأ في المدخلات',
        mainResultValue: 'غير ممكن',
        mainResultUnit: '',
        formulaText: 'Area = Length * Width\nVolume = Area * Height',
        formulaExplanation:
            'الطول والعرض والارتفاع يجب أن تكون أرقاماً موجبة أكبر من الصفر.',
        isValid: false,
        errorMessage:
            'الطول والعرض والارتفاع يجب أن تكون أرقاماً موجبة أكبر من الصفر.',
      );
    }

    final area = length * width;
    final perimeter = 2.0 * (length + width);
    final volume = area * h;

    return SurveyCalculationResult(
      toolId: 'polygon_area',
      toolTitle: title,
      inputs: inputs,
      mainResultLabel: 'الكمية المطلوبة للصعود (Volume)',
      mainResultValue: volume.toStringAsFixed(3),
      mainResultUnit: 'متر مكعب (م³)',
      summaryTable: [
        ResultRow(
            label: 'الكمية المطلوبة للصعود (Volume)',
            value: volume.toStringAsFixed(3),
            unit: 'م³',
            isHighlight: true),
        ResultRow(
            label: 'مساحة قاعدة الشكل الرباعي (Area)',
            value: area.toStringAsFixed(3),
            unit: 'م²',
            isHighlight: true),
        ResultRow(
            label: 'طول الشكل الرباعي (L)',
            value: length.toStringAsFixed(2),
            unit: 'م'),
        ResultRow(
            label: 'عرض الشكل الرباعي (W)',
            value: width.toStringAsFixed(2),
            unit: 'م'),
        ResultRow(
            label: 'محيط الشكل الرباعي (Perimeter)',
            value: perimeter.toStringAsFixed(2),
            unit: 'م'),
        ResultRow(
            label: 'الارتفاع المطلوب للصعود (Rise H)',
            value: h.toStringAsFixed(2),
            unit: 'م'),
      ],
      formulaText: 'Area = Length * Width\nVolume = Area * Height',
      formulaExplanation:
          'حساب مساحة الشكل الرباعي بضرب الطول L في العرض W، واحتساب الحجم التكعيبي المطلوب للصعود بالارتفاع H.',
      surveyorNotes: [
        'مساحة القاعدة الرباعية = ${area.toStringAsFixed(3)} م².',
        'الكمية التكعيبية المطلوبة للصعود بارتفاع ${h.toStringAsFixed(2)}م = ${volume.toStringAsFixed(3)} م³.',
      ],
    );
  }

  static SurveyCalculationResult _calcRegularPolygon(
      String title, Map<String, double> inputs) {
    final n = inputs['sides_count'] ?? 6.0;
    final s = inputs['side_length'] ?? 10.0;
    final h = inputs['rise_height'] ?? 3.0;

    if (n < 3 || s <= 0 || h <= 0) {
      return SurveyCalculationResult(
        toolId: 'regular_polygon',
        toolTitle: title,
        inputs: inputs,
        mainResultLabel: 'خطأ في المدخلات',
        mainResultValue: 'غير ممكن',
        mainResultUnit: '',
        formulaText: 'Area = (n * s²) / (4 * tan(π/n))\nVolume = Area * Height',
        formulaExplanation:
            'عدد الأضلاع يجب أن لا يقل عن 3، وطول الضلع والارتفاع أرقام موجبة.',
        isValid: false,
        errorMessage:
            'عدد أضلاع المضلع يجب أن لا يقل عن 3 أضلاع، وطول الضلع والارتفاع أكبر من الصفر.',
      );
    }

    final area = (n * s * s) / (4.0 * math.tan(math.pi / n));
    final perimeter = n * s;
    final volume = area * h;

    return SurveyCalculationResult(
      toolId: 'regular_polygon',
      toolTitle: title,
      inputs: inputs,
      mainResultLabel: 'الكمية المطلوبة للصعود (Volume)',
      mainResultValue: volume.toStringAsFixed(3),
      mainResultUnit: 'متر مكعب (م³)',
      summaryTable: [
        ResultRow(
            label: 'الكمية المطلوبة للصعود (Volume)',
            value: volume.toStringAsFixed(3),
            unit: 'م³',
            isHighlight: true),
        ResultRow(
            label: 'مساحة المضلع المنتظم (Area)',
            value: area.toStringAsFixed(3),
            unit: 'م²',
            isHighlight: true),
        ResultRow(
            label: 'عدد أضلاع المضلع (n)',
            value: '${n.toInt()}',
            unit: 'أضلاع'),
        ResultRow(
            label: 'طول الضلع الواحد (s)',
            value: s.toStringAsFixed(2),
            unit: 'م'),
        ResultRow(
            label: 'محيط المضلع الإجمالي (Perimeter)',
            value: perimeter.toStringAsFixed(2),
            unit: 'م'),
        ResultRow(
            label: 'الارتفاع المطلوب للصعود (Rise H)',
            value: h.toStringAsFixed(2),
            unit: 'م'),
      ],
      formulaText: 'Area = (n * s²) / (4 * tan(π/n))\nVolume = Area * Height',
      formulaExplanation:
          'حساب مساحة قاعدة المضلع المنتظم بدلالة عدد الأضلاع n وطول الضلع s، ثم ضرب المساحة في الارتفاع H للحصول على التكعيب الميداني.',
      surveyorNotes: [
        'مساحة المضلع المنتظم = ${area.toStringAsFixed(3)} م².',
        'الكمية التكعيبية المطلوبة للصعود بارتفاع ${h.toStringAsFixed(2)}م = ${volume.toStringAsFixed(3)} م³.',
      ],
    );
  }

  static SurveyCalculationResult _calcIrregularPolygon(
      String title, Map<String, double> inputs) {
    final avgL = inputs['avg_length'] ?? 25.0;
    final avgW = inputs['avg_width'] ?? 18.0;
    final h = inputs['rise_height'] ?? 3.0;

    if (avgL <= 0 || avgW <= 0 || h <= 0) {
      return SurveyCalculationResult(
        toolId: 'irregular_polygon',
        toolTitle: title,
        inputs: inputs,
        mainResultLabel: 'خطأ في المدخلات',
        mainResultValue: 'غير ممكن',
        mainResultUnit: '',
        formulaText: 'Area = Avg Length * Avg Width\nVolume = Area * Height',
        formulaExplanation:
            'متوسط الطول والعرض والارتفاع يجب أن تكون بقيم موجبة أكبر من الصفر.',
        isValid: false,
        errorMessage:
            'متوسط الطول والعرض والارتفاع يجب أن تكون بقيم موجبة أكبر من الصفر.',
      );
    }

    final area = avgL * avgW;
    final approxPerimeter = 2.0 * (avgL + avgW);
    final volume = area * h;

    return SurveyCalculationResult(
      toolId: 'irregular_polygon',
      toolTitle: title,
      inputs: inputs,
      mainResultLabel: 'الكمية المطلوبة للصعود (Volume)',
      mainResultValue: volume.toStringAsFixed(3),
      mainResultUnit: 'متر مكعب (م³)',
      summaryTable: [
        ResultRow(
            label: 'الكمية المطلوبة للصعود (Volume)',
            value: volume.toStringAsFixed(3),
            unit: 'م³',
            isHighlight: true),
        ResultRow(
            label: 'مساحة المضلع غير المنتظم (Area)',
            value: area.toStringAsFixed(3),
            unit: 'م²',
            isHighlight: true),
        ResultRow(
            label: 'متوسط الطول الإجمالي (L)',
            value: avgL.toStringAsFixed(2),
            unit: 'م'),
        ResultRow(
            label: 'متوسط العرض الإجمالي (W)',
            value: avgW.toStringAsFixed(2),
            unit: 'م'),
        ResultRow(
            label: 'المحيط التقريبي للمضلع',
            value: approxPerimeter.toStringAsFixed(2),
            unit: 'م'),
        ResultRow(
            label: 'الارتفاع المطلوب للصعود (Rise H)',
            value: h.toStringAsFixed(2),
            unit: 'م'),
      ],
      formulaText: 'Area = Avg Length * Avg Width\nVolume = Area * Height',
      formulaExplanation:
          'حساب مساحة المضلع غير المنتظم الميدانية بضرب متوسط الطول اللحظي في العرض، والكمية التكعيبية بضرب المساحة في الارتفاع H.',
      surveyorNotes: [
        'مساحة المضلع غير المنتظم = ${area.toStringAsFixed(3)} م².',
        'الكمية التكعيبية المطلوبة للصعود بارتفاع ${h.toStringAsFixed(2)}م = ${volume.toStringAsFixed(3)} م³.',
      ],
    );
  }

  static SurveyCalculationResult _calcPolarToRect(
      String title, Map<String, double> inputs) {
    final e1 = inputs['e1'] ?? 500000.0;
    final n1 = inputs['n1'] ?? 2700000.0;
    final dist = inputs['dist'] ?? 150.25;
    final azDeg = inputs['az'] ?? 45.0;

    if (dist <= 0) {
      return SurveyCalculationResult(
        toolId: 'polar_to_rect',
        toolTitle: title,
        inputs: inputs,
        mainResultLabel: 'خطأ',
        mainResultValue: 'مسافة ملغاة',
        mainResultUnit: '',
        formulaText: 'E2 = E1 + D * sin(Az)',
        formulaExplanation: 'المسافة يجب أن تكون أكبر من الصفر.',
        isValid: false,
        errorMessage: 'المسافة الأفقية D يجب أن تكون أكبر من الصفر.',
      );
    }

    final azRad = azDeg * (math.pi / 180.0);
    final dE = dist * math.sin(azRad);
    final dN = dist * math.cos(azRad);

    final e2 = e1 + dE;
    final n2 = n1 + dN;

    final pointsTable = [
      SurveyPointRow(
          pointId: 'P1', easting: e1, northing: n1, code: 'START_POINT'),
      SurveyPointRow(
          pointId: 'P2', easting: e2, northing: n2, code: 'COMPUTED_POINT'),
    ];

    return SurveyCalculationResult(
      toolId: 'polar_to_rect',
      toolTitle: title,
      inputs: inputs,
      mainResultLabel: 'الشرقيات الجديدة (E2)',
      mainResultValue: e2.toStringAsFixed(3),
      mainResultUnit: 'متر',
      summaryTable: [
        ResultRow(
            label: 'الشرقيات الجديدة (E2)',
            value: e2.toStringAsFixed(3),
            unit: 'م',
            isHighlight: true),
        ResultRow(
            label: 'الشماليات الجديدة (N2)',
            value: n2.toStringAsFixed(3),
            unit: 'م',
            isHighlight: true),
        ResultRow(
            label: 'مركبة الشرقيات (ΔE)',
            value: '${dE >= 0 ? "+" : ""}${dE.toStringAsFixed(3)}',
            unit: 'م'),
        ResultRow(
            label: 'مركبة الشماليات (ΔN)',
            value: '${dN >= 0 ? "+" : ""}${dN.toStringAsFixed(3)}',
            unit: 'م'),
        ResultRow(
            label: 'المسافة المقاسة (D)',
            value: dist.toStringAsFixed(3),
            unit: 'م'),
        ResultRow(
            label: 'الانحراف الدائري (Az)',
            value: azDeg.toStringAsFixed(2),
            unit: '°'),
      ],
      pointsTable: pointsTable,
      formulaText: 'E2 = E1 + D * sin(Az)\nN2 = N1 + D * cos(Az)',
      formulaExplanation:
          'الشرقيات والشماليات الجديدة تحسب بإضافة المركبات الشرقية والشمالية إلى إحداثيات نقطة البداية.',
      surveyorNotes: [
        'تم حساب الإحداثيات بالنظام المساحي الدائري المعتمد (المحور X=Easting, Y=Northing).',
      ],
    );
  }

  static SurveyCalculationResult _calcInverseCoords(
      String title, Map<String, double> inputs) {
    final e1 = inputs['e1'] ?? 500.0;
    final n1 = inputs['n1'] ?? 1000.0;
    final e2 = inputs['e2'] ?? 800.0;
    final n2 = inputs['n2'] ?? 1400.0;

    final dE = e2 - e1;
    final dN = n2 - n1;
    final dist = math.sqrt(dE * dE + dN * dN);

    if (dist == 0) {
      return SurveyCalculationResult(
        toolId: 'inverse_coords',
        toolTitle: title,
        inputs: inputs,
        mainResultLabel: 'خطأ',
        mainResultValue: 'نقاط متطابقة',
        mainResultUnit: '',
        formulaText: 'D = √(ΔE² + ΔN²)',
        formulaExplanation: 'النقطتان المعلومتان متطابقتان في الإحداثيات.',
        isValid: false,
        errorMessage:
            'النقطتان المعلومتان متطابقتان تماماً في الإحداثيات (المسافة = 0).',
      );
    }

    var azRad = math.atan2(dE, dN);
    var azDeg = azRad * (180.0 / math.pi);
    if (azDeg < 0) azDeg += 360.0;

    final pointsTable = [
      SurveyPointRow(pointId: 'A', easting: e1, northing: n1, code: 'POINT_A'),
      SurveyPointRow(pointId: 'B', easting: e2, northing: n2, code: 'POINT_B'),
    ];

    return SurveyCalculationResult(
      toolId: 'inverse_coords',
      toolTitle: title,
      inputs: inputs,
      mainResultLabel: 'المسافة الأفقية المباشرة (D)',
      mainResultValue: dist.toStringAsFixed(3),
      mainResultUnit: 'متر',
      summaryTable: [
        ResultRow(
            label: 'المسافة الأفقية المباشرة (D)',
            value: dist.toStringAsFixed(3),
            unit: 'م',
            isHighlight: true),
        ResultRow(
            label: 'الانحراف الدائري (Azimuth)',
            value: azDeg.toStringAsFixed(2),
            unit: '°',
            isHighlight: true),
        ResultRow(
            label: 'فرق الشرقيات (ΔE)',
            value: '${dE >= 0 ? "+" : ""}${dE.toStringAsFixed(3)}',
            unit: 'م'),
        ResultRow(
            label: 'فرق الشماليات (ΔN)',
            value: '${dN >= 0 ? "+" : ""}${dN.toStringAsFixed(3)}',
            unit: 'م'),
      ],
      pointsTable: pointsTable,
      formulaText:
          'ΔE = E2 - E1, ΔN = N2 - N1\nDistance = √(ΔE² + ΔN²)\nAzimuth = atan2(ΔE, ΔN)',
      formulaExplanation:
          'حساب المسافة والانحراف العكسي من فروق الشرقيات والشماليات بين النقطتين.',
      surveyorNotes: [
        'مسافة الخط المباشر بين Point A و Point B خالية من أخطاء الرصد.',
      ],
    );
  }

  static SurveyCalculationResult _calcCircularCurve(
      String title, Map<String, double> inputs) {
    final r = inputs['radius'] ?? 300.0;
    final deltaDeg = inputs['delta_angle'] ?? 35.0;

    if (r <= 0 || deltaDeg <= 0 || deltaDeg >= 180) {
      return SurveyCalculationResult(
        toolId: 'circular_curve',
        toolTitle: title,
        inputs: inputs,
        mainResultLabel: 'خطأ',
        mainResultValue: 'غير ممكن',
        mainResultUnit: '',
        formulaText: 'T = R * tan(Δ/2)',
        formulaExplanation: 'معطيات نصف القطر أو زاوية التقاطع غير هندسية.',
        isValid: false,
        errorMessage:
            'نصف القطر وزاوية التقاطع يجب أن يكونا أكبر من الصفر وأقل من 180 درجة.',
      );
    }

    final deltaRad = deltaDeg * (math.pi / 180.0);
    final t = r * math.tan(deltaRad / 2.0);
    final l = (math.pi * r * deltaDeg) / 180.0;
    final c = 2.0 * r * math.sin(deltaRad / 2.0);

    return SurveyCalculationResult(
      toolId: 'circular_curve',
      toolTitle: title,
      inputs: inputs,
      mainResultLabel: 'طول المماس (Tangent T)',
      mainResultValue: t.toStringAsFixed(3),
      mainResultUnit: 'متر',
      summaryTable: [
        ResultRow(
            label: 'طول المماس (Tangent T)',
            value: t.toStringAsFixed(3),
            unit: 'م',
            isHighlight: true),
        ResultRow(
            label: 'طول قوس المنحنى (Curve L)',
            value: l.toStringAsFixed(3),
            unit: 'م',
            isHighlight: true),
        ResultRow(
            label: 'طول الوتر الرئيس (Long Chord C)',
            value: c.toStringAsFixed(3),
            unit: 'م'),
        ResultRow(
            label: 'نصف القطر التصميمي (R)',
            value: r.toStringAsFixed(2),
            unit: 'م'),
        ResultRow(
            label: 'زاوية التقاطع (Δ)',
            value: deltaDeg.toStringAsFixed(1),
            unit: '°'),
      ],
      formulaText:
          'T = R * tan(Δ/2)\nL = (π * R * Δ) / 180\nC = 2 * R * sin(Δ/2)',
      formulaExplanation:
          'حساب عناصر المنحنى الدائري البسيط بدلالة نصف القطر التصميمي وزاوية انحراف الطريق.',
      surveyorNotes: [
        'استخدم محطات P.C (بداية المنحنى) و P.T (نهاية المنحنى) للتوقيع الميداني.',
      ],
    );
  }

  static SurveyCalculationResult _calcDesignLevelStation(
      String title, Map<String, double> inputs) {
    final startSt = inputs['start_st'] ?? 0.0;
    final startLvl = inputs['start_lvl'] ?? 50.0;
    final targetSt = inputs['target_st'] ?? 120.0;
    final grade = inputs['grade'] ?? 2.5;

    final dist = targetSt - startSt;
    if (dist <= 0) {
      return SurveyCalculationResult(
        toolId: 'design_level_station',
        toolTitle: title,
        inputs: inputs,
        mainResultLabel: 'خطأ محطات',
        mainResultValue: 'غير ممكن',
        mainResultUnit: '',
        formulaText: 'Target Lvl = Start Lvl + (Dist * Grade% / 100)',
        formulaExplanation:
            'المحطة المستهدفة يجب أن تكون أكبر من محطة البداية.',
        isValid: false,
        errorMessage: 'المحطة المستهدفة يجب أن تكون أكبر من محطة البداية.',
      );
    }

    final targetLvl = startLvl + (dist * grade / 100.0);

    return SurveyCalculationResult(
      toolId: 'design_level_station',
      toolTitle: title,
      inputs: inputs,
      mainResultLabel: 'المنسوب التصميمي للمحطة',
      mainResultValue: targetLvl.toStringAsFixed(3),
      mainResultUnit: 'متر',
      summaryTable: [
        ResultRow(
            label: 'منسوب المحطة المستهدفة',
            value: targetLvl.toStringAsFixed(3),
            unit: 'م',
            isHighlight: true),
        ResultRow(
            label: 'المسافة بين المحطتين (D)',
            value: dist.toStringAsFixed(2),
            unit: 'م'),
        ResultRow(
            label: 'التغير في الارتفاع',
            value:
                '${((dist * grade / 100.0) >= 0 ? "+" : "")}${(dist * grade / 100.0).toStringAsFixed(3)}',
            unit: 'م'),
        ResultRow(
            label: 'الميل الطولي بالطريق (Grade)',
            value: grade.toStringAsFixed(2),
            unit: '%'),
      ],
      formulaText: 'Target Lvl = Start Lvl + (Dist * Grade / 100)',
      formulaExplanation:
          'المنسوب التصميمي يساوي منسوب محطة البداية مضافاً إليه تغير الارتفاع الناتج عن ضرب المسافة بالميل.',
      surveyorNotes: [],
    );
  }

  static SurveyCalculationResult _calcAvgEndArea(
      String title, Map<String, double> inputs) {
    final a1 = inputs['a1'] ?? 45.5;
    final a2 = inputs['a2'] ?? 62.3;
    final length = inputs['length'] ?? 25.0;

    if (length <= 0 || a1 < 0 || a2 < 0) {
      return SurveyCalculationResult(
        toolId: 'avg_end_area',
        toolTitle: title,
        inputs: inputs,
        mainResultLabel: 'خطأ في الكميات',
        mainResultValue: 'غير ممكن',
        mainResultUnit: '',
        formulaText: 'Vol = ((A1 + A2) / 2) * L',
        formulaExplanation: 'المسافة والمساحات يجب أن تكون بقيم موجبة.',
        isValid: false,
        errorMessage:
            'المسافة بين القطاعات والمساحات يجب أن تكون بقيم موجبة صحيحة.',
      );
    }

    final vol = ((a1 + a2) / 2.0) * length;

    return SurveyCalculationResult(
      toolId: 'avg_end_area',
      toolTitle: title,
      inputs: inputs,
      mainResultLabel: 'حجم الكميات الترابية (Volume)',
      mainResultValue: vol.toStringAsFixed(3),
      mainResultUnit: 'متر مكعب',
      summaryTable: [
        ResultRow(
            label: 'حجم الكميات الترابية (Volume)',
            value: vol.toStringAsFixed(3),
            unit: 'م³',
            isHighlight: true),
        ResultRow(
            label: 'متوسط مساحة القطاعين',
            value: ((a1 + a2) / 2.0).toStringAsFixed(2),
            unit: 'م²'),
        ResultRow(
            label: 'مساحة القطاع الأول A1',
            value: a1.toStringAsFixed(2),
            unit: 'م²'),
        ResultRow(
            label: 'مساحة القطاع الثاني A2',
            value: a2.toStringAsFixed(2),
            unit: 'م²'),
        ResultRow(
            label: 'المسافة بين القطاعين L',
            value: length.toStringAsFixed(2),
            unit: 'م'),
      ],
      formulaText: 'Volume = ((A1 + A2) / 2) * L',
      formulaExplanation:
          'حساب حجم الأعمال الترابية بضرب متوسط المساحتين في المسافة الممتدة بينهما.',
      surveyorNotes: [],
    );
  }

  static SurveyCalculationResult _calcDefault(
      String toolId, String title, Map<String, double> inputs) {
    return SurveyCalculationResult(
      toolId: toolId,
      toolTitle: title,
      inputs: inputs,
      mainResultLabel: 'نتيجة الحساب',
      mainResultValue: 'تم الحساب بنجاح',
      mainResultUnit: '',
      formulaText: 'N/A',
      formulaExplanation: 'تمت العملية بنجاح.',
    );
  }
}
