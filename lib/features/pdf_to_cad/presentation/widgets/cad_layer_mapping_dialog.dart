import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/models/cad_document_model.dart';
import '../../domain/models/cad_feature_model.dart';
import '../../domain/services/cad_layer_classifier.dart';

class CadLayerMappingDialog extends StatefulWidget {
  final CadDocumentModel cadDocument;
  final Map<String, CadFeatureCategory> currentCustomMappings;
  final Function(Map<String, CadFeatureCategory> updatedMappings) onSaveCustomMappings;

  const CadLayerMappingDialog({
    super.key,
    required this.cadDocument,
    required this.currentCustomMappings,
    required this.onSaveCustomMappings,
  });

  @override
  State<CadLayerMappingDialog> createState() => _CadLayerMappingDialogState();
}

class _CadLayerMappingDialogState extends State<CadLayerMappingDialog> {
  late Map<String, CadFeatureCategory> _mappings;

  @override
  void initState() {
    super.initState();
    _mappings = Map.from(widget.currentCustomMappings);

    // Populate default auto-detected classifications for unmapped layers
    for (final layer in widget.cadDocument.layers.keys) {
      if (!_mappings.containsKey(layer)) {
        final res = CadLayerClassifier.classifyLayerName(layer);
        _mappings[layer] = res.category;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.primaryNavy,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.goldAccent, width: 1.5),
      ),
      titlePadding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
      contentPadding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      title: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.tune_rounded, color: AppColors.goldAccent, size: 22),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'تخصيص قواعد تصنيف الطبقات (Layer Mapping Rules)',
              style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        height: MediaQuery.of(context).size.height * 0.55,
        child: ListView.builder(
          itemCount: widget.cadDocument.layers.length,
          itemBuilder: (ctx, idx) {
            final layerName = widget.cadDocument.layers.keys.elementAt(idx);
            final layerModel = widget.cadDocument.layers[layerName]!;
            final selectedCat = _mappings[layerName] ?? CadFeatureCategory.unknown;

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white12),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          layerName,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        Text(
                          '${layerModel.entityHandles.length} عناصر',
                          style: const TextStyle(color: Colors.white60, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 5,
                    child: DropdownButton<CadFeatureCategory>(
                      value: selectedCat,
                      dropdownColor: AppColors.primaryNavy,
                      isExpanded: true,
                      style: const TextStyle(color: AppColors.goldAccent, fontSize: 11),
                      items: CadFeatureCategory.values.map((cat) {
                        return DropdownMenuItem(
                          value: cat,
                          child: Text(cat.name.toUpperCase()),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _mappings[layerName] = val;
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('إلغاء', style: TextStyle(color: Colors.white60)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.goldAccent,
            foregroundColor: Colors.black,
          ),
          onPressed: () {
            widget.onSaveCustomMappings(_mappings);
            Navigator.of(context).pop();
          },
          child: const Text('تطبيق التعديلات'),
        ),
      ],
    );
  }
}
