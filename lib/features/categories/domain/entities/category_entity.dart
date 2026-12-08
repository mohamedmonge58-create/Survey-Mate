import 'package:flutter/material.dart';
import 'tool_entity.dart';

class CategoryEntity {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final int toolCount;
  final List<ToolEntity> tools;

  const CategoryEntity({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.toolCount,
    required this.tools,
  });

  static List<CategoryEntity> get allCategories => [
        CategoryEntity(
          id: 'leveling',
          title: 'المناسيب والميزانية',
          description:
              'حساب المناسيب وفروق الارتفاع وأعمال الميزانية الشبكية والطولية.',
          icon: Icons.height,
          toolCount: 4,
          tools: [
            ToolEntity(
              id: 'level_hi',
              categoryId: 'leveling',
              title: 'منسوب سطح الميزان (H.I)',
              description: 'حساب منسوب سطح الميزان ومناسيب النقاط الميدانية.',
              icon: Icons.unfold_more,
              diagramType: DiagramType.elevationProfile,
              formulaText: 'H.I = B.S + B.M\nLevel = H.I - F.S',
              formulaExplanation:
                  'منسوب سطح الميزان = منسوب النقطة المعلومة + القراءة الخلفية (B.S).\nمنسوب النقطة المطلوبة = منسوب سطح الميزان - القراءة الأمامية (F.S) أو المتوسطة (I.S).',
              inputs: [
                ToolInputField(
                  id: 'bm',
                  label: 'منسوب الروبير (B.M)',
                  hint: 'أدخل المنسوب المرجعي',
                  unit: 'م',
                  defaultValue: '100.000',
                ),
                ToolInputField(
                  id: 'bs',
                  label: 'القراءة الخلفية (B.S)',
                  hint: 'قراءة القامة الخلفية',
                  unit: 'م',
                  defaultValue: '1.450',
                ),
                ToolInputField(
                  id: 'fs',
                  label: 'القراءة الأمامية (F.S)',
                  hint: 'قراءة القامة الأمامية',
                  unit: 'م',
                  defaultValue: '0.850',
                ),
              ],
            ),
            ToolEntity(
              id: 'level_diff',
              categoryId: 'leveling',
              title: 'حساب المناسيب ونسبة الميل (Slope & Levels)',
              description:
                  'حساب فرق المنسوب ونسبة الميل وإنشاء جدول تنفيذي للمناسيب عند كل مسافة على الطريق.',
              icon: Icons.straighten,
              diagramType: DiagramType.none,
              formulaText:
                  'ΔH = Z_end - Z_start\nSlope% = (ΔH / Total_Dist) * 100\nZ(d) = Z_start + d * (ΔH / Total_Dist)',
              formulaExplanation:
                  'فرق المنسوب يساوي منسوب النهاية مطروحاً منه منسوب البداية. نسبة الميل تحسب كنسبة مئوية من المسافة الكلية. يتم احتساب منسوب كل محطة باستخدام المسافة التراكمية الدقيقة للحد من أخطاء التقريب.',
              inputs: [
                ToolInputField(
                  id: 'e1',
                  label: 'منسوب نقطة البداية (Start Level Z1)',
                  hint: 'أدخل منسوب البداية',
                  unit: 'م',
                  defaultValue: '10.000',
                ),
                ToolInputField(
                  id: 'e2',
                  label: 'منسوب نقطة النهاية (End Level Z2)',
                  hint: 'أدخل منسوب النهاية',
                  unit: 'م',
                  defaultValue: '9.500',
                ),
                ToolInputField(
                  id: 'dist',
                  label: 'المسافة الكلية بين النقطتين (Total Distance)',
                  hint: 'المسافة الإجمالية',
                  unit: 'م',
                  defaultValue: '15',
                ),
                ToolInputField(
                  id: 'step',
                  label: 'المسافة بين كل نقطتين (Station Interval)',
                  hint: 'أدخل الفاصل بين النقاط',
                  unit: 'م',
                  defaultValue: '5',
                ),
              ],
            ),
            ToolEntity(
              id: 'level_sheet',
              categoryId: 'leveling',
              title: 'جدول الميزانية الطولية (Profile Leveling)',
              description:
                  'جدول قراءات الميزانية الكامل واحتساب المناسيب مع تحقق الإقفال الحسابي.',
              icon: Icons.table_chart,
              diagramType: DiagramType.elevationProfile,
              formulaText:
                  'H.I = BM + BS | RL = H.I - Reading\nΣB.S - ΣF.S = Last RL - First RL',
              formulaExplanation:
                  'إدخال القراءات الخلفية والمتوسطة والأمامية لاحتساب المناسيب بواسطة سطح الميزان والتحقق من صحة الإقفال الرياضي.',
              inputs: [
                ToolInputField(
                  id: 'bm',
                  label: 'منسوب نقطة البداية (Benchmark BM1)',
                  hint: 'المنسوب المعلوم',
                  unit: 'م',
                  defaultValue: '100.000',
                ),
                ToolInputField(
                  id: 'bs',
                  label: 'القراءة الخلفية الأولى (Backsight BS1)',
                  hint: 'قراءة القامة الخلفية',
                  unit: 'م',
                  defaultValue: '1.450',
                ),
                ToolInputField(
                  id: 'is1',
                  label: 'القراءة المتوسطة الأولى (Intersight IS1)',
                  hint: 'قراءة متوسطة 1',
                  unit: 'م',
                  defaultValue: '1.200',
                ),
                ToolInputField(
                  id: 'is2',
                  label: 'القراءة المتوسطة الثانية (Intersight IS2)',
                  hint: 'قراءة متوسطة 2',
                  unit: 'م',
                  defaultValue: '0.950',
                ),
                ToolInputField(
                  id: 'fs',
                  label: 'القراءة الأمامية النهائية (Foresight FS1)',
                  hint: 'قراءة أماميّة إقفال',
                  unit: 'م',
                  defaultValue: '0.750',
                ),
              ],
              isAvailable: true,
            ),
            ToolEntity(
              id: 'slope_calc',
              categoryId: 'leveling',
              title: 'حساب منسوب بالميل (Slope Level)',
              description:
                  'حساب المنسوب التصميمي لنقطة بناءً على منسوب البداية والمسافة ونسبة الميل.',
              icon: Icons.trending_up,
              diagramType: DiagramType.none,
              formulaText:
                  'ΔZ = Distance * (Grade% / 100)\nTarget RL = Start Level + ΔZ',
              formulaExplanation:
                  'المنسوب المستهدف يساوي المنسوب الابتدائي مضافًا إليه أو مطروحًا منه حواصل ضرب المسافة في نسبة الميل.',
              inputs: [
                ToolInputField(
                  id: 'start_lvl',
                  label: 'منسوب نقطة البداية (Start Level Z1)',
                  hint: 'أدخل المنسوب الابتدائي',
                  unit: 'م',
                  defaultValue: '50.000',
                ),
                ToolInputField(
                  id: 'dist',
                  label: 'المسافة إلى النقطة (Distance D)',
                  hint: 'أدخل المسافة الممتدة',
                  unit: 'م',
                  defaultValue: '100.00',
                ),
                ToolInputField(
                  id: 'grade',
                  label: 'نسبة الميل المئوية (Grade %)',
                  hint: '+ للصعود، - للهبوط',
                  unit: '%',
                  defaultValue: '2.50',
                ),
              ],
              isAvailable: true,
            ),
          ],
        ),
        CategoryEntity(
          id: 'distances_angles',
          title: 'المسافات والزوايا',
          description:
              'حساب المسافات الأفقية والمائلة والاتجاهات وانحرافات الأضلع.',
          icon: Icons.square_foot,
          toolCount: 4,
          tools: [
            ToolEntity(
              id: 'slope_to_horiz',
              categoryId: 'distances_angles',
              title: 'المسافة المائلة للأفقية',
              description:
                  'تحويل المسافة المائلة والزاوية الرأسية إلى مسافة أفقية وفرق ارتفاع.',
              icon: Icons.architecture,
              diagramType: DiagramType.triangleGeometry,
              formulaText: 'H = S * cos(α)\nΔV = S * sin(α)',
              formulaExplanation:
                  'المسافة الأفقية H تساوي المسافة المائلة S مضروبة في جيب تمام زاوية الارتفاع α.\nفرق الارتفاع الرأسي ΔV يساوي المسافة المائلة مضروبة في جيب الزاوية α.',
              inputs: [
                ToolInputField(
                  id: 'slope_dist',
                  label: 'المسافة المائلة (S)',
                  hint: 'المسافة المقاسة في الطبيعة',
                  unit: 'م',
                  defaultValue: '120.45',
                ),
                ToolInputField(
                  id: 'zenith_angle',
                  label: 'الزاوية الرأسية / السمتية (α)',
                  hint: 'زاوية الارتفاع أو الانخفاض',
                  unit: '°',
                  defaultValue: '12.5',
                ),
              ],
            ),
            ToolEntity(
              id: 'azimuth_bearing',
              categoryId: 'distances_angles',
              title: 'الانحراف الدائري والربعي',
              description:
                  'التحويل بين الانحراف الدائري (Azimuth) والربعي (Bearing).',
              icon: Icons.explore,
              diagramType: DiagramType.traverseGrid,
              formulaText:
                  'NE: Az = Brg\nSE: Az = 180° - Brg\nSW: Az = 180° + Brg\nNW: Az = 360° - Brg',
              formulaExplanation:
                  'يتم تحديد الانحراف الدائري بناءً على الربع الجغرافي الذي يقع فيه الضلع (شمال شرق، جنوب شرق، جنوب غرب، شمال غرب).',
              inputs: [
                ToolInputField(
                  id: 'azimuth_val',
                  label: 'الانحراف الدائري (Azimuth)',
                  hint: 'من 0 إلى 360 درجة',
                  unit: '°',
                  defaultValue: '135.5',
                ),
              ],
            ),
            const ToolEntity(
              id: 'angle_from_coords',
              categoryId: 'distances_angles',
              title: 'حساب الزاوية من الإحداثيات',
              description:
                  'حساب الزاوية الأفقية المحصورة بين 3 نقاط معلومة الإحداثيات.',
              icon: Icons.change_history,
              diagramType: DiagramType.triangleGeometry,
              formulaText: 'Angle = Az2 - Az1',
              formulaExplanation:
                  'الزاوية الأفقية المحصورة تساوي الفرق بين انحراف الضلع الثاني وانحراف الضلع الأول.',
              inputs: [],
              isAvailable: false,
            ),
            const ToolEntity(
              id: 'angle_unit_converter',
              categoryId: 'distances_angles',
              title: 'تحويل وحدات الزوايا',
              description: 'التحويل بين الدرجات والستيني والجراد والراديان.',
              icon: Icons.transform,
              diagramType: DiagramType.none,
              formulaText: '180° = 200 Grad = π Rad',
              formulaExplanation:
                  'تحويل درجات دائرية إلى جراد أو راديان باستخدام المعاملات المساحية المعتمدة.',
              inputs: [],
              isAvailable: false,
            ),
          ],
        ),
        CategoryEntity(
          id: 'geometry',
          title: 'الأشكال الهندسية',
          description:
              'حساب المساحات والأطوال والكميات المطلوبة للصعود للمضلعات والدوائر.',
          icon: Icons.category,
          toolCount: 5,
          tools: [
            ToolEntity(
              id: 'triangle_area',
              categoryId: 'geometry',
              title: 'مساحة المثلث والكمية المطلوبة للصعود',
              description:
                  'حساب مساحة ومحيط المثلث والكمية التكعيبية المطلوبة للصعود بالارتفاع المحدد.',
              icon: Icons.change_history,
              diagramType: DiagramType.triangleGeometry,
              formulaText:
                  's = (a + b + c) / 2 | Area = √(s * (s-a) * (s-b) * (s-c))\nVolume = Area * Height',
              formulaExplanation:
                  'حساب مساحة قاعدة المثلث بصيغة هيرون، ثم احتساب الكمية التكعيبية المطلوبة للصعود بالارتفاع H.',
              inputs: [
                ToolInputField(
                  id: 'side_a',
                  label: 'الضلع الأول (a)',
                  hint: 'طول الضلع a',
                  unit: 'م',
                  defaultValue: '30.00',
                ),
                ToolInputField(
                  id: 'side_b',
                  label: 'الضلع الثاني (b)',
                  hint: 'طول الضلع b',
                  unit: 'م',
                  defaultValue: '40.00',
                ),
                ToolInputField(
                  id: 'side_c',
                  label: 'الضلع الثالث (c)',
                  hint: 'طول الضلع c',
                  unit: 'م',
                  defaultValue: '50.00',
                ),
                ToolInputField(
                  id: 'rise_height',
                  label: 'الارتفاع المطلوب للصعود (Rise Height H)',
                  hint: 'أدخل ارتفاع الصعود',
                  unit: 'م',
                  defaultValue: '3.00',
                ),
              ],
            ),
            ToolEntity(
              id: 'circle_segment',
              categoryId: 'geometry',
              title: 'مساحة الدائرة والكمية المطلوبة للصعود',
              description:
                  'حساب مساحة الدائرة والكمية التكعيبية والمساحات الإنشائية المطلوبة للصعود بالارتفاع المحدد.',
              icon: Icons.pie_chart_outline,
              diagramType: DiagramType.triangleGeometry,
              formulaText: 'Area = π * R²\nVolume = Area * Height = π * R² * H',
              formulaExplanation:
                  'حساب مساحة قاعدة الدائرة بدلالة نصف القطر R، ثم احتساب الحجم والتكعيب التكعيبي الميداني المطلوب للصعود بالارتفاع H.',
              inputs: [
                ToolInputField(
                  id: 'radius',
                  label: 'نصف قطر الدائرة (Radius R)',
                  hint: 'أدخل نصف القطر',
                  unit: 'م',
                  defaultValue: '5.00',
                ),
                ToolInputField(
                  id: 'rise_height',
                  label: 'الارتفاع المطلوب للصعود (Rise Height H)',
                  hint: 'أدخل ارتفاع الصعود',
                  unit: 'م',
                  defaultValue: '3.00',
                ),
              ],
            ),
            ToolEntity(
              id: 'polygon_area',
              categoryId: 'geometry',
              title: 'مساحة الشكل الرباعي والكمية المطلوبة للصعود',
              description:
                  'حساب مساحة ومحيط الشكل الرباعي والكمية التكعيبية المطلوبة للصعود بالارتفاع.',
              icon: Icons.crop_square,
              diagramType: DiagramType.triangleGeometry,
              formulaText: 'Area = Length * Width\nVolume = Area * Height',
              formulaExplanation:
                  'حساب مساحة الشكل الرباعي بضرب الطول في العرض، واحتساب التكعيب بضرب المساحة في الارتفاع H.',
              inputs: [
                ToolInputField(
                  id: 'length',
                  label: 'طول الشكل الرباعي (Length L)',
                  hint: 'أدخل الطول الأفقـي',
                  unit: 'م',
                  defaultValue: '20.00',
                ),
                ToolInputField(
                  id: 'width',
                  label: 'عرض الشكل الرباعي (Width W)',
                  hint: 'أدخل العـرض الأفقـي',
                  unit: 'م',
                  defaultValue: '15.00',
                ),
                ToolInputField(
                  id: 'rise_height',
                  label: 'الارتفاع المطلوب للصعود (Rise Height H)',
                  hint: 'أدخل ارتفاع الصعود',
                  unit: 'م',
                  defaultValue: '3.00',
                ),
              ],
              isAvailable: true,
            ),
            ToolEntity(
              id: 'regular_polygon',
              categoryId: 'geometry',
              title: 'المضلع المنتظم والكمية المطلوبة للصعود',
              description:
                  'حساب مساحة المضلع المنتظم والكمية التكعيبية المطلوبة للصعود.',
              icon: Icons.polyline,
              diagramType: DiagramType.triangleGeometry,
              formulaText:
                  'Area = (n * s²) / (4 * tan(π/n))\nVolume = Area * Height',
              formulaExplanation:
                  'n عدد الأضلاع، s طول الضلع، واحتساب الحجم بضرب مساحة المضلع المنتظم في الارتفاع H.',
              inputs: [
                ToolInputField(
                  id: 'sides_count',
                  label: 'عدد أضلاع المضلع (Number of Sides n)',
                  hint: 'عدد الأضلاع (مثال: 6 للمسدس)',
                  unit: 'ضلع',
                  defaultValue: '6',
                ),
                ToolInputField(
                  id: 'side_length',
                  label: 'طول الضلع الواحد (Side Length s)',
                  hint: 'أدخل طول الضلع',
                  unit: 'م',
                  defaultValue: '10.00',
                ),
                ToolInputField(
                  id: 'rise_height',
                  label: 'الارتفاع المطلوب للصعود (Rise Height H)',
                  hint: 'أدخل ارتفاع الصعود',
                  unit: 'م',
                  defaultValue: '3.00',
                ),
              ],
              isAvailable: true,
            ),
            ToolEntity(
              id: 'irregular_polygon',
              categoryId: 'geometry',
              title: 'المضلع غير المنتظم والكمية المطلوبة',
              description:
                  'حساب مساحة المضلع غير المنتظم وتحديد التكعيب التكعيبي المطلوب للصعود.',
              icon: Icons.format_shapes_rounded,
              diagramType: DiagramType.triangleGeometry,
              formulaText:
                  'Area = Avg Length * Avg Width\nVolume = Area * Height',
              formulaExplanation:
                  'حساب المساحة الإجمالية للمضلع غير المنتظم بضرب متوسط الطول في العرض والتكعيب بالارتفاع H.',
              inputs: [
                ToolInputField(
                  id: 'avg_length',
                  label: 'متوسط الطول الإجمالي (Avg Length L)',
                  hint: 'متوسط الطول الميداني',
                  unit: 'م',
                  defaultValue: '25.00',
                ),
                ToolInputField(
                  id: 'avg_width',
                  label: 'متوسط العرض الإجمالي (Avg Width W)',
                  hint: 'متوسط العرض الميداني',
                  unit: 'م',
                  defaultValue: '18.00',
                ),
                ToolInputField(
                  id: 'rise_height',
                  label: 'الارتفاع المطلوب للصعود (Rise Height H)',
                  hint: 'أدخل ارتفاع الصعود',
                  unit: 'م',
                  defaultValue: '3.00',
                ),
              ],
              isAvailable: true,
            ),
          ],
        ),
        CategoryEntity(
          id: 'traverse',
          title: 'الإحداثيات والترافيرس',
          description:
              'حساب الإحداثيات والمسافات وإقفال وتصحيح الترافيرس المساحي.',
          icon: Icons.grid_on,
          toolCount: 4,
          tools: [
            ToolEntity(
              id: 'polar_to_rect',
              categoryId: 'traverse',
              title: 'حساب الإحداثيات من الانحراف',
              description:
                  'حساب إحداثيات نقطة جديدة بدلالة نقطة معلومة والمسافة والانحراف (Forward Problem).',
              icon: Icons.add_location_alt,
              diagramType: DiagramType.traverseGrid,
              formulaText: 'E2 = E1 + Dist * sin(Az)\nN2 = N1 + Dist * cos(Az)',
              formulaExplanation:
                  'الشرقيات الناتجة E2 تساوي الشرقيات الحالية E1 مضافًا إليها المركبة الشرقية (ΔE).\nالشماليات الناتجة N2 تساوي الشماليات الحالية N1 مضافًا إليها المركبة الشمالية (ΔN).',
              inputs: [
                ToolInputField(
                  id: 'e1',
                  label: 'شرقيات النقطة المعلومة (E1)',
                  hint: 'Easting',
                  unit: 'م',
                  defaultValue: '500000.00',
                ),
                ToolInputField(
                  id: 'n1',
                  label: 'شماليات النقطة المعلومة (N1)',
                  hint: 'Northing',
                  unit: 'م',
                  defaultValue: '2700000.00',
                ),
                ToolInputField(
                  id: 'dist',
                  label: 'المسافة (D)',
                  hint: 'المسافة الأفقية للضلع',
                  unit: 'م',
                  defaultValue: '150.25',
                ),
                ToolInputField(
                  id: 'az',
                  label: 'الانحراف الدائري (Az)',
                  hint: 'انحراف الضلع بالدرجات',
                  unit: '°',
                  defaultValue: '45.0',
                ),
              ],
            ),
            ToolEntity(
              id: 'inverse_coords',
              categoryId: 'traverse',
              title: 'المسافة والانحراف بين نقطتين',
              description:
                  'حساب المسافة والانحراف الدائري والربعي بين نقطتين معلومتي الإحداثيات (Inverse Problem).',
              icon: Icons.navigation,
              diagramType: DiagramType.traverseGrid,
              formulaText:
                  'ΔE = E2 - E1, ΔN = N2 - N1\nDistance = √(ΔE² + ΔN²)\nAzimuth = atan2(ΔE, ΔN)',
              formulaExplanation:
                  'حساب الفرق بين الشرقيات والشماليات واستخراج المسافة الأفقية المباشرة والانحراف الجغرافي الدقيق.',
              inputs: [
                ToolInputField(
                  id: 'e1',
                  label: 'شرقيات النقطة A (E1)',
                  hint: 'Easting A',
                  unit: 'م',
                  defaultValue: '500.00',
                ),
                ToolInputField(
                  id: 'n1',
                  label: 'شماليات النقطة A (N1)',
                  hint: 'Northing A',
                  unit: 'م',
                  defaultValue: '1000.00',
                ),
                ToolInputField(
                  id: 'e2',
                  label: 'شرقيات النقطة B (E2)',
                  hint: 'Easting B',
                  unit: 'م',
                  defaultValue: '800.00',
                ),
                ToolInputField(
                  id: 'n2',
                  label: 'شماليات النقطة B (N2)',
                  hint: 'Northing B',
                  unit: 'م',
                  defaultValue: '1400.00',
                ),
              ],
            ),
            const ToolEntity(
              id: 'bowditch_closure',
              categoryId: 'traverse',
              title: 'تصحيح الترافيرس المغلق (بودتش)',
              description:
                  'حساب خطأ الإقفال الزاوي والضلعي وتوزيع خطأ الإقفال وفقًا لطريقة بودتش.',
              icon: Icons.auto_fix_high,
              diagramType: DiagramType.traverseGrid,
              formulaText:
                  'Correction = Total Error * (Side Length / Total Perimeter)',
              formulaExplanation:
                  'توزيع خطأ الإقفال يتناسب طرديًا مع أطوال أضلاع الترافيرس.',
              inputs: [],
              isAvailable: false,
            ),
            const ToolEntity(
              id: 'coord_transform',
              categoryId: 'traverse',
              title: 'تحويل وتدوير الإحداثيات',
              description: 'نقل وتدوير المحاور وإعادة حساب الإحداثيات المحلية.',
              icon: Icons.sync_alt,
              diagramType: DiagramType.traverseGrid,
              formulaText: 'E\' = E cos θ - N sin θ + dE',
              formulaExplanation:
                  'تحويل الإحداثيات بنقل نقطة الأصل وتدوير الاتجاه السمتي.',
              inputs: [],
              isAvailable: false,
            ),
          ],
        ),
        CategoryEntity(
          id: 'laws_library',
          title: 'مكتبة القوانين',
          description:
              'مرجع القوانين والرموز والمعادلات المساحية والهندسية الميدانية.',
          icon: Icons.functions,
          toolCount: 4,
          tools: [
            ToolEntity(
              id: 'trig_formulas',
              categoryId: 'laws_library',
              title: 'قوانين المثلثات والزوايا',
              description:
                  'قانون الجيب، قانون الجيب تمام، وعلاقات المثلث القائم.',
              icon: Icons.menu_book,
              diagramType: DiagramType.triangleGeometry,
              formulaText:
                  'a / sin A = b / sin B = c / sin C\nc² = a² + b² - 2ab cos C',
              formulaExplanation:
                  'قوانين حساب المثلثات الأساسية للمحاسبات المساحية والميدانية.',
              inputs: [],
            ),
            ToolEntity(
              id: 'leveling_rules',
              categoryId: 'laws_library',
              title: 'قواعد الميزانية والتسوية',
              description:
                  'معادلات تصحيح انحناء الأرض والانكسار الجوي ودقة الميزانية.',
              icon: Icons.auto_stories,
              diagramType: DiagramType.elevationProfile,
              formulaText:
                  'Correction = 0.0675 * K² (m)\nAllowed Error = c * √K (mm)',
              formulaExplanation:
                  'K المسافة بالكيلومترات. تصحيح انحناء الأرض والانكسار الجوي بالكيلومتر.',
              inputs: [],
            ),
            const ToolEntity(
              id: 'traverse_rules',
              categoryId: 'laws_library',
              title: 'دقة المضلعات والترافيرس',
              description:
                  'حدود الخطأ المسموح به والدقة النسبية لترافيرسات الدرجة الأولى والثانية.',
              icon: Icons.my_library_books,
              diagramType: DiagramType.traverseGrid,
              formulaText: 'Relative Accuracy = 1 / (Perimeter / Total Error)',
              formulaExplanation:
                  'معايير قبول الأعمال المساحية والتعديلات المعتمدة.',
              inputs: [],
            ),
            const ToolEntity(
              id: 'survey_glossary',
              categoryId: 'laws_library',
              title: 'دليل الرموز والمصطلحات',
              description: 'معجم مصطلحات المساحة باللغتين العربية والإنجليزية.',
              icon: Icons.translate,
              diagramType: DiagramType.none,
              formulaText: 'BM: Benchmark | BS: Backsight | FS: Foresight',
              formulaExplanation:
                  'شرح المختصرات الشائعة في الأجهزة والأوراق المساحية والميدانية.',
              inputs: [],
            ),
          ],
        ),
        CategoryEntity(
          id: 'field_projects',
          title: 'المشاريع والدفتر الميداني',
          description:
              'إدارة وتخزين المشاريع المساحية والنقاط وقراءات الميزانية محليًا.',
          icon: Icons.folder_special,
          toolCount: 4,
          tools: [
            ToolEntity(
              id: 'points_manager',
              categoryId: 'field_projects',
              title: 'دفتر النقاط المساحية (Point Store)',
              description:
                  'إدخال وتخزين وعرض قائمة النقاط والإحداثيات (Point ID, Easting, Northing, Elevation, Code).',
              icon: Icons.edit_location_alt,
              diagramType: DiagramType.traverseGrid,
              formulaText: 'Local Point Database (ID, E, N, Z, Code)',
              formulaExplanation:
                  'حفظ وإدارة النقاط المساحية أوفلاين على جهازك المحمول.',
              inputs: [],
            ),
            ToolEntity(
              id: 'levelbook_manager',
              categoryId: 'field_projects',
              title: 'سجل قراءات الميزانية الميداني',
              description:
                  'دفتر ميزانية إلكتروني لتسجيل القراءات وحساب المناسيب تلقائيًا.',
              icon: Icons.edit_note,
              diagramType: DiagramType.elevationProfile,
              formulaText: 'Fieldbook Records & Auto Level Computation',
              formulaExplanation:
                  'تدوين القراءات الميدانية واحتساب المناسيب مع الإقفال الفوري.',
              inputs: [],
            ),
            const ToolEntity(
              id: 'export_import',
              categoryId: 'field_projects',
              title: 'تصدير واستيراد البيانات',
              description:
                  'تصدير ملفات النقاط بصيغة CSV و JSON محليًا بدون إنترنت.',
              icon: Icons.import_export,
              diagramType: DiagramType.none,
              formulaText: 'CSV / JSON Local Storage Export',
              formulaExplanation:
                  'مشاركة واستخراج بيانات المشاريع المساحية مع أجهزة الحاسوب.',
              inputs: [],
            ),
            const ToolEntity(
              id: 'project_archive',
              categoryId: 'field_projects',
              title: 'أرشيف المشاريع المساحية',
              description:
                  'تنظيم المشاريع الميدانية واستعراض تفاصيل الموقع والقراءات.',
              icon: Icons.archive,
              diagramType: DiagramType.none,
              formulaText: 'Surveying Projects Local Repository',
              formulaExplanation:
                  'قائمة بالمشاريع الميدانية وأرشيف القراءات التاريخية.',
              inputs: [],
            ),
          ],
        ),
        CategoryEntity(
          id: 'cad_pdf',
          title: 'اللوحات وتصاميم CAD و PDF',
          description:
              'استيراد ومعايرة اللوحات المساحية PDF واستخراج النقاط والإحداثيات وتحويلها إلى DXF.',
          icon: Icons.architecture_rounded,
          toolCount: 2,
          tools: [
            const ToolEntity(
              id: 'file_converter',
              categoryId: 'cad_pdf',
              title: 'محوّل الملفات المساحية والهندسية',
              description:
                  'تحويل واحتساب ملفات SDR33 و DWG و DXF و CSV و TXT و PDF محلياً بأعلى دقة.',
              icon: Icons.transform_rounded,
              isAvailable: true,
              diagramType: DiagramType.none,
              formulaText: 'SDR33 ↔ DXF ↔ CSV ↔ TXT ↔ PDF',
              formulaExplanation:
                  'تحويل مباشر بين مختلف صيغ الأجهزة المساحية والبرامج الهندسية مع التحكم في صيغ الزوايا.',
              inputs: [],
            ),
            const ToolEntity(
              id: 'pdf_to_cad',
              categoryId: 'cad_pdf',
              title: 'تحويل وتعيير اللوحات PDF إلى CAD',
              description:
                  'معايرة الإحداثيات بواسطة نقاط التحكم، استخراج عناصر Vector، وتصدير DXF & CSV.',
              icon: Icons.picture_as_pdf_rounded,
              isAvailable: true,
              diagramType: DiagramType.none,
              formulaText:
                  'E = T_E + S * (X*cos(θ) - Y*sin(θ))\nN = T_N + S * (X*sin(θ) + Y*cos(θ))',
              formulaExplanation:
                  'تحويل 2D Helmert Affine لمعايرة اللوحات المساحية وعرض الإحداثيات على الخريطة.',
              inputs: [],
            ),
          ],
        ),
      ];
}
