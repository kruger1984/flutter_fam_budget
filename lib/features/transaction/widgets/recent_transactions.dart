import 'package:family_budget/core/utils/extensions.dart';
import 'package:family_budget/features/account/models/account.dart';
import 'package:family_budget/features/account/providers/account_pod.dart';
import 'package:family_budget/features/auth/providers/auth_provider.dart';
import 'package:family_budget/features/family/providers/family_pod.dart';
import 'package:family_budget/features/transaction/models/transaction.dart';
import 'package:family_budget/features/transaction/models/transaction_type.dart';
import 'package:family_budget/features/transaction/providers/transaction_pod.dart';
import 'package:family_budget/shared/widgets/amount_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The latest transactions of the family by day: who, what and from which account.
class RecentTransactions extends ConsumerWidget {
  const RecentTransactions({super.key});

  static const _count = 5;
  static const _sidePadding = EdgeInsets.symmetric(horizontal: 16);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
        if (transactions.isEmpty) {
          return Padding(
            padding: _sidePadding,
            child: Text('Операцій ще немає. Натисни «+», щоб записати першу витрату.', style: secondaryStyle),
          );
        }

        final rows = <Widget>[];
        String? previousDay;
        for (final tx in transactions.take(_count)) {
          final day = tx.createdAt?.toLocal().toRelativeDay();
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
          rows.add(
            _TransactionRow(
              transaction: tx,
              author: _authorName(ref, tx.userId),
              account: accounts.where((a) => a.id == tx.accountId).firstOrNull ?? tx.account,
              targetAccount: accounts.where((a) => a.id == tx.targetAccountId).firstOrNull ?? tx.targetAccount,
            ),
          );
        }

        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
      },
    );
  }

  String? _authorName(WidgetRef ref, int userId) {
    if (ref.watch(currentUserProvider)?.id == userId) return 'Ти';

    final family = ref.watch(familyProvider).value;
    if (family == null) return null;

    final name = [family.owner, ...family.users].where((u) => u.id == userId).firstOrNull?.name;
    return name == null || name.isEmpty ? null : name;
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({required this.transaction, required this.author, required this.account, required this.targetAccount});

  final Transaction transaction;
  final String? author;
  final Account? account;
  final Account? targetAccount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tx = transaction;
    final isTransfer = tx.type == TransactionType.transfer;
    final isIncome = tx.type == TransactionType.income;

    final accountName = isTransfer && account != null && targetAccount != null
        ? '${account!.name} → ${targetAccount!.name}'
        : account?.name;
    final details = [?author, ?accountName].join(' · ');
    final sign = isTransfer ? '' : (isIncome ? '+' : '−');

    return AmountRow(
      icon: switch (tx.type) {
        TransactionType.expense => Icons.arrow_upward,
        TransactionType.income => Icons.arrow_downward,
        TransactionType.transfer => Icons.swap_horiz,
      },
      // A transfer is already named in the title.
      iconLabel: isTransfer ? null : (isIncome ? 'Дохід' : 'Витрата'),
      title: isTransfer ? 'Переказ' : tx.category?.name ?? 'Без категорії',
      details: details,
      amount: '$sign${tx.amount.toMoney(tx.currency)}',
      amountStyle: theme.textTheme.bodyLarge?.copyWith(color: isIncome ? theme.colorScheme.primary : null),
      time: tx.createdAt?.toLocal().toTime(),
      borderRadius: BorderRadius.circular(12),
      onTap: account == null ? null : () => context.push('/transactions', extra: account),
    );
  }
}
