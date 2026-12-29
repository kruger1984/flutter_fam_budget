import 'package:flutter/material.dart';

class AppTheme {
  static ThemeData get light => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Colors.teal,
      brightness: Brightness.light,
    ),
  );

  static ThemeData get dark {
    final colors = ColorScheme.fromSeed(
      seedColor: Colors.teal,
      brightness: Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      // The default color would match the money block, and the button would disappear over it.
      floatingActionButtonTheme: FloatingActionButtonThemeData(backgroundColor: colors.primary, foregroundColor: colors.onPrimary),
    );
  }
}