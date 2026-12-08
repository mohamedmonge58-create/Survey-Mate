import 'dart:math' as math;
import '../../theme/app_colors.dart';
import '../models/diagram_data.dart';

class DiagramBuilder {
  static DiagramData buildDiagram({
    required String toolId,
    required Map<String, double> inputs,
    Map<String, String> results = const {},
  }) {
    switch (toolId) {
      case 'level_hi':
        return _buildLevelHIDiagram(inputs);
      case 'level_diff':
        return _buildLevelDiffDiagram(inputs);
      case 'slope_to_horiz':
        return _buildSlopeToHorizDiagram(inputs);
      case 'azimuth_bearing':
        return _buildAzimuthBearingDiagram(inputs);
      case 'triangle_area':
        return _buildTriangleAreaDiagram(inputs);
      case 'circle_segment':
        return _buildCircleSegmentDiagram(inputs);
      case 'polar_to_rect':
        return _buildPolarToRectDiagram(inputs);
      case 'inverse_coords':
        return _buildInverseCoordsDiagram(inputs);
      case 'circular_curve':
        return _buildCircularCurveDiagram(inputs);
      case 'design_level_station':
        return _buildDesignLevelStationDiagram(inputs);
      case 'avg_end_area':
        return _buildAvgEndAreaDiagram(inputs);
      default:
        return _buildDefaultDiagram();
    }
  }

  static DiagramData _buildLevelHIDiagram(Map<String, double> inputs) {
    final bm = inputs['bm'] ?? 100.0;
    final bs = inputs['bs'] ?? 1.45;
    final fs = inputs['fs'] ?? 0.85;

    final hi = bm + bs;
    final targetLevel = hi - fs;

    final pBM = DiagramPoint(
        id: 'bm', label: 'B.M (${bm.toStringAsFixed(2)}م)', x: 20, y: 0, z: bm);
    final pTarget = DiagramPoint(
        id: 'target',
        label: 'الهدف (${targetLevel.toStringAsFixed(2)}م)',
        x: 80,
        y: 0,
        z: targetLevel);
    final pInst = DiagramPoint(
        id: 'inst',
        label: 'سطح الميزان (H.I=${hi.toStringAsFixed(2)}م)',
        x: 50,
        y: 0,
        z: hi);

    final allPoints = [pBM, pTarget, pInst];

    final colLine = DiagramSegment(
      start: DiagramPoint(id: 'c1', label: '', x: 10, y: 0, z: hi),
      end: DiagramPoint(id: 'c2', label: '', x: 90, y: 0, z: hi),
      label: 'خط النظر 3D (H.I = ${hi.toStringAsFixed(2)}م)',
      color: AppColors.error,
      isDashed: true,
    );

    final staffBS = DiagramSegment(
      start: pBM,
      end: DiagramPoint(id: 'bs_top', label: '', x: 20, y: 0, z: hi),
      label: 'قامة BS = ${bs.toStringAsFixed(2)}م',
      color: AppColors.goldAccent,
      strokeWidth: 3.0,
    );

    final staffFS = DiagramSegment(
      start: pTarget,
      end: DiagramPoint(id: 'fs_top', label: '', x: 80, y: 0, z: hi),
      label: 'قامة FS = ${fs.toStringAsFixed(2)}م',
      color: AppColors.goldDark,
      strokeWidth: 3.0,
    );

    final groundLine = DiagramSegment(
      start: pBM,
      end: pTarget,
      label: 'قطاع الأرض الطبيعية',
      color: AppColors.primaryNavy,
      strokeWidth: 2.5,
    );

    final terrainPolygon = DiagramPolygon(
      vertices: [
        pBM,
        pTarget,
        DiagramPoint(id: 'g2', label: '', x: 80, y: 30, z: targetLevel - 5),
        DiagramPoint(id: 'g1', label: '', x: 20, y: 30, z: bm - 5),
      ],
      fillColor: AppColors.goldAccent.withOpacity(0.12),
      strokeColor: AppColors.primaryNavy,
      is3DFace: true,
    );

    return DiagramData(
      title: 'منسوب سطح الميزان وقراءات القامة 3D',
      points: allPoints,
      segments: [groundLine, colLine, staffBS, staffFS],
      polygons: [terrainPolygon],
      bounds: DiagramBounds.fromPoints(allPoints),
      isScaleAccurate: true,
      supports3D: true,
    );
  }

