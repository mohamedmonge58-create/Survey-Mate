import 'package:flutter/material.dart';

enum DiagramType {
  none,
  elevationProfile,
  triangleGeometry,
  traverseGrid,
  roadProfile,
  earthworkSection,
}

class ToolInputField {
  final String id;
  final String label;
  final String hint;
  final String unit;
  final String defaultValue;
  final bool isNumeric;

  const ToolInputField({
    required this.id,
    required this.label,
    required this.hint,
    required this.unit,
    this.defaultValue = '',
    this.isNumeric = true,
  });
}

class ToolEntity {
  final String id;
  final String categoryId;
  final String title;
  final String description;
  final IconData icon;
  final List<ToolInputField> inputs;
  final String formulaExplanation;
  final String formulaText;
  final DiagramType diagramType;
  final bool isAvailable;

  const ToolEntity({
    required this.id,
    required this.categoryId,
    required this.title,
    required this.description,
    required this.icon,
    required this.inputs,
    required this.formulaExplanation,
    required this.formulaText,
    this.diagramType = DiagramType.none,
    this.isAvailable = true,
  });
}
