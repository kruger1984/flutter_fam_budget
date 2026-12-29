import 'package:family_budget/core/utils/extensions.dart';
import 'package:family_budget/features/account/models/account.dart';
import 'package:family_budget/features/account/providers/account_pod.dart';
import 'package:family_budget/features/auth/providers/auth_provider.dart';
import 'package:family_budget/features/family/providers/family_pod.dart';
import 'package:family_budget/features/transaction/models/transaction.dart';
import 'package:family_budget/features/transaction/models/transaction_type.dart';
import 'package:family_budget/features/transaction/providers/transaction_pod.dart';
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
    final colors = theme.colorScheme;
    final tx = transaction;
    final isTransfer = tx.type == TransactionType.transfer;
    final isIncome = tx.type == TransactionType.income;

    final accountName = isTransfer && account != null && targetAccount != null
        ? '${account!.name} → ${targetAccount!.name}'
        : account?.name;
    final time = tx.createdAt?.toLocal().toTime();
    // With a large system font the title and the amount do not fit on one line.
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) > 1.4;
    final secondaryStyle = theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant);
    final details = [?author, ?accountName, if (isLargeText) ?time].join(' · ');

    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isTransfer ? 'Переказ' : tx.category?.name ?? 'Без категорії',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyLarge,
        ),
        Text(details, maxLines: 2, overflow: TextOverflow.ellipsis, style: secondaryStyle),
      ],
    );
    final sign = isTransfer ? '' : (isIncome ? '+' : '−');
    final amount = Text(
      '$sign${tx.amount.toMoney(tx.currency)}',
      style: theme.textTheme.bodyLarge?.copyWith(
        color: isIncome ? colors.primary : null,
        fontWeight: FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );

    return InkWell(
      onTap: account == null ? null : () => context.push('/transactions', extra: account),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            // The icon column matches the account list, so names and amounts share the same edges.
            Icon(
              switch (tx.type) {
                TransactionType.expense => Icons.arrow_upward,
                TransactionType.income => Icons.arrow_downward,
                TransactionType.transfer => Icons.swap_horiz,
              },
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: isLargeText
                  ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [title, const SizedBox(height: 4), amount])
                  : title,
            ),
            if (!isLargeText) ...[
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [amount, if (time != null) Text(time, style: secondaryStyle)],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