  static DiagramData _buildLevelDiffDiagram(Map<String, double> inputs) {
    // Diagram disabled for level_diff tool per requirements
    return const DiagramData(
      title: 'حساب المناسيب ونسبة الميل',
      bounds: DiagramBounds(
          minX: 0, maxX: 100, minY: 0, maxY: 100, minZ: 0, maxZ: 50),
      isScaleAccurate: false,
      supports3D: false,
    );
  }

  static DiagramData _buildSlopeToHorizDiagram(Map<String, double> inputs) {
    final s = inputs['slope_dist'] ?? 120.45;
    final alphaDeg = inputs['zenith_angle'] ?? 12.5;

    if (s <= 0) {
      return DiagramData.invalid('المسافة المائلة للأفقية',
          'المسافة المائلة يجب أن تكون أكبر من الصفر');
    }

    final alphaRad = alphaDeg * (math.pi / 180.0);
    final h = s * math.cos(alphaRad);
    final deltaV = s * math.sin(alphaRad);

    const pA = DiagramPoint(id: 'A', label: 'A', x: 0, y: 0, z: 0);
    final pB = DiagramPoint(id: 'B', label: 'B', x: h, y: 0, z: deltaV);
    final pC = DiagramPoint(id: 'C', label: 'C', x: h, y: 0, z: 0);

    final slopeSeg = DiagramSegment(
        start: pA,
        end: pB,
        label: 'S = ${s.toStringAsFixed(2)}م',
        color: AppColors.goldAccent,
        strokeWidth: 3.0);
    final horizSeg = DiagramSegment(
        start: pA,
        end: pC,
        label: 'H = ${h.toStringAsFixed(2)}م',
        color: AppColors.primaryNavy,
        strokeWidth: 2.5);
    final vertSeg = DiagramSegment(
        start: pC,
        end: pB,
        label: 'ΔV = ${deltaV.toStringAsFixed(2)}م',
        color: AppColors.error,
        isDashed: true);

    final wedgePolygon = DiagramPolygon(
      vertices: [
        pA,
        pB,
        pC,
      ],
      fillColor: AppColors.goldAccent.withOpacity(0.15),
      strokeColor: AppColors.goldDark,
      is3DFace: true,
    );

    final arc = DiagramArc(
      vertex: pA,
      startAngleRad: 0,
      sweepAngleRad: alphaRad,
      radius: h * 0.25,
      label: 'α = ${alphaDeg.toStringAsFixed(1)}°',
      color: AppColors.goldDark,
    );

    final points = [pA, pB, pC];

    return DiagramData(
      title: 'مجسم المسافة المائلة والمسقط الأفقي 3D',
      points: points,
      segments: [slopeSeg, horizSeg, vertSeg],
      arcs: [arc],
      polygons: [wedgePolygon],
      bounds: DiagramBounds.fromPoints(points),
      isScaleAccurate: true,
      supports3D: true,
    );
  }

