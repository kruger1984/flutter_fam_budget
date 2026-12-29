import 'package:family_budget/core/utils/extensions.dart';
import 'package:family_budget/features/account/models/account.dart';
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

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: AnimatedSize(
          duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: Column(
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
          ),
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
    return AmountRow(
      icon: account.type.icon,
      title: account.name,
      details: '${account.type.label} · ${account.isPersonal ? 'особистий' : 'спільний'}',
      amount: account.balance.toMoney(account.currency),
      amountStyle: Theme.of(context).textTheme.titleLarge,
      onTap: onTap,
    );
  }
}
