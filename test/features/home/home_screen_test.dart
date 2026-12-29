import 'dart:async';

import 'package:family_budget/core/utils/talker_pod.dart';
import 'package:family_budget/features/account/models/account.dart';
import 'package:family_budget/features/account/models/account_type.dart';
import 'package:family_budget/features/account/models/currency.dart';
import 'package:family_budget/features/account/repository/account_repository.dart';
import 'package:family_budget/features/auth/models/user.dart';
import 'package:family_budget/features/auth/providers/auth_provider.dart';
import 'package:family_budget/features/category/models/category.dart';
import 'package:family_budget/features/category/providers/category_pod.dart';
import 'package:family_budget/features/family/models/family.dart';
import 'package:family_budget/features/family/models/role.dart';
import 'package:family_budget/features/family/providers/family_pod.dart';
import 'package:family_budget/features/home/home_screen.dart';
import 'package:family_budget/features/transaction/models/transaction.dart';
import 'package:family_budget/features/transaction/models/transaction_type.dart';
import 'package:family_budget/features/transaction/repository/transaction_repository.dart';
import 'package:family_budget/shared/themes/app_colors.dart';
import 'package:family_budget/shared/widgets/arrival_highlight.dart';
import 'package:family_budget/shared/widgets/main_scaffold.dart';
import 'package:family_budget/shared/widgets/tone_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:talker/talker.dart';

class MockAccountRepository extends Mock implements AccountRepository {}

class MockTransactionRepository extends Mock implements TransactionRepository {}