  static DiagramData _buildAzimuthBearingDiagram(Map<String, double> inputs) {
    final azDeg = (inputs['azimuth_val'] ?? 135.5) % 360.0;
    final azRad = azDeg * (math.pi / 180.0);

    const pOrigin = DiagramPoint(id: 'O', label: 'O (0,0)', x: 0, y: 0, z: 0);
    const length = 100.0;

    final pVector = DiagramPoint(
      id: 'P',
      label: 'P (Az = ${azDeg.toStringAsFixed(1)}°)',
      x: length * math.sin(azRad),
      y: length * math.cos(azRad),
      z: 20.0,
    );

    final vectorSeg = DiagramSegment(
      start: pOrigin,
      end: pVector,
      label: 'Az = ${azDeg.toStringAsFixed(1)}°',
      color: AppColors.goldAccent,
      strokeWidth: 3.5,
    );

    const northSeg = DiagramSegment(
        start: pOrigin,
        end: DiagramPoint(id: 'N', label: 'الشمال N', x: 0, y: 120, z: 0),
        label: 'N',
        color: AppColors.primaryNavy,
        isDashed: true);
    const southSeg = DiagramSegment(
        start: pOrigin,
        end: DiagramPoint(id: 'S', label: 'الجنوب S', x: 0, y: -120, z: 0),
        label: 'S',
        color: AppColors.secondaryText,
        isDashed: true);
    const eastSeg = DiagramSegment(
        start: pOrigin,
        end: DiagramPoint(id: 'E', label: 'الشرق E', x: 120, y: 0, z: 0),
        label: 'E',
        color: AppColors.primaryNavy,
        isDashed: true);
    const westSeg = DiagramSegment(
        start: pOrigin,
        end: DiagramPoint(id: 'W', label: 'الغرب W', x: -120, y: 0, z: 0),
        label: 'W',
        color: AppColors.secondaryText,
        isDashed: true);

    final points = [
      pOrigin,
      pVector,
      const DiagramPoint(id: 'N', label: 'N', x: 0, y: 120, z: 0),
      const DiagramPoint(id: 'S', label: 'S', x: 0, y: -120, z: 0),
      const DiagramPoint(id: 'E', label: 'E', x: 120, y: 0, z: 0),
      const DiagramPoint(id: 'W', label: 'W', x: -120, y: 0, z: 0)
    ];

    return DiagramData(
      title: 'الاتجاه السمتي والأرباع الجغرافية 3D',
      points: [pOrigin, pVector],
      segments: [northSeg, southSeg, eastSeg, westSeg, vectorSeg],
      bounds: DiagramBounds.fromPoints(points),
      isScaleAccurate: true,
      supports3D: true,
    );
  }

  static DiagramData _buildTriangleAreaDiagram(Map<String, double> inputs) {
    final a = inputs['side_a'] ?? 30.0;
    final b = inputs['side_b'] ?? 40.0;
    final c = inputs['side_c'] ?? 50.0;

    if (a <= 0 || b <= 0 || c <= 0 || a + b <= c || a + c <= b || b + c <= a) {
      return DiagramData.invalid('مساحة المثلث',
          'أطوال أضلاع المثلث يجب أن تكون أكبر من الصفر وتلبي المتباينة');
    }

    final cosA = (b * b + c * c - a * a) / (2.0 * b * c);
    final sinA = math.sqrt(math.max(0, 1.0 - cosA * cosA));

    final xC = b * cosA;
    final yC = b * sinA;

    const pA = DiagramPoint(id: 'A', label: 'A', x: 0, y: 0, z: 0);
    final pB = DiagramPoint(id: 'B', label: 'B', x: c, y: 0, z: 0);
    final pC = DiagramPoint(id: 'C', label: 'C', x: xC, y: yC, z: 15.0);

    final segAB = DiagramSegment(
        start: pA,
        end: pB,
        label: 'c = ${c.toStringAsFixed(1)}م',
        color: AppColors.primaryNavy,
        strokeWidth: 2.5);
    final segAC = DiagramSegment(
        start: pA,
        end: pC,
        label: 'b = ${b.toStringAsFixed(1)}م',
        color: AppColors.goldDark,
        strokeWidth: 2.5);
    final segBC = DiagramSegment(
        start: pB,
        end: pC,
        label: 'a = ${a.toStringAsFixed(1)}م',
        color: AppColors.goldAccent,
        strokeWidth: 2.5);

    final stemC = DiagramSegment(
      start: DiagramPoint(id: 'c_base', label: '', x: xC, y: yC, z: 0),
      end: pC,
      label: 'Z = 15.0م',
      color: AppColors.goldDark,
      isDashed: true,
    );

    final polygon3D = DiagramPolygon(
      vertices: [pA, pB, pC],
      fillColor: AppColors.goldAccent.withOpacity(0.25),
      strokeColor: AppColors.primaryNavy,
      is3DFace: true,
    );

    final points = [pA, pB, pC];

    return DiagramData(
      title: 'مجسم الأرض والأضلاع الثلاثية 3D',
      points: points,
      segments: [segAB, segAC, segBC, stemC],
      polygons: [polygon3D],
      bounds: DiagramBounds.fromPoints(points),
      isScaleAccurate: true,
      supports3D: true,
    );
  }

