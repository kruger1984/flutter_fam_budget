import 'package:flutter/material.dart';

/// A soft background and a readable foreground of the same hue.
typedef Tone = ({Color background, Color foreground});

/// Any color, including one picked by the user, as a pair with enough contrast for the given brightness.
Tone toneOf(Color color, Brightness brightness) {
  final hsl = HSLColor.fromColor(color);
  final isLight = brightness == Brightness.light;
  return (
    background: hsl.withLightness(isLight ? 0.87 : 0.22).toColor(),
    foreground: hsl.withLightness(isLight ? 0.22 : 0.82).toColor(),
  );
}

/// Parses '#RRGGBB'. Returns null for anything else, because the value comes from the server.
Color? parseHexColor(String? hex) {
  if (hex == null || !RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(hex)) return null;
  return Color(int.parse('FF${hex.substring(1)}', radix: 16));
}

/// Roles that Material does not have.
extension AppColors on ColorScheme {
  bool get _isLight => brightness == Brightness.light;

  /// The deep block with the family money. It is dark in both themes.
  Color get moneySurface => _isLight ? primary : primaryContainer;
  Color get onMoneySurface => Colors.white;
  Color get onMoneySurfaceVariant => primaryFixed;

  /// The name color of a family member. The order must be the same on every phone.
  Color memberColor(int index) {
    final color = _members[index % _members.length];
    // More vivid than a badge icon: small text would otherwise look black.
    return HSLColor.fromColor(color).withLightness(_isLight ? 0.37 : 0.8).toColor();
  }

  static const _members = [Color(0xFF8E4EC6), Color(0xFFE8590C), Color(0xFF1C7ED6), Color(0xFFD6336C)];
}
