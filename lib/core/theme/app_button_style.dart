import 'package:flutter/material.dart';
import 'package:pos/generated/colors.gen.dart';

abstract class AppButtonStyle {
  static const double borderRadiusSize = 8;
  static const double buttonMinHeight = 48;

  static ElevatedButtonThemeData elevatedButtonThemeData =
      ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: Size(100, buttonMinHeight),
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );

  static OutlinedButtonThemeData outlinedButtonTheme = OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      minimumSize: Size(100, buttonMinHeight),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(borderRadiusSize),
      ),
    ),
  );

  static FilledButtonThemeData filledButtonThemeData = FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: Size(100, buttonMinHeight),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadiusGeometry.circular(borderRadiusSize),
      ),
    ),
  );

  static TextButtonThemeData textButtonThemeData = TextButtonThemeData(
    style: TextButton.styleFrom(minimumSize: Size(100, buttonMinHeight)),
  );
}
