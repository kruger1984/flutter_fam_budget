import 'package:family_budget/core/utils/extensions.dart';
import 'package:family_budget/features/account/models/account.dart';
import 'package:family_budget/features/account/widgets/account_type_badge.dart';
import 'package:family_budget/shared/themes/app_colors.dart';
import 'package:family_budget/shared/widgets/amount_row.dart';
import 'package:flutter/material.dart';

/// The family accounts on one surface. A long list is collapsed so that it does not push the rest of the screen away.
class AccountList extends StatefulWidget {
  const AccountList({super.key, required this.accounts, required this.onTap});

  final List<Account> accounts;
  final ValueChanged<Account> onTap;

  @override
  State<AccountList> createState() => _AccountListState();
}

class _AccountListState extends State<AccountList> {
  static const _collapsedCount = 4;

  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final accounts = widget.accounts;
    // Hiding a single account would save no space: the button takes its place.
    final isCollapsible = accounts.length > _collapsedCount + 1;
    final visible = isCollapsible && !_isExpanded ? accounts.take(_collapsedCount) : accounts;

    final colors = Theme.of(context).colorScheme;

    final rows = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final account in visible)
          _AccountRow(key: ValueKey(account.id), account: account, onTap: () => widget.onTap(account)),
        if (isCollapsible)
          MergeSemantics(
            child: Semantics(
              expanded: _isExpanded,
              child: TextButton(
                onPressed: () => setState(() => _isExpanded = !_isExpanded),
                style: TextButton.styleFrom(
                  foregroundColor: colors.onMoneySurface,
                  // Lines the label up with the account names.
                  padding: const EdgeInsets.only(left: AmountRow.textInset, right: 16),
                  minimumSize: const Size.fromHeight(48),
                  alignment: AlignmentDirectional.centerStart,
                  shape: const RoundedRectangleBorder(),
                ),
                child: Text(_isExpanded ? 'Згорнути' : 'Усі рахунки (${accounts.length})'),
              ),
            ),
          ),
      ],
    );

    return Card(
      margin: EdgeInsets.zero,
      color: colors.moneySurface,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        // AnimatedSize throws when its duration is zero, so without motion it is left out.
        child: MediaQuery.disableAnimationsOf(context)
            ? rows
            : AnimatedSize(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: rows,
              ),
      ),
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({super.key, required this.account, required this.onTap});

  final Account account;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    // Without a start value the first balance appears at once, and only later changes are counted.
    return TweenAnimationBuilder<int>(
      tween: IntTween(end: account.balance),
      duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (context, balance, _) => AmountRow(
        badge: AccountTypeBadge(type: account.type),
        title: account.name,
        details: '${account.type.label} · ${account.isPersonal ? 'особистий' : 'спільний'}',
        amount: balance.toMoney(account.currency),
        amountStyle: Theme.of(context).textTheme.titleLarge,
        color: colors.onMoneySurface,
        secondaryColor: colors.onMoneySurfaceVariant,
        onTap: onTap,
      ),
    );
  }
}