  static DiagramData _buildCircleSegmentDiagram(Map<String, double> inputs) {
    final r = inputs['radius'] ?? 25.0;
    final thetaDeg = inputs['central_angle'] ?? 60.0;

    if (r <= 0 || thetaDeg <= 0 || thetaDeg >= 360) {
      return DiagramData.invalid('القطاع والقطعة الدائرية',
          'نصف القطر والزاوية يجب أن يكونا بقيم موجبة صحيحة');
    }

    final thetaRad = thetaDeg * (math.pi / 180.0);
    const pCenter =
        DiagramPoint(id: 'O', label: 'O (المركز)', x: 0, y: 0, z: 0);

    final p1 = DiagramPoint(
        id: 'P1',
        label: 'P1',
        x: r * math.cos(-thetaRad / 2),
        y: r * math.sin(-thetaRad / 2),
        z: 0);
    final p2 = DiagramPoint(
        id: 'P2',
        label: 'P2',
        x: r * math.cos(thetaRad / 2),
        y: r * math.sin(thetaRad / 2),
        z: 0);

    final r1Seg = DiagramSegment(
        start: pCenter,
        end: p1,
        label: 'R = ${r.toStringAsFixed(1)}م',
        color: AppColors.primaryNavy);
    final r2Seg = DiagramSegment(
        start: pCenter,
        end: p2,
        label: 'R = ${r.toStringAsFixed(1)}م',
        color: AppColors.primaryNavy);
    final chordSeg = DiagramSegment(
        start: p1,
        end: p2,
        label: 'الوتر C',
        color: AppColors.goldAccent,
        isDashed: true);

    final arc = DiagramArc(
      vertex: pCenter,
      startAngleRad: -thetaRad / 2,
      sweepAngleRad: thetaRad,
      radius: r,
      label: 'θ = ${thetaDeg.toStringAsFixed(0)}°',
      color: AppColors.goldDark,
    );

    final points = [pCenter, p1, p2];

    return DiagramData(
      title: 'القطاع والقوس الدائري 3D',
      points: points,
      segments: [r1Seg, r2Seg, chordSeg],
      arcs: [arc],
      bounds: DiagramBounds.fromPoints(points),
      isScaleAccurate: true,
      supports3D: true,
    );
  }

  static DiagramData _buildPolarToRectDiagram(Map<String, double> inputs) {
    final e1 = inputs['e1'] ?? 500000.0;
    final n1 = inputs['n1'] ?? 2700000.0;
    final dist = inputs['dist'] ?? 150.25;
    final azDeg = inputs['az'] ?? 45.0;

    if (dist <= 0) {
      return DiagramData.invalid(
          'حساب الإحداثيات من الانحراف', 'المسافة يجب أن تكون أكبر من الصفر');
    }

    final azRad = azDeg * (math.pi / 180.0);
    final dE = dist * math.sin(azRad);
    final dN = dist * math.cos(azRad);

    final e2 = e1 + dE;
    final n2 = n1 + dN;

    final p1 = DiagramPoint(
        id: 'p1',
        label: 'P1 (${e1.toStringAsFixed(0)}, ${n1.toStringAsFixed(0)})',
        x: e1,
        y: n1,
        z: 10.0);
    final p2 = DiagramPoint(
        id: 'p2',
        label: 'P2 (${e2.toStringAsFixed(0)}, ${n2.toStringAsFixed(0)})',
        x: e2,
        y: n2,
        z: 25.0);

    final vectorSeg = DiagramSegment(
        start: p1,
        end: p2,
        label: 'D = ${dist.toStringAsFixed(2)}م',
        color: AppColors.goldAccent,
        strokeWidth: 3.5);

    final stem1 = DiagramSegment(
        start: DiagramPoint(id: 'b1', label: '', x: e1, y: n1, z: 0),
        end: p1,
        label: '',
        color: AppColors.secondaryText,
        isDashed: true);
    final stem2 = DiagramSegment(
        start: DiagramPoint(id: 'b2', label: '', x: e2, y: n2, z: 0),
        end: p2,
        label: '',
        color: AppColors.secondaryText,
        isDashed: true);

    final points = [p1, p2];

    return DiagramData(
      title: 'المتجه المساحي والنقاط الفضائية 3D',
      points: points,
      segments: [vectorSeg, stem1, stem2],
      bounds: DiagramBounds.fromPoints(points),
      isScaleAccurate: true,
      supports3D: true,
    );
  }

