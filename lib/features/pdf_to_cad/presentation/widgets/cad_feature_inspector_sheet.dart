import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/models/cad_entity_model.dart';
import '../../domain/models/cad_feature_model.dart';

class CadFeatureInspectorSheet extends StatelessWidget {
  final CadFeatureModel feature;
  final CadEntityModel? nativeEntity;
  final VoidCallback onReclassifyRequested;

  const CadFeatureInspectorSheet({
    super.key,
    required this.feature,
    this.nativeEntity,
    required this.onReclassifyRequested,
  });

  @override
  Widget build(BuildContext context) {
    final Color categoryColor = _getCategoryColor(feature.category);
    final String categoryTitle = _getCategoryTitle(feature.category);

    return Container(
      height: MediaQuery.of(context).size.height * 0.70,
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: AppColors.primaryNavy,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: AppColors.goldAccent, width: 1.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: categoryColor.withOpacity(0.2),
                  shape: BoxShape.circle,
                  border: Border.all(color: categoryColor, width: 1.5),
                ),
                child: Icon(_getCategoryIcon(feature.category), color: categoryColor, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      categoryTitle,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Handle ID: ${feature.primaryHandle}  |  الطبقة: ${feature.nativeLayer}',
                      style: const TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _getTierColor(feature.confidenceTier).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _getTierColor(feature.confidenceTier)),
                ),
                child: Text(
                  'ثقة ${(feature.confidenceScore * 100).toStringAsFixed(0)}% (${feature.confidenceTier.name.toUpperCase()})',
                  style: TextStyle(
                    color: _getTierColor(feature.confidenceTier),
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),

          const Divider(color: Colors.white24, height: 20),

          // Scrollable Properties & Evidence
          Expanded(
            child: ListView(
              children: [
                if (feature.isUnitless)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.warning.withOpacity(0.5)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.warning_amber_rounded, color: AppColors.warning, size: 20),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'تنبيه الوحدات: اللوحة غير محددة بوحدة رسم صريحة (\$INSUNITS=0/Unitless). القياسات معروضة بوحدات الرسم الأصلية (Drawing Units).',
                            style: TextStyle(color: Colors.white, fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Land Plot Inspector Card
                if (feature.category == CadFeatureCategory.landPlot) ...[
                  _buildSectionHeader('الخصائص المساحية لقطعة الأرض:'),
                  _buildPropertyRow('رقم القطعة:', feature.plotNumber.isNotEmpty ? feature.plotNumber : 'غير مسمى'),
                  _buildPropertyRow('المساحة المحسوبة:', feature.formattedAreaDisplay, isHighlight: true),
                  _buildPropertyRow('محيط القطعة:', feature.formattedPerimeterDisplay),
                  if (feature.roadFrontageMeters > 0)
                    _buildPropertyRow('واجهة الطريق (Frontage):', feature.formattedLengthDisplay, isHighlight: true),
                ],

                // Road Inspector Card
                if (feature.category == CadFeatureCategory.road ||
                    feature.category == CadFeatureCategory.roadCenterline ||
                    feature.category == CadFeatureCategory.roadBoundary) ...[
                  _buildSectionHeader('الخصائص الهندسية للطريق:'),
                  _buildPropertyRow('اسم الطريق:', feature.roadName.isNotEmpty ? feature.roadName : 'غير مسمى'),
                  _buildPropertyRow('طول المحور:', feature.formattedLengthDisplay),
                  if (feature.estimatedWidthMeters > 0)
                    _buildPropertyRow('العرض التقديري:', '${feature.estimatedWidthMeters.toStringAsFixed(2)} متر طولي', isHighlight: true),
                ],

                // Building Inspector Card
                if (feature.category == CadFeatureCategory.building) ...[
                  _buildSectionHeader('خصائص المنشأة / المبنى:'),
                  _buildPropertyRow('المسمى / الكود:', feature.associatedLabel.isNotEmpty ? feature.associatedLabel : 'مبنى قائم'),
                  _buildPropertyRow('مساحة مسقط المبنى (Footprint):', feature.formattedAreaDisplay, isHighlight: true),
                  _buildPropertyRow('المحيط الخارجي:', feature.formattedPerimeterDisplay),
                ],

                // Survey Point Inspector Card
                if (feature.category == CadFeatureCategory.surveyPoint) ...[
                  _buildSectionHeader('إحداثيات النقطة المساحية (WCS Coordinates):'),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.black45,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFF00E5FF)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Easting  (X): ${feature.easting?.toStringAsFixed(3) ?? "0.000"} m', style: const TextStyle(color: Color(0xFF00E5FF), fontFamily: 'monospace', fontSize: 12)),
                          Text('Northing (Y): ${feature.northing?.toStringAsFixed(3) ?? "0.000"} m', style: const TextStyle(color: Color(0xFF00E5FF), fontFamily: 'monospace', fontSize: 12)),
                          Text('Elevation(Z): ${feature.elevation?.toStringAsFixed(3) ?? "0.000"} m', style: const TextStyle(color: AppColors.goldAccent, fontFamily: 'monospace', fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 14),

                // Native CAD vs Inferred Evidence Card
                _buildSectionHeader('دلاءل التفسير والتحليل الهندسي:'),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('أسباب التصنيف الهندسي:', style: TextStyle(color: AppColors.goldAccent, fontWeight: FontWeight.bold, fontSize: 11)),
                      const SizedBox(height: 4),
                      ...feature.reasons.map((r) => Text('• $r', style: const TextStyle(color: Colors.white, fontSize: 11))),
                      const SizedBox(height: 8),
                      const Text('الأدلة المستخرجة:', style: TextStyle(color: AppColors.goldAccent, fontWeight: FontWeight.bold, fontSize: 11)),
                      const SizedBox(height: 4),
                      ...feature.evidence.map((e) => Text('• $e', style: const TextStyle(color: Colors.white70, fontSize: 11))),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Reclassify Action Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.goldAccent,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.edit_note_rounded),
              label: const Text('تعديل وتصحيح تصنيف العنصر (Reclassify Feature)', style: TextStyle(fontWeight: FontWeight.bold)),
              onPressed: onReclassifyRequested,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 6),
      child: Text(
        title,
        style: const TextStyle(
          color: AppColors.goldAccent,
          fontWeight: FontWeight.bold,
          fontSize: 13,
        ),
      ),
    );
  }

  Widget _buildPropertyRow(String label, String val, {bool isHighlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              val,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: isHighlight ? const Color(0xFF00E5FF) : Colors.white,
                fontWeight: isHighlight ? FontWeight.bold : FontWeight.normal,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getCategoryColor(CadFeatureCategory cat) {
    switch (cat) {
      case CadFeatureCategory.road:
      case CadFeatureCategory.roadCenterline:
      case CadFeatureCategory.roadBoundary:
        return const Color(0xFFFF9800);
      case CadFeatureCategory.landPlot:
      case CadFeatureCategory.plotBoundary:
        return const Color(0xFF00FF88);
      case CadFeatureCategory.building:
        return const Color(0xFFFF5252);
      case CadFeatureCategory.surveyPoint:
      case CadFeatureCategory.controlPoint:
        return const Color(0xFF00E5FF);
      case CadFeatureCategory.utilityWater:
      case CadFeatureCategory.utilityElectric:
        return const Color(0xFFE040FB);
      default:
        return Colors.white70;
    }
  }

  IconData _getCategoryIcon(CadFeatureCategory cat) {
    switch (cat) {
      case CadFeatureCategory.road:
      case CadFeatureCategory.roadCenterline:
      case CadFeatureCategory.roadBoundary:
        return Icons.add_road_rounded;
      case CadFeatureCategory.landPlot:
      case CadFeatureCategory.plotBoundary:
        return Icons.square_foot_rounded;
      case CadFeatureCategory.building:
        return Icons.domain_rounded;
      case CadFeatureCategory.surveyPoint:
      case CadFeatureCategory.controlPoint:
        return Icons.my_location_rounded;
      default:
        return Icons.category_rounded;
    }
  }

  String _getCategoryTitle(CadFeatureCategory cat) {
    switch (cat) {
      case CadFeatureCategory.road:
        return 'طريق (Road)';
      case CadFeatureCategory.roadCenterline:
        return 'محور الطريق (Road Centerline)';
      case CadFeatureCategory.roadBoundary:
        return 'حدود الطريق (Road Boundary)';
      case CadFeatureCategory.landPlot:
        return 'قطعة أرض (Land Plot)';
      case CadFeatureCategory.building:
        return 'منشأة / مبنى (Building)';
      case CadFeatureCategory.surveyPoint:
        return 'نقطة مساحية (Survey Point)';
      default:
        return cat.name.toUpperCase();
    }
  }

  Color _getTierColor(ConfidenceTier tier) {
    switch (tier) {
      case ConfidenceTier.high:
        return AppColors.success;
      case ConfidenceTier.medium:
        return AppColors.warning;
      case ConfidenceTier.low:
      case ConfidenceTier.unknown:
        return AppColors.error;
    }
  }
}
