import 'package:family_budget/shared/themes/app_colors.dart';
import 'package:flutter/material.dart';

/// A colored circle with an icon.
class ToneBadge extends StatelessWidget {
  const ToneBadge({super.key, required this.tone, required this.child, this.size = defaultSize});

  static const defaultSize = 40.0;

  final Tone tone;

  /// Takes its color from [IconTheme].
  final Widget child;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: tone.background, shape: BoxShape.circle),
      child: IconTheme(
        data: IconThemeData(color: tone.foreground, size: size * 0.55),
        child: child,
      ),
    );
  }
}
