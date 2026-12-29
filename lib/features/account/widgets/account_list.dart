import 'package:family_budget/core/utils/extensions.dart';
import 'package:family_budget/features/account/models/account.dart';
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final account in visible)
              _AccountRow(key: ValueKey(account.id), account: account, onTap: () => widget.onTap(account)),
            if (isCollapsible)
              TextButton(
                onPressed: () => setState(() => _isExpanded = !_isExpanded),
                style: TextButton.styleFrom(
                  // Lines the label up with the account names.
                  padding: const EdgeInsets.only(left: 56, right: 16),
                  minimumSize: const Size.fromHeight(48),
                  alignment: AlignmentDirectional.centerStart,
                  shape: const RoundedRectangleBorder(),
                ),
                child: Text(_isExpanded ? 'Згорнути' : 'Усі рахунки (${accounts.length})'),
              ),
          ],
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
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(account.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodyLarge),
        Text(
          '${account.type.label} · ${account.isPersonal ? 'особистий' : 'спільний'}',
          style: theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
        ),
      ],
    );
    final balance = Text(
      account.balance.toMoney(account.currency),
      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600, fontFeatures: const [FontFeature.tabularFigures()]),
    );
    // With a large system font the name and the balance do not fit on one line.
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) > 1.4;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Icon(account.type.icon, color: colors.onSurfaceVariant),
            const SizedBox(width: 16),
            Expanded(
              child: isLargeText
                  ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [title, const SizedBox(height: 4), balance])
                  : title,
            ),
            if (!isLargeText) ...[const SizedBox(width: 12), balance],
          ],
        ),
      ),
    );
  }
}
