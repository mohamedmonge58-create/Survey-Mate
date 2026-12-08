import 'package:flutter/material.dart';

abstract final class AppRadius {
  static BorderRadius get small => BorderRadius.circular(12.0);
  static BorderRadius get medium => BorderRadius.circular(16.0);
  static BorderRadius get large => BorderRadius.circular(20.0);

  static BorderRadiusDirectional get topMedium =>
      const BorderRadiusDirectional.only(
        topStart: Radius.circular(16.0),
        topEnd: Radius.circular(16.0),
      );
}
