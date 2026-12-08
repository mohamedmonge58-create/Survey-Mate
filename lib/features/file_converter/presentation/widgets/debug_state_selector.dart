import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

enum DebugConverterState {
  empty,
  picked,
  converting,
  success,
  error,
  history,
}

class DebugStateSelector extends StatelessWidget {
  final DebugConverterState currentState;
  final ValueChanged<DebugConverterState> onStateSelected;

  const DebugStateSelector({
    super.key,
    required this.currentState,
    required this.onStateSelected,
  });

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) return const SizedBox.shrink();

    return Container(
      color: AppColors.primaryNavy,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'DEBUG: ',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: AppColors.goldAccent,
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: DebugConverterState.values.map((st) {
                  final isSel = st == currentState;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: ChoiceChip(
                      label: Text(
                        st.name.toUpperCase(),
                        style: TextStyle(
                          fontSize: 9,
                          color: isSel ? Colors.black : Colors.white,
                        ),
                      ),
                      selected: isSel,
                      selectedColor: AppColors.goldAccent,
                      backgroundColor: Colors.white12,
                      padding: EdgeInsets.zero,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      onSelected: (_) => onStateSelected(st),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
