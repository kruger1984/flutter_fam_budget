import 'package:family_budget/core/utils/extensions.dart';
import 'package:family_budget/features/account/models/account.dart';
import 'package:family_budget/features/account/widgets/account_type_badge.dart';
import 'package:family_budget/shared/widgets/amount_row.dart';
import 'package:family_budget/shared/widgets/picker_field.dart';
import 'package:family_budget/shared/widgets/picker_sheet.dart';
import 'package:flutter/material.dart';

String _ownership(Account account) => account.isPersonal ? 'особистий' : 'спільний';

/// The account of a record. The balance and the currency tell apart accounts with the same name.
class AccountField extends StatelessWidget {
  const AccountField({
    super.key,
    required this.label,
    required this.accounts,
    required this.selected,
    required this.onChanged,
    this.helper,
    this.validator,
  });

  final String label;
  final List<Account> accounts;
  final Account? selected;
  final ValueChanged<Account> onChanged;
  final String? helper;
  final String? Function()? validator;

  @override
  Widget build(BuildContext context) {
    final account = selected;

    return PickerField(
      label: label,
      placeholder: 'Не обрано',
      badge: account == null
          ? null
          : AccountTypeBadge(type: account.type, size: PickerField.badgeSize, brightness: Theme.of(context).brightness),
      title: account?.name,
      details: account == null ? null : '${account.balance.toMoney(account.currency)} · ${_ownership(account)}',
      helper: helper,
      validator: validator,
      onTap: () async {
        final picked = await _showPicker(context);
        if (picked == null) return false;
        onChanged(picked);
        return true;
      },
    );
  }

  Future<Account?> _showPicker(BuildContext context) {
    return showPickerSheet<Account>(
      context,
      title: label,
      rows: (context) => [
        for (final account in accounts)
          Semantics(
            selected: account.id == selected?.id,
            child: ColoredBox(
              color: account.id == selected?.id ? Theme.of(context).colorScheme.secondaryContainer : Colors.transparent,
              child: Material(
                type: MaterialType.transparency,
                child: AmountRow(
                  badge: AccountTypeBadge(type: account.type, brightness: Theme.of(context).brightness),
                  title: account.name,
                  details: '${account.type.label} · ${_ownership(account)}',
                  amount: account.balance.toMoney(account.currency),
                  amountStyle: Theme.of(context).textTheme.bodyLarge,
                  onTap: () => Navigator.pop(context, account),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
