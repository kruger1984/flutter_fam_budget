import 'package:family_budget/features/account/models/currency.dart';
import 'package:family_budget/features/account/providers/account_pod.dart';
import 'package:family_budget/features/account/repository/account_repository.dart';
import 'package:family_budget/features/auth/providers/auth_provider.dart';
import 'package:family_budget/features/transaction/models/transaction.dart';
import 'package:family_budget/features/transaction/models/transaction_type.dart';
import 'package:family_budget/features/transaction/repository/transaction_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'transaction_pod.g.dart';

/// What was sent to the server. Tells whether a record in the list is the one that was left without an answer.
typedef TransactionDraft = ({
  TransactionType type,
  int amount,
  Currency currency,
  int accountId,
  int? categoryId,
  int? targetAccountId,
  int? targetAmount,
  String description,
  DateTime? occurredAt,
});

/// The user retries with a button, so Riverpod must not retry in the background.
Duration? _noRetry(int retryCount, Object error) => null;

/// Transactions of the whole family, newest first.
@Riverpod(retry: _noRetry)
class FamilyTransactionNotifier extends _$FamilyTransactionNotifier {
  @override
  FutureOr<List<Transaction>> build() async {
    final repository = ref.watch(transactionRepositoryProvider);
    return _newestFirst(await repository.getList());
  }

  /// Loads the list from the server. The current list stays visible while loading and on failure.
  Future<void> refresh() async {
    final transactions = await ref.read(transactionRepositoryProvider).getList(refresh: true);
    if (!ref.mounted) return;
    state = AsyncData(_newestFirst(transactions));
  }

  /// Whether the server has saved [draft], though it did not answer. [knownIds] were in the list before sending.
  /// Throws when the list cannot be loaded.
  Future<bool> isSaved(TransactionDraft draft, Set<int> knownIds) async {
    await refresh();
    if (!ref.mounted) return false;

    final userId = ref.read(currentUserProvider)?.id;
    final isFound = (state.value ?? []).any(
      (tx) =>
          !knownIds.contains(tx.id) &&
          (userId == null || tx.userId == userId) &&
          tx.type == draft.type &&
          tx.amount == draft.amount &&
          tx.accountId == draft.accountId &&
          tx.categoryId == draft.categoryId &&
          tx.targetAccountId == draft.targetAccountId &&
          (draft.targetAmount == null || tx.receivedAmount == draft.targetAmount) &&
          (tx.description ?? '') == draft.description,
    );
    if (isFound) {
      ref.invalidate(accountProvider);
      for (final id in [draft.accountId, ?draft.targetAccountId]) {
        ref.invalidate(transactionProvider(id));
      }
    }
    return isFound;
  }

  List<Transaction> _newestFirst(List<Transaction> transactions) {
    return [...transactions]..sort((a, b) {
      final aDate = a.date;
      final bDate = b.date;
      if (aDate == null || bDate == null || aDate == bDate) return b.id.compareTo(a.id);
      return bDate.compareTo(aDate);
    });
  }
}

@riverpod
class TransactionNotifier extends _$TransactionNotifier {
  @override
  FutureOr<List<Transaction>> build(int accountId) async {
    final repository = ref.watch(transactionRepositoryProvider);
    return await repository.getListByAccount(accountId);
  }

  Future<void> createTransaction({
    required TransactionType type,
    required int amount,
    required Currency currency,
    int? categoryId,
    int? targetAccountId,
    int? targetAmount,
    Currency? targetCurrency,
    String? description,
    DateTime? occurredAt,
  }) {
    return _mutate(
      accountIds: [targetAccountId],
      request: (repository) async {
        await repository.create(
          type: type,
          amount: amount,
          accountId: accountId,
          currency: currency,
          categoryId: categoryId,
          targetAccountId: targetAccountId,
          targetAmount: targetAmount,
          targetCurrency: targetCurrency,
          description: description,
          occurredAt: occurredAt,
        );
        await ref.read(accountRepositoryProvider).saveLastUsedId(accountId);
      },
    );
  }

  /// [previous] is the record before the change. It may come from another account.
  Future<void> updateTransaction({
    required Transaction previous,
    required TransactionType type,
    required int amount,
    required Currency currency,
    int? categoryId,
    int? targetAccountId,
    int? targetAmount,
    Currency? targetCurrency,
    String? description,
    DateTime? occurredAt,
  }) {
    return _mutate(
      accountIds: [targetAccountId, previous.accountId, previous.targetAccountId],
      request: (repository) => repository.update(
        id: previous.id,
        previous: previous,
        type: type,
        amount: amount,
        accountId: accountId,
        currency: currency,
        categoryId: categoryId,
        targetAccountId: targetAccountId,
        targetAmount: targetAmount,
        targetCurrency: targetCurrency,
        description: description,
        occurredAt: occurredAt,
      ),
    );
  }

  Future<void> deleteTransaction(Transaction transaction) {
    return _mutate(
      accountIds: [transaction.accountId, transaction.targetAccountId],
      request: (repository) => repository.delete(transaction),
    );
  }

  /// Sends the change and reloads every list it touches: this account and [accountIds].
  Future<void> _mutate({
    required List<int?> accountIds,
    required Future<void> Function(TransactionRepository repository) request,
  }) async {
    // On the home screen nobody listens to this provider. Without the link it is disposed during the request,
    // and a saved transaction looks like a failure.
    final link = ref.keepAlive();
    try {
      await request(ref.read(transactionRepositoryProvider));

      ref.invalidate(accountProvider);
      ref.invalidate(familyTransactionProvider);
      for (final id in accountIds.nonNulls.toSet()) {
        if (id != accountId) ref.invalidate(transactionProvider(id));
      }
      ref.invalidateSelf();
    } finally {
      link.close();
    }
  }
}
