import 'package:family_budget/core/utils/extensions.dart';
import 'package:family_budget/features/account/models/account.dart';
import 'package:family_budget/features/account/providers/account_pod.dart';
import 'package:family_budget/features/auth/providers/auth_provider.dart';
import 'package:family_budget/features/category/widgets/category_badge.dart';
import 'package:family_budget/features/family/providers/family_pod.dart';
import 'package:family_budget/features/transaction/models/transaction.dart';
import 'package:family_budget/features/transaction/models/transaction_type.dart';
import 'package:family_budget/features/transaction/providers/transaction_pod.dart';
import 'package:family_budget/shared/themes/app_colors.dart';
import 'package:family_budget/shared/widgets/amount_row.dart';
import 'package:family_budget/shared/widgets/arrival_highlight.dart';
import 'package:family_budget/shared/widgets/tone_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The latest transactions of the family by day: who, what and from which account.
class RecentTransactions extends ConsumerStatefulWidget {
  const RecentTransactions({super.key});

  @override
  ConsumerState<RecentTransactions> createState() => _RecentTransactionsState();
}

class _RecentTransactionsState extends ConsumerState<RecentTransactions> {
  static const _count = 5;
  static const _sidePadding = EdgeInsets.symmetric(horizontal: 16);
  static const _rowRadius = BorderRadius.all(Radius.circular(12));

  /// Everything loaded so far. A transaction outside it was added by this user or the partner a moment ago.
  Set<int>? _knownIds;
  int? _knownFamilyId;

  /// Nothing is new on the first load or right after switching the family.
  Set<int> _takeNewIds(List<Transaction> transactions, int? familyId) {
    final ids = {for (final tx in transactions) tx.id};
    final known = familyId == _knownFamilyId ? _knownIds : null;
    _knownIds = ids;
    _knownFamilyId = familyId;
    return known == null ? const {} : ids.difference(known);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final transactionsState = ref.watch(familyTransactionProvider);
    final accounts = ref.watch(accountProvider).value ?? [];
    final secondaryStyle = theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant);

    return transactionsState.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(16),
        child: LinearProgressIndicator(semanticsLabel: 'Завантаження операцій'),
      ),
      error: (_, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(padding: _sidePadding, child: Text('Не вдалося завантажити операції', style: secondaryStyle)),
          TextButton(
            style: TextButton.styleFrom(padding: _sidePadding),
            onPressed: transactionsState.isLoading ? null : () => ref.invalidate(familyTransactionProvider),
            child: const Text('Повторити'),
          ),
        ],
      ),
      data: (transactions) {
        final newIds = _takeNewIds(transactions, ref.watch(familyProvider).value?.id);
        if (transactions.isEmpty) {
          return Padding(
            padding: _sidePadding,
            child: Text('Операцій ще немає. Натисни «+», щоб записати першу витрату.', style: secondaryStyle),
          );
        }

        final rows = <Widget>[];
        String? previousDay;
        for (final tx in transactions.take(_count)) {
          final day = tx.date?.toRelativeDay();
          if (day != null && day != previousDay) {
            rows.add(
              Padding(
                padding: EdgeInsets.fromLTRB(16, rows.isEmpty ? 0 : 16, 16, 0),
                child: Semantics(
                  header: true,
                  child: Text(day, style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                ),
              ),
            );
          }
          previousDay = day;
          final authorColor = _authorColor(theme.colorScheme, tx.userId);
          rows.add(
            ArrivalHighlight(
              key: ValueKey(tx.id),
              isNew: newIds.contains(tx.id),
              color: authorColor ?? theme.colorScheme.primary,
              borderRadius: _rowRadius,
              child: _TransactionRow(
                transaction: tx,
                author: _authorName(tx.userId),
                authorColor: authorColor,
                account: accounts.where((a) => a.id == tx.accountId).firstOrNull ?? tx.account,
                targetAccount: accounts.where((a) => a.id == tx.targetAccountId).firstOrNull ?? tx.targetAccount,
                borderRadius: _rowRadius,
              ),
            ),
          );
        }

        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
      },
    );
  }

  String? _authorName(int userId) {
    if (ref.watch(currentUserProvider)?.id == userId) return 'Ти';

    final family = ref.watch(familyProvider).value;
    if (family == null) return null;

    final name = [family.owner, ...family.users].where((u) => u.id == userId).firstOrNull?.name;
    return name == null || name.isEmpty ? null : name;
  }

  /// Depends only on the ids, so both partners see each name in the same color.
  Color? _authorColor(ColorScheme colors, int userId) {
    final family = ref.watch(familyProvider).value;
    if (family == null) return null;

    final ids = {?family.owner.id, for (final user in family.users) ?user.id}.toList()..sort();
    final index = ids.indexOf(userId);
    return index < 0 ? null : colors.memberColor(index);
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({
    required this.transaction,
    required this.author,
    required this.authorColor,
    required this.account,
    required this.targetAccount,
    required this.borderRadius,
  });

  final Transaction transaction;
  final String? author;
  final Color? authorColor;
  final Account? account;
  final Account? targetAccount;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tx = transaction;
    final isTransfer = tx.type == TransactionType.transfer;
    final isIncome = tx.type == TransactionType.income;

    // The sender of an incoming transfer can be hidden from this user.
    final isFromHidden = isTransfer && account == null && targetAccount != null;
    final accountName = isTransfer && targetAccount != null
        ? [?account?.name, targetAccount!.name].join(' → ')
        : account?.name;
    final ownAccount = account ?? targetAccount;
    final sign = isFromHidden ? '+' : isTransfer ? '' : (isIncome ? '+' : '−');

    return AmountRow(
      badge: isTransfer
          ? ToneBadge(
              tone: (background: colors.secondaryContainer, foreground: colors.onSecondaryContainer),
              child: const Icon(Icons.swap_horiz),
            )
          : CategoryBadge(category: tx.category),
      // A transfer is already named in the title.
      badgeLabel: isTransfer ? null : (isIncome ? 'Дохід' : 'Витрата'),
      title: isTransfer ? (isFromHidden ? 'Вхідний переказ' : 'Переказ') : tx.category?.name ?? 'Без категорії',
      name: author,
      nameColor: authorColor,
      details: accountName ?? '',
      amount: '$sign${isFromHidden ? tx.receivedAmount.toMoney(tx.receivedCurrency) : tx.amount.toMoney(tx.currency)}',
      amountStyle: theme.textTheme.bodyLarge?.copyWith(color: isIncome ? colors.primary : null),
      time: tx.date?.toTime(),
      borderRadius: borderRadius,
      onTap: ownAccount == null ? null : () => context.push('/transactions', extra: ownAccount),
    );
  }
}
