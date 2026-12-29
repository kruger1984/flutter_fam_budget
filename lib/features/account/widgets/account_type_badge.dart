import 'package:family_budget/features/account/models/account_type.dart';
import 'package:family_budget/shared/themes/app_colors.dart';
import 'package:family_budget/shared/widgets/tone_badge.dart';
import 'package:flutter/material.dart';

class AccountTypeBadge extends StatelessWidget {
  const AccountTypeBadge({super.key, required this.type, this.size = ToneBadge.defaultSize});

  final AccountType type;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = switch (type) {
      AccountType.cash => const Color(0xFFFFB300),
      AccountType.card => const Color(0xFFFF7043),
      AccountType.bank => const Color(0xFF42A5F5),
    };
    // Light in both themes: the badge lies on the deep money block.
    return ToneBadge(tone: toneOf(color, Brightness.light), size: size, child: Icon(type.icon));
  }
}
