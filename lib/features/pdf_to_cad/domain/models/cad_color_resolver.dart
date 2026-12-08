import 'package:flutter/material.dart';

enum CadColorMode { aci, trueColor, byLayer, byBlock }

/// Resolves AutoCAD ACI colors (1-255), TrueColor (24-bit RGB), BYLAYER, and BYBLOCK.
class CadColor {
  final CadColorMode mode;
  final int aciIndex;
  final int? trueColorValue;

  const CadColor.aci(this.aciIndex)
      : mode = CadColorMode.aci,
        trueColorValue = null;

  const CadColor.trueColor(this.trueColorValue)
      : mode = CadColorMode.trueColor,
        aciIndex = 0;

  const CadColor.byLayer()
      : mode = CadColorMode.byLayer,
        aciIndex = 256,
        trueColorValue = null;

  const CadColor.byBlock()
      : mode = CadColorMode.byBlock,
        aciIndex = 0,
        trueColorValue = null;

  static const Map<int, Color> aciStandardPalette = {
    1: Color(0xFFFF0000), // Red
    2: Color(0xFFFFFF00), // Yellow
    3: Color(0xFF00FF00), // Green
    4: Color(0xFF00FFFF), // Cyan
    5: Color(0xFF0000FF), // Blue
    6: Color(0xFFFF00FF), // Magenta
    7: Color(0xFFFFFFFF), // White / Black
    8: Color(0xFF808080), // Dark Grey
    9: Color(0xFFC0C0C0), // Light Grey
  };

  /// Resolves to a Flutter [Color] given the current entity color, layer color, and optional block color.
  Color toFlutterColor({
    required CadColor layerColor,
    CadColor? blockColor,
    bool isBackgroundDark = true,
  }) {
    switch (mode) {
      case CadColorMode.byLayer:
        return layerColor.toFlutterColor(
          layerColor: const CadColor.aci(7),
          blockColor: blockColor,
          isBackgroundDark: isBackgroundDark,
        );
      case CadColorMode.byBlock:
        if (blockColor != null && blockColor.mode != CadColorMode.byBlock) {
          return blockColor.toFlutterColor(
            layerColor: layerColor,
            isBackgroundDark: isBackgroundDark,
          );
        }
        return isBackgroundDark ? Colors.white : Colors.black;
      case CadColorMode.trueColor:
        if (trueColorValue != null) {
          return Color(0xFF000000 | trueColorValue!);
        }
        return isBackgroundDark ? Colors.white : Colors.black;
      case CadColorMode.aci:
        if (aciIndex == 7) {
          return isBackgroundDark ? Colors.white : Colors.black;
        }
        if (aciStandardPalette.containsKey(aciIndex)) {
          return aciStandardPalette[aciIndex]!;
        }
        // Map remaining ACI indices 10-255 using ACI HSL spectrum formula
        return _aciIndexToColor(aciIndex, isBackgroundDark: isBackgroundDark);
    }
  }

  static Color _aciIndexToColor(int index, {required bool isBackgroundDark}) {
    if (index < 1 || index > 255) {
      return isBackgroundDark ? Colors.white : Colors.black;
    }
    if (index >= 1 && index <= 9) {
      return aciStandardPalette[index]!;
    }
    if (index >= 250) {
      final double gray = (255 - (index - 250) * 10) / 255.0;
      return Color.fromRGBO(
          (gray * 255).toInt(), (gray * 255).toInt(), (gray * 255).toInt(), 1.0);
    }

    // ACI 10..249: 24 hue steps x 5 lightness steps x 2 saturation steps
    final int hueIndex = ((index - 10) ~/ 10);
    final double hue = (hueIndex * 15.0) % 360.0;
    final int subIndex = (index - 10) % 10;
    final double lightness = 0.25 + (subIndex ~/ 2) * 0.15;
    final double saturation = (subIndex % 2 == 0) ? 1.0 : 0.5;

    return HSLColor.fromAHSL(1.0, hue, saturation, lightness).toColor();
  }
}