  static DiagramData _buildInverseCoordsDiagram(Map<String, double> inputs) {
    final e1 = inputs['e1'] ?? 500.0;
    final n1 = inputs['n1'] ?? 1000.0;
    final e2 = inputs['e2'] ?? 800.0;
    final n2 = inputs['n2'] ?? 1400.0;

    final dE = e2 - e1;
    final dN = n2 - n1;
    final dist = math.sqrt(dE * dE + dN * dN);

    if (dist == 0) {
      return DiagramData.invalid(
          'المسافة والانحراف بين نقطتين', 'النقطتان متطابقتان تماماً');
    }

    final p1 = DiagramPoint(
        id: 'A',
        label: 'A (${e1.toStringAsFixed(0)}, ${n1.toStringAsFixed(0)})',
        x: e1,
        y: n1,
        z: 5.0);
    final p2 = DiagramPoint(
        id: 'B',
        label: 'B (${e2.toStringAsFixed(0)}, ${n2.toStringAsFixed(0)})',
        x: e2,
        y: n2,
        z: 20.0);

    final lineAB = DiagramSegment(
        start: p1,
        end: p2,
        label: 'D = ${dist.toStringAsFixed(2)}م',
        color: AppColors.goldAccent,
        strokeWidth: 3.5);
    final stemA = DiagramSegment(
        start: DiagramPoint(id: 'ba', label: '', x: e1, y: n1, z: 0),
        end: p1,
        label: '',
        color: AppColors.secondaryText,
        isDashed: true);
    final stemB = DiagramSegment(
        start: DiagramPoint(id: 'bb', label: '', x: e2, y: n2, z: 0),
        end: p2,
        label: '',
        color: AppColors.secondaryText,
        isDashed: true);

    final points = [p1, p2];

    return DiagramData(
      title: 'المسافة والانحراف بين النقطتين الفضائيتين 3D',
      points: points,
      segments: [lineAB, stemA, stemB],
      bounds: DiagramBounds.fromPoints(points),
      isScaleAccurate: true,
      supports3D: true,
    );
  }

  static DiagramData _buildCircularCurveDiagram(Map<String, double> inputs) {
    final r = inputs['radius'] ?? 300.0;
    final deltaDeg = inputs['delta_angle'] ?? 35.0;

    if (r <= 0 || deltaDeg <= 0 || deltaDeg >= 180) {
      return DiagramData.invalid(
          'المنحنى الدائري البسيط', 'نصف القطر وزاوية التقاطع غير هندسية');
    }

    final deltaRad = deltaDeg * (math.pi / 180.0);
    final t = r * math.tan(deltaRad / 2.0);

    const pO = DiagramPoint(id: 'O', label: 'المركز O', x: 0, y: 0, z: 0);
    final pPC = DiagramPoint(
        id: 'PC',
        label: 'P.C',
        x: -r * math.sin(deltaRad / 2),
        y: r * math.cos(deltaRad / 2),
        z: 5.0);
    final pPT = DiagramPoint(
        id: 'PT',
        label: 'P.T',
        x: r * math.sin(deltaRad / 2),
        y: r * math.cos(deltaRad / 2),
        z: 5.0);
    final pPI = DiagramPoint(
        id: 'PI', label: 'P.I', x: 0, y: r / math.cos(deltaRad / 2), z: 10.0);

    final t1 = DiagramSegment(
        start: pPC,
        end: pPI,
        label: 'T = ${t.toStringAsFixed(1)}م',
        color: AppColors.goldDark);
    final t2 = DiagramSegment(
        start: pPT,
        end: pPI,
        label: 'T = ${t.toStringAsFixed(1)}م',
        color: AppColors.goldDark);

    final points = [pO, pPC, pPT, pPI];

    return DiagramData(
      title: 'عناصر المنحنى ومسار الطريق 3D',
      points: points,
      segments: [t1, t2],
      bounds: DiagramBounds.fromPoints(points),
      isScaleAccurate: true,
      supports3D: true,
    );
  }

