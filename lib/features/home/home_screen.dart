import 'dart:math' as math;

import 'package:family_budget/core/services/notification_service.dart';
import 'package:family_budget/features/account/providers/account_pod.dart';
import 'package:family_budget/features/account/models/account_type.dart';
import 'package:family_budget/features/account/widgets/account_list.dart';
import 'package:family_budget/features/account/widgets/account_type_badge.dart';
import 'package:family_budget/features/account/widgets/create_or_edit_account_sheet.dart';
import 'package:family_budget/features/transaction/providers/transaction_pod.dart';
import 'package:family_budget/features/transaction/widgets/recent_transactions.dart';
import 'package:family_budget/shared/themes/app_colors.dart';
import 'package:family_budget/shared/widgets/connection_error_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const _twoColumnMinWidth = 840.0;
  static const _oneColumnMaxWidth = 600.0;
  static const _twoColumnMaxWidth = 1080.0;

  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();
    // Another family member may have added something while the app was in the background.
    _lifecycleListener = AppLifecycleListener(onResume: () => _refresh(isSilent: true));
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  Future<void> _refresh({bool isSilent = false}) async {
    try {
      await Future.wait([
        ref.read(accountProvider.notifier).refresh(),
        if (ref.exists(familyTransactionProvider)) ref.read(familyTransactionProvider.notifier).refresh(),
      ]);
    } catch (_) {
      // The repository has already logged the error, and the previous data stays on the screen.
      if (isSilent || !mounted) return;
      ref
          .read(notificationServiceProvider)
          .showError(context: context, title: 'Не вдалося оновити', description: 'Перевір інтернет і спробуй ще раз');
    }
  }

  @override
  Widget build(BuildContext context) {
    final accountsState = ref.watch(accountProvider);

    return RefreshIndicator(
      onRefresh: _refresh,
      child: SafeArea(
        top: false,
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            // The transactions load together with the accounts, so the sections do not appear one after another.
            final hasSections = accountsState.when(
              data: (accounts) => accounts.isNotEmpty,
              error: (_, _) => false,
              loading: () => true,
            );
            final isTwoColumn = hasSections && constraints.maxWidth >= _twoColumnMinWidth;
            // On a wide screen the amounts would end up too far from the names.
            final contentWidth = isTwoColumn ? _twoColumnMaxWidth : _oneColumnMaxWidth;
            final sidePadding = math.max(16.0, (constraints.maxWidth - contentWidth) / 2);

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              // The bottom padding keeps the last row clear of the floating button.
              padding: EdgeInsets.fromLTRB(sidePadding, 8, sidePadding, 96),
              children: accountsState.when(
                data: (accounts) => accounts.isEmpty
                    ? const [_NoAccounts()]
                    : _sections(
                        isTwoColumn: isTwoColumn,
                        accounts: AccountList(
                          accounts: accounts,
                          onTap: (account) => context.push('/transactions', extra: account),
                        ),
                      ),
                error: (_, _) => [
                  ConnectionErrorView(isLoading: accountsState.isLoading, onRetry: () => ref.invalidate(accountProvider)),
                ],
                loading: () => _sections(isTwoColumn: isTwoColumn, accounts: const _AccountsPlaceholder()),
              ),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _sections({required bool isTwoColumn, required Widget accounts}) {
    final accountSection = _Section(title: 'Рахунки', child: accounts);
    const transactionSection = _Section(title: 'Останні операції', child: RecentTransactions());

    if (!isTwoColumn) return [accountSection, const SizedBox(height: 24), transactionSection];
    return [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: accountSection),
          const SizedBox(width: 24),
          const Expanded(child: transactionSection),
        ],
      ),
    ];
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The title is quieter than the balances and starts on the same line as the row badges.
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
        ),
        child,
      ],
    );
  }
}

class _NoAccounts extends StatelessWidget {
  const _NoAccounts();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 48),
      child: Column(
        children: [
          ExcludeSemantics(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 12,
              children: [for (final type in AccountType.values) AccountTypeBadge(type: type, size: 56)],
            ),
          ),
          const SizedBox(height: 24),
          Text('Рахунків ще немає', textAlign: TextAlign.center, style: textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            'Додай готівку, картку або банківський рахунок. Після цього можна записувати витрати й доходи.',
            textAlign: TextAlign.center,
            style: textTheme.bodyLarge,
          ),
          const SizedBox(height: 24),
          FilledButton(onPressed: () => showAccountSheet(context), child: const Text('Додати рахунок')),
        ],
      ),
    );
  }
}

/// The same surface as the real list has, so the screen does not jump after loading.
class _AccountsPlaceholder extends StatelessWidget {
  const _AccountsPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Завантаження рахунків',
      child: Card(
        margin: EdgeInsets.zero,
        color: Theme.of(context).colorScheme.moneySurface,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              for (final nameWidth in const [96.0, 128.0, 80.0])
                SizedBox(
                  height: 60,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        const _PlaceholderBar(width: 40, height: 40),
                        const SizedBox(width: 12),
                        _PlaceholderBar(width: nameWidth, height: 12),
                        const Spacer(),
                        const _PlaceholderBar(width: 88, height: 16),
                      ],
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

class _PlaceholderBar extends StatelessWidget {
  const _PlaceholderBar({required this.width, required this.height});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.onMoneySurface.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(height / 2),
      ),
      child: SizedBox(width: width, height: height),
    );
  }
}