void main() {
  late MockAccountRepository accountRepository;
  late MockTransactionRepository transactionRepository;

  const me = User(id: 1, name: 'Олена');
  const partner = User(id: 2, name: 'Андрій');
  const family = Family(id: 11, name: 'Коваленки', role: Role.owner, owner: me, users: [me, partner]);

  Account account(int id, {String name = 'Готівка', bool isPersonal = false, int balance = 237000}) =>
      Account(id: id, name: name, type: AccountType.cash, currency: Currency.uah, balance: balance, isPersonal: isPersonal);

  Transaction expense(int id, {int userId = 2, int amount = 5000}) => Transaction(
    id: id,
    userId: userId,
    type: TransactionType.expense,
    amount: amount,
    currency: Currency.uah,
    accountId: 1,
    createdAt: DateTime(2026, 1, id),
  );

  setUp(() {
    accountRepository = MockAccountRepository();
    transactionRepository = MockTransactionRepository();
    when(() => accountRepository.getList()).thenAnswer((_) async => [account(1)]);
    when(() => transactionRepository.getList()).thenAnswer((_) async => [expense(1)]);
  });

  Future<void> pumpHome(WidgetTester tester, {double textScale = 1, Size size = const Size(411, 923)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    StatefulShellBranch branch(String path, Widget child) =>
        StatefulShellBranch(routes: [GoRoute(path: path, builder: (_, _) => child)]);

    final router = GoRouter(
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => MainScaffold(navigationShell: shell),
          branches: [
            branch('/', const HomeScreen()),
            branch('/budget', const SizedBox()),
            branch('/goals', const SizedBox()),
            branch('/academy', const SizedBox()),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          talkerProvider.overrideWithValue(Talker(settings: TalkerSettings(useConsoleLogs: false))),
          accountRepositoryProvider.overrideWithValue(accountRepository),
          transactionRepositoryProvider.overrideWithValue(transactionRepository),
          currentUserProvider.overrideWithValue(me),
          familyProvider.overrideWithBuild((_, _) => family),
          categoryProvider.overrideWithBuild((_, _) => []),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('показує назву сім\'ї, рахунки та автора останньої операції', (tester) async {
    await pumpHome(tester);

    expect(find.text('Коваленки'), findsOneWidget);
    expect(find.text('Готівка · спільний'), findsOneWidget);
    expect(find.textContaining('Андрій · Готівка'), findsOneWidget);
  });

  testWidgets('показує п\'ять найновіших операцій, найновіша перша', (tester) async {
    when(() => transactionRepository.getList()).thenAnswer((_) async => [for (var i = 1; i <= 7; i++) expense(i, amount: i * 100)]);
    await pumpHome(tester);

    expect(find.textContaining('Андрій'), findsNWidgets(5));
    expect(find.textContaining('−2,00'), findsNothing);
    expect(tester.getTopLeft(find.textContaining('−7,00')).dy, lessThan(tester.getTopLeft(find.textContaining('−6,00')).dy));
  });

  testWidgets('переказ із прихованого рахунку показує отримувача та отриману суму', (tester) async {
    when(() => transactionRepository.getList()).thenAnswer(
      (_) async => [
        expense(1).copyWith(type: TransactionType.transfer, accountId: 99, targetAccountId: 1, amount: 1000, targetAmount: 41000, targetCurrency: Currency.uah),
      ],
    );
    await pumpHome(tester);

    expect(find.text('Вхідний переказ'), findsOneWidget);
    expect(find.textContaining('Андрій · Готівка'), findsOneWidget);
    expect(find.textContaining('+410,00'), findsOneWidget);
  });

  testWidgets('групує операції за днями', (tester) async {
    when(() => transactionRepository.getList()).thenAnswer(
      (_) async => [expense(1), expense(2), expense(3).copyWith(createdAt: DateTime(2026, 1, 2, 18, 30))],
    );
    await pumpHome(tester);

    expect(find.text('02.01.2026'), findsOneWidget);
    expect(find.text('01.01.2026'), findsOneWidget);
    expect(find.textContaining('18:30'), findsOneWidget);
  });

  testWidgets('довгий список рахунків згорнутий, а кнопка показує всі', (tester) async {
    when(() => accountRepository.getList()).thenAnswer((_) async => [for (var i = 1; i <= 6; i++) account(i, name: 'Рахунок №$i')]);
    await pumpHome(tester);

    expect(find.text('Рахунок №4'), findsOneWidget);
    expect(find.text('Рахунок №5'), findsNothing);

    await tester.tap(find.text('Усі рахунки (6)'));
    await tester.pumpAndSettle();
    expect(find.text('Рахунок №6'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Останні операції'), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Згорнути'));
    await tester.pumpAndSettle();
    expect(find.text('Рахунок №5'), findsNothing);
    expect(find.text('Усі рахунки (6)'), findsOneWidget);
  });

  testWidgets('п\'ять рахунків видно без згортання', (tester) async {
    when(() => accountRepository.getList()).thenAnswer((_) async => [for (var i = 1; i <= 5; i++) account(i, name: 'Рахунок №$i')]);
    await pumpHome(tester);

    expect(find.text('Рахунок №5'), findsOneWidget);
    expect(find.textContaining('Усі рахунки'), findsNothing);
  });

  testWidgets('на широкому екрані операції стоять поруч із рахунками', (tester) async {
    await pumpHome(tester, size: const Size(1000, 760));

    final accountsTitle = tester.getTopLeft(find.text('Рахунки'));
    final transactionsTitle = tester.getTopLeft(find.text('Останні операції'));
    expect(transactionsTitle.dy, accountsTitle.dy);
    expect(transactionsTitle.dx, greaterThan(accountsTitle.dx));
  });

  testWidgets('велика сума на вузькому екрані переходить під назву рахунку', (tester) async {
    when(() => accountRepository.getList()).thenAnswer(
      (_) async => [account(1, name: 'Каса', balance: 100), account(2, name: 'Відпустка', balance: 123456789)],
    );
    // У тестовому шрифті кожна літера квадратна, тому екран ширший за справжній вузький телефон.
    await pumpHome(tester, size: const Size(480, 900));

    final small = tester.getTopLeft(find.textContaining('1,00'));
    final large = tester.getTopLeft(find.textContaining('567,89'));
    expect(small.dx, greaterThan(tester.getTopRight(find.text('Каса')).dx));
    expect(large.dx, tester.getTopLeft(find.text('Відпустка')).dx);
    expect(large.dy, greaterThan(tester.getBottomLeft(find.text('Відпустка')).dy));
  });

  testWidgets('операції завантажуються одночасно з рахунками', (tester) async {
    final accounts = Completer<List<Account>>();
    when(() => accountRepository.getList()).thenAnswer((_) => accounts.future);
    await pumpHome(tester);

    expect(find.bySemanticsLabel('Завантаження рахунків'), findsOneWidget);
    expect(find.textContaining('Андрій'), findsOneWidget);

    accounts.complete([account(1)]);
    await tester.pumpAndSettle();
    expect(find.text('Готівка · спільний'), findsOneWidget);
  });

  testWidgets('операція показує колір своєї категорії', (tester) async {
    when(() => transactionRepository.getList()).thenAnswer(
      (_) async => [expense(1).copyWith(category: const Category(id: 6, name: 'Кава', color: '#4CAF50'))],
    );
    await pumpHome(tester);

    final badge = tester.widget<ToneBadge>(find.byType(ToneBadge).last);
    expect(badge.tone, toneOf(const Color(0xFF4CAF50), Brightness.light));
  });

  testWidgets('диктор називає тип операції', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpHome(tester);

    expect(find.bySemanticsLabel(RegExp('Витрата')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('кнопка «+» відкриває форму витрати', (tester) async {
    await pumpHome(tester);

    await tester.tap(find.byTooltip('Додати витрату'));
    await tester.pumpAndSettle();

    expect(find.text('Нова операція'), findsOneWidget);
    expect(find.text('Додати витрату'), findsOneWidget);
  });

  testWidgets('без рахунків пропонує створити перший', (tester) async {
    when(() => accountRepository.getList()).thenAnswer((_) async => []);
    await pumpHome(tester);

    expect(find.byTooltip('Додати рахунок'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Додати рахунок'));
    await tester.pumpAndSettle();

    expect(find.text('Новий рахунок'), findsOneWidget);
  });

  testWidgets('помилка не показує технічний текст, а повтор завантажує рахунки', (tester) async {
    when(() => accountRepository.getList()).thenAnswer((_) async => throw Exception('SocketException'));
    await pumpHome(tester);

    expect(find.textContaining('SocketException'), findsNothing);

    when(() => accountRepository.getList()).thenAnswer((_) async => [account(1)]);
    await tester.tap(find.text('Повторити'));
    await tester.pumpAndSettle();

    expect(find.text('Готівка · спільний'), findsOneWidget);
  });

  testWidgets('жест оновлення показує зміни партнера', (tester) async {
    await pumpHome(tester);
    when(() => accountRepository.getList(refresh: true)).thenAnswer((_) async => [account(1, name: 'Спільна готівка')]);
    when(() => transactionRepository.getList(refresh: true)).thenAnswer((_) async => [expense(1), expense(2)]);

    await tester.fling(find.text('Рахунки'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    expect(find.text('Спільна готівка'), findsOneWidget);
    expect(find.textContaining('Андрій'), findsNWidgets(2));
  });

  group('зміни після оновлення', () {
    Future<void> resume(WidgetTester tester) async {
      for (final state in [AppLifecycleState.inactive, AppLifecycleState.resumed]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump();
      await tester.pump();
    }

    List<bool> newRows(WidgetTester tester) =>
        tester.widgetList<ArrivalHighlight>(find.byType(ArrivalHighlight)).map((row) => row.isNew).toList();

    setUp(() {
      when(() => accountRepository.getList(refresh: true)).thenAnswer((_) async => [account(1, balance: 100000)]);
      when(() => transactionRepository.getList(refresh: true)).thenAnswer((_) async => [expense(1), expense(2)]);
    });

    testWidgets('виділяється лише операція, якої ще не було', (tester) async {
      await pumpHome(tester);
      expect(newRows(tester), [false]);

      await resume(tester);
      expect(newRows(tester), [true, false]);

      final newRow = find.byType(ArrivalHighlight).first;
      final startHeight = tester.getSize(newRow).height;
      await tester.pumpAndSettle();
      expect(tester.getSize(newRow).height, greaterThan(startHeight));

      await resume(tester);
      await tester.pumpAndSettle();
      expect(newRows(tester), [false, false]);
    });

    testWidgets('баланс перелічується до нової суми', (tester) async {
      await pumpHome(tester);
      expect(find.textContaining(RegExp(r'^2.370,00')), findsOneWidget);

      await resume(tester);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.textContaining(RegExp(r'^2.370,00')), findsNothing);
      expect(find.textContaining(RegExp(r'^1.000,00')), findsNothing);

      await tester.pumpAndSettle();
      expect(find.textContaining(RegExp(r'^1.000,00')), findsOneWidget);
    });

    testWidgets('без системних анімацій довгий список рахунків розгортається', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      when(() => accountRepository.getList()).thenAnswer((_) async => [for (var i = 1; i <= 6; i++) account(i, name: 'Рахунок №$i')]);
      await pumpHome(tester);

      await tester.tap(find.text('Усі рахунки (6)'));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Рахунок №6'), findsOneWidget);
    });

    testWidgets('без системних анімацій баланс і рядок з\'являються одразу', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await pumpHome(tester);

      await resume(tester);
      await tester.pump();
      expect(find.textContaining(RegExp(r'^1.000,00')), findsOneWidget);
      final rows = find.byType(ArrivalHighlight);
      expect(tester.getSize(rows.first).height, tester.getSize(rows.last).height);
    });
  });

  testWidgets('повернення в застосунок оновлює дані, а помилка залишає попередні', (tester) async {
    await pumpHome(tester);
    when(() => accountRepository.getList(refresh: true)).thenAnswer((_) async => throw Exception('offline'));
    when(() => transactionRepository.getList(refresh: true)).thenAnswer((_) async => throw Exception('offline'));

    for (final state in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();

    verify(() => accountRepository.getList(refresh: true)).called(1);
    expect(find.text('Готівка · спільний'), findsOneWidget);
  });

  testWidgets('оновлення рахунків не ламає відкриту форму транзакції', (tester) async {
    await pumpHome(tester);
    await tester.tap(find.byTooltip('Додати витрату'));
    await tester.pumpAndSettle();
    when(() => accountRepository.getList(refresh: true)).thenAnswer((_) async => [account(3, name: 'Нова картка')]);
    when(() => transactionRepository.getList(refresh: true)).thenAnswer((_) async => []);

    for (final state in [AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Нова картка'), findsWidgets);
  });

  testWidgets('«Назад» закриває меню, а не застосунок', (tester) async {
    await pumpHome(tester);
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.byType(Drawer), findsOneWidget);

    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();

    expect(find.byType(Drawer), findsNothing);
    expect(find.text('Коваленки'), findsOneWidget);
  });

  testWidgets('зміну сім\'ї можна скасувати', (tester) async {
    await pumpHome(tester);
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('змінити сім\'ю'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Скасувати'));
    await tester.pumpAndSettle();

    expect(find.byType(Drawer), findsOneWidget);
    expect(find.text('Коваленки'), findsWidgets);
  });

  testWidgets('довгі назви, багато рахунків і великий шрифт не ламають екран', (tester) async {
    when(() => accountRepository.getList()).thenAnswer(
      (_) async => [
        for (var i = 1; i <= 20; i++) account(i, name: 'Дуже довга назва спільного рахунку на відпустку $i', balance: 123456789),
      ],
    );
    await pumpHome(tester, textScale: 2);
    expect(tester.takeException(), isNull);

    await tester.scrollUntilVisible(find.text('Останні операції'), 400, scrollable: find.byType(Scrollable).first);
    expect(tester.takeException(), isNull);
  });
}