  static DiagramData _buildDesignLevelStationDiagram(
      Map<String, double> inputs) {
    final startSt = inputs['start_st'] ?? 0.0;
    final startLvl = inputs['start_lvl'] ?? 50.0;
    final targetSt = inputs['target_st'] ?? 120.0;
    final grade = inputs['grade'] ?? 2.5;

    final dist = targetSt - startSt;
    if (dist <= 0) {
      return DiagramData.invalid('منسوب التصميم عند محطة',
          'المحطة المستهدفة يجب أن تكون أكبر من محطة البداية');
    }

    final targetLvl = startLvl + (dist * grade / 100.0);

    final pStart = DiagramPoint(
        id: 'st1',
        label:
            'Start (${startSt.toStringAsFixed(0)}, ${startLvl.toStringAsFixed(2)}م)',
        x: startSt,
        y: 0,
        z: startLvl);
    final pTarget = DiagramPoint(
        id: 'st2',
        label:
            'Target (${targetSt.toStringAsFixed(0)}, ${targetLvl.toStringAsFixed(2)}م)',
        x: targetSt,
        y: 0,
        z: targetLvl);

    final gradeLine = DiagramSegment(
      start: pStart,
      end: pTarget,
      label: 'الميل g = ${grade.toStringAsFixed(1)}%',
      color: AppColors.goldAccent,
      strokeWidth: 3.5,
    );

    final roadRibbon = DiagramPolygon(
      vertices: [
        pStart,
        pTarget,
        DiagramPoint(id: 'r2', label: '', x: targetSt, y: 15, z: targetLvl),
        DiagramPoint(id: 'r1', label: '', x: startSt, y: 15, z: startLvl),
      ],
      fillColor: AppColors.primaryNavy.withOpacity(0.2),
      strokeColor: AppColors.goldDark,
      is3DFace: true,
    );

    final points = [pStart, pTarget];

    return DiagramData(
      title: 'شريط الطريق والميل الطولي 3D',
      points: points,
      segments: [gradeLine],
      polygons: [roadRibbon],
      bounds: DiagramBounds.fromPoints(points),
      isScaleAccurate: true,
      supports3D: true,
    );
  }

  static DiagramData _buildAvgEndAreaDiagram(Map<String, double> inputs) {
    final a1 = inputs['a1'] ?? 45.5;
    final a2 = inputs['a2'] ?? 62.3;
    final length = inputs['length'] ?? 25.0;

    if (length <= 0 || a1 < 0 || a2 < 0) {
      return DiagramData.invalid('كمية الأتربة (متوسط المساحات)',
          'المسافة والمساحات يجب أن تكون بقيم موجبة');
    }

    final h1 = math.sqrt(a1);
    final h2 = math.sqrt(a2);

    final p1 = DiagramPoint(
        id: 's1',
        label: 'Sec 1 (${a1.toStringAsFixed(1)}م²)',
        x: 0,
        y: 0,
        z: h1);
    final p2 = DiagramPoint(
        id: 's2',
        label: 'Sec 2 (${a2.toStringAsFixed(1)}م²)',
        x: length,
        y: 0,
        z: h2);

    final topSeg = DiagramSegment(
        start: p1,
        end: p2,
        label: 'L = ${length.toStringAsFixed(0)}م',
        color: AppColors.goldAccent,
        strokeWidth: 3.0);

    final p1Right = DiagramPoint(id: 'p1r', label: '', x: 0, y: h1, z: h1);
    final p1Left = DiagramPoint(id: 'p1l', label: '', x: 0, y: -h1, z: h1);
    final p2Right = DiagramPoint(id: 'p2r', label: '', x: length, y: h2, z: h2);
    final p2Left = DiagramPoint(id: 'p2l', label: '', x: length, y: -h2, z: h2);

    final volumePrism = DiagramPolygon(
      vertices: [p1Left, p1Right, p2Right, p2Left],
      fillColor: AppColors.success.withOpacity(0.25),
      strokeColor: AppColors.success,
      is3DFace: true,
    );

    final points = [p1, p2, p1Right, p2Right];

    return DiagramData(
      title: 'مجسم كميات الحفر والردم الموشورية 3D',
      points: points,
      segments: [topSeg],
      polygons: [volumePrism],
      bounds: DiagramBounds.fromPoints(points),
      isScaleAccurate: true,
      supports3D: true,
    );
  }

  static DiagramData _buildDefaultDiagram() {
    return const DiagramData(
      title: 'مخطط توضيحي للمسألة المساحية',
      bounds: DiagramBounds(
          minX: 0, maxX: 100, minY: 0, maxY: 100, minZ: 0, maxZ: 50),
    );
  }
}
