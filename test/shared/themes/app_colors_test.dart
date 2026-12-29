import 'dart:math' as math;

import 'package:family_budget/shared/themes/app_colors.dart';
import 'package:family_budget/shared/themes/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double contrast(Color a, Color b) {
  final first = a.computeLuminance() + 0.05;
  final second = b.computeLuminance() + 0.05;
  return math.max(first, second) / math.min(first, second);
}

void main() {
  test('іконка категорії читається з будь-яким кольором у темній і світлій темах', () {
    const picked = ['#FF5733', '#4CAF50', '#2196F3', '#FFC107', '#9C27B0', '#E91E63', '#607D8B', '#000000', '#FFFFFF', '#FFFF00'];

    for (final hex in picked) {
      for (final brightness in Brightness.values) {
        final tone = toneOf(parseHexColor(hex)!, brightness);
        expect(contrast(tone.background, tone.foreground), greaterThanOrEqualTo(4.5), reason: '$hex, $brightness');
      }
    }
  });

  test('текст на блоці рахунків та імена членів сім\'ї читаються в обох темах', () {
    for (final colors in [AppTheme.light.colorScheme, AppTheme.dark.colorScheme]) {
      expect(contrast(colors.moneySurface, colors.onMoneySurface), greaterThanOrEqualTo(4.5));
      expect(contrast(colors.moneySurface, colors.onMoneySurfaceVariant), greaterThanOrEqualTo(4.5));
      for (var i = 0; i < 4; i++) {
        expect(contrast(colors.surface, colors.memberColor(i)), greaterThanOrEqualTo(4.5), reason: '${colors.brightness}, $i');
      }
    }
  });

  test('parseHexColor() не падає на некоректному кольорі', () {
    expect(parseHexColor('#FF5733'), const Color(0xFFFF5733));
    for (final hex in [null, '', '#000', 'red', '#GG0000']) {
      expect(parseHexColor(hex), isNull);
    }
  });
}
