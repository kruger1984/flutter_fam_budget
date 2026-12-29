import 'package:family_budget/features/account/manage_account_screen.dart';
import 'package:family_budget/features/category/manage_category_screen.dart';
import 'package:family_budget/features/family/family_gate_screen.dart';
import 'package:family_budget/features/family/family_unavailable_screen.dart';
import 'package:family_budget/features/family/models/famil_exception.dart';
import 'package:family_budget/features/family/providers/family_pod.dart';
import 'package:family_budget/features/home/home_screen.dart';
import 'package:family_budget/features/home/place_holder_screen.dart';
import 'package:family_budget/features/transaction/transaction_screen.dart';
import 'package:family_budget/shared/widgets/main_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../features/account/models/account.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/payment/payment_screen.dart';
import '../../features/payment/thanks_screen.dart';

part 'router_pod.g.dart';

@riverpod
GoRouter router(Ref ref) {
  // Selected values do not change while a sign-in is running or fails, so the router
  // is not recreated and the login screen stays mounted to show the error.
  final session = ref.watch(authProvider.select((auth) => auth.value));
  final isRestoringSession = ref.watch(authProvider.select((auth) => auth.isLoading && !auth.hasValue && !auth.hasError));
  final familyState = ref.watch(familyProvider);

  return GoRouter(
    initialLocation: '/',
    debugLogDiagnostics: true,
    redirect: (context, state) {
      final isLoggingIn = state.matchedLocation == '/login';
      final isAtGate = state.matchedLocation == '/gate';
      final isUnavailable = state.matchedLocation == '/unavailable';
      final isPayment = state.matchedLocation.startsWith('/payment');

      if (isRestoringSession) return null;

      if (session == null) return isLoggingIn ? null : '/login';

      if (isLoggingIn) return '/';

      // Checked before isLoading: the error is kept while a retry is running.
      if (familyState.error is FamilyUnavailableException) return isUnavailable ? null : '/unavailable';

      if (familyState.isLoading) return null;

      final family = familyState.asData?.value;

      if (family == null) return (isAtGate || isPayment) ? null : '/gate';

      if (isAtGate || isUnavailable) return '/';

      return null;
    },

    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/gate', builder: (context, state) => const FamilyGateScreen()),
      GoRoute(path: '/unavailable', builder: (context, state) => const FamilyUnavailableScreen()),
      GoRoute(path: '/payment', builder: (context, state) => const PaymentScreen()),
      GoRoute(
        path: '/payment/thanks',
        builder: (context, state) {
          final message = state.extra as String? ?? 'Дякуємо за покупку!';
          return ThanksScreen(message: message);
        },
      ),
      GoRoute(
        path: '/manage-accounts',
        builder: (context, state) => const ManageAccountsScreen(),
      ),
      GoRoute(
        path: '/manage-categories',
        builder: (context, state) => const ManageCategoriesScreen(),
      ),
      GoRoute(
        path: '/transactions',
        builder: (context, state) {
          final account = state.extra as Account;
          return TransactionScreen(account: account);
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: '/', builder: (context, state) => const HomeScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/budget', builder: (context, state) => const PlaceholderScreen(title: 'Бюджет та аналітика', description: 'Тут буде видно, на що йдуть гроші сім\'ї.'))],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/goals', builder: (context, state) => const PlaceholderScreen(title: 'Цілі та планування', description: 'Тут можна буде разом відкладати на спільні цілі.'))],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/academy', builder: (context, state) => const PlaceholderScreen(title: 'Академія', description: 'Тут будуть матеріали з фінансової грамотності.'))],
          ),
        ],
      ),
    ],

    errorBuilder: (context, state) => Scaffold(body: Center(child: Text('Сторінку не знайдено: ${state.error}'))),
  );
}
