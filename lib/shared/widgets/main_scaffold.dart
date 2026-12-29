import 'package:family_budget/features/account/providers/account_pod.dart';
import 'package:family_budget/features/account/widgets/create_or_edit_account_sheet.dart';
import 'package:family_budget/features/family/providers/family_pod.dart';
import 'package:family_budget/features/transaction/models/transaction_type.dart';
import 'package:family_budget/features/transaction/widgets/create_or_edit_transaction_sheet.dart';
import 'package:family_budget/shared/widgets/app_drawer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class MainScaffold extends ConsumerStatefulWidget {
  const MainScaffold({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends ConsumerState<MainScaffold> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _isDrawerOpen = false;

  void _onTap(int index) {
    widget.navigationShell.goBranch(index, initialLocation: index == widget.navigationShell.currentIndex);
  }

  String _getTitle(int index) {
    switch (index) {
      case 0:
        return ref.watch(familyProvider).value?.name ?? 'Головна';
      case 1:
        return 'Бюджет';
      case 2:
        return 'Цілі';
      case 3:
        return 'Навчання';
      default:
        return '';
    }
  }

  void _addExpense() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => const CreateOrEditTransactionSheet(initialType: TransactionType.expense),
    );
  }

  @override
  Widget build(BuildContext context) {
    // A transaction needs an account, so the first step is to create one.
    final hasNoAccounts = ref.watch(accountProvider).value?.isEmpty ?? false;

    // Android closes the app on Back while the drawer is open unless the route blocks it.
    return PopScope(
      canPop: !_isDrawerOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _scaffoldKey.currentState?.closeDrawer();
      },
      child: Scaffold(
        key: _scaffoldKey,
        appBar: AppBar(title: Text(_getTitle(widget.navigationShell.currentIndex)), centerTitle: true),
        drawer: const AppDrawer(),
        onDrawerChanged: (isOpen) => setState(() => _isDrawerOpen = isOpen),
        body: widget.navigationShell,
        floatingActionButton: FloatingActionButton(
          onPressed: hasNoAccounts ? () => showAccountSheet(context) : _addExpense,
          tooltip: hasNoAccounts ? 'Додати рахунок' : 'Додати витрату',
          child: const Icon(Icons.add, size: 32),
        ),
        // In the center the button does not cover the amounts on the right.
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        bottomNavigationBar: NavigationBar(
          selectedIndex: widget.navigationShell.currentIndex,
          onDestinationSelected: _onTap,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.account_balance_wallet_outlined),
              selectedIcon: Icon(Icons.account_balance_wallet),
              label: 'Головна',
            ),
            NavigationDestination(icon: Icon(Icons.pie_chart_outline), selectedIcon: Icon(Icons.pie_chart), label: 'Бюджет'),
            NavigationDestination(icon: Icon(Icons.track_changes_outlined), selectedIcon: Icon(Icons.track_changes), label: 'Цілі'),
            NavigationDestination(icon: Icon(Icons.school_outlined), selectedIcon: Icon(Icons.school), label: 'Навчання'),
          ],
        ),
      ),
    );
  }
}
