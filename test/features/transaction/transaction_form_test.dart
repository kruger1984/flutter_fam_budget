import 'dart:async';

import 'package:family_budget/core/api/api_exception.dart';
import 'package:family_budget/core/services/notification_service.dart';
import 'package:family_budget/core/utils/talker_pod.dart';
import 'package:family_budget/features/account/models/account.dart';
import 'package:family_budget/features/account/models/account_type.dart';
import 'package:family_budget/features/account/models/currency.dart';
import 'package:family_budget/features/account/repository/account_repository.dart';
import 'package:family_budget/features/category/models/category.dart';
import 'package:family_budget/features/category/models/category_type.dart';
import 'package:family_budget/features/category/repository/category_repository.dart';
import 'package:family_budget/features/transaction/models/transaction.dart';
import 'package:family_budget/features/transaction/models/transaction_type.dart';
import 'package:family_budget/features/transaction/repository/transaction_repository.dart';
import 'package:family_budget/features/transaction/transaction_screen.dart';
import 'package:family_budget/features/transaction/widgets/create_or_edit_transaction_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:talker/talker.dart';

class MockAccountRepository extends Mock implements AccountRepository {}

class MockCategoryRepository extends Mock implements CategoryRepository {}

class MockTransactionRepository extends Mock implements TransactionRepository {}

class FakeNotificationService extends Fake implements NotificationService {
  final messages = <String>[];

  @override
  void showSuccess({required BuildContext context, required String title, String? description}) => messages.add(title);
}

void main() {
  late MockAccountRepository accountRepository;
  late MockCategoryRepository categoryRepository;
  late MockTransactionRepository transactionRepository;
  late FakeNotificationService notifications;

  const cash = Account(id: 1, name: 'Готівка', type: AccountType.cash, currency: Currency.uah, balance: 237000, isPersonal: false);
  const card = Account(id: 2, name: 'Картка', type: AccountType.card, currency: Currency.uah, balance: 500000, isPersonal: false);
  const dollars = Account(id: 3, name: 'Готівка', type: AccountType.cash, currency: Currency.usd, balance: 5000, isPersonal: true);
  const categories = [
    Category(id: 10, name: 'Їжа', children: [
      Category(id: 11, name: 'Продукти', parentId: 10),
      Category(id: 12, name: 'Кафе', parentId: 10),
    ]),
    Category(id: 40, name: 'Зарплата', type: CategoryType.income),
  ];
  const expense = Transaction(
    id: 5,
    userId: 1,
    type: TransactionType.expense,
    amount: 125000,
    currency: Currency.uah,
    accountId: 2,
    categoryId: 11,
    category: Category(id: 11, name: 'Продукти', parentId: 10),
  );

  setUpAll(() {
    registerFallbackValue(TransactionType.expense);
    registerFallbackValue(Currency.uah);
    registerFallbackValue(expense);
  });

  setUp(() {
    accountRepository = MockAccountRepository();
    categoryRepository = MockCategoryRepository();
    transactionRepository = MockTransactionRepository();
    notifications = FakeNotificationService();
    when(() => accountRepository.getList()).thenAnswer((_) async => [cash, card, dollars]);
    when(() => accountRepository.getLastUsedId()).thenAnswer((_) async => null);
    when(() => accountRepository.saveLastUsedId(any())).thenAnswer((_) async {});
    when(() => categoryRepository.getList()).thenAnswer((_) async => categories);
    when(() => transactionRepository.getList()).thenAnswer((_) async => []);
    when(() => transactionRepository.getListByAccount(any())).thenAnswer((_) async => [expense]);
  });

  Future<Transaction> create() => transactionRepository.create(
    type: any(named: 'type'),
    amount: any(named: 'amount'),
    accountId: any(named: 'accountId'),
    currency: any(named: 'currency'),
    categoryId: any(named: 'categoryId'),
    targetAccountId: any(named: 'targetAccountId'),
    targetAmount: any(named: 'targetAmount'),
    targetCurrency: any(named: 'targetCurrency'),
    description: any(named: 'description'),
    occurredAt: any(named: 'occurredAt'),
  );

  Future<Transaction> update({int? accountId}) => transactionRepository.update(
    id: any(named: 'id'),
    previous: any(named: 'previous'),
    type: any(named: 'type'),
    amount: any(named: 'amount'),
    accountId: accountId ?? any(named: 'accountId'),
    currency: any(named: 'currency'),
    categoryId: any(named: 'categoryId'),
    targetAccountId: any(named: 'targetAccountId'),
    targetAmount: any(named: 'targetAmount'),
    targetCurrency: any(named: 'targetCurrency'),
    description: any(named: 'description'),
    occurredAt: any(named: 'occurredAt'),
  );

  Future<void> pumpApp(WidgetTester tester, Widget home, {Size size = const Size(480, 1000), double textScale = 1}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          talkerProvider.overrideWithValue(Talker(settings: TalkerSettings(useConsoleLogs: false))),
          notificationServiceProvider.overrideWithValue(notifications),
          accountRepositoryProvider.overrideWithValue(accountRepository),
          categoryRepositoryProvider.overrideWithValue(categoryRepository),
          transactionRepositoryProvider.overrideWithValue(transactionRepository),
        ],
        child: MaterialApp(home: home),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Opens the form as the home screen does: nobody listens to the transactions of an account.
  Future<void> openForm(
    WidgetTester tester, {
    Transaction? transaction,
    TransactionType type = TransactionType.expense,
    Size size = const Size(480, 1000),
    double textScale = 1,
    bool settle = true,
  }) async {
    final home = Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () => showTransactionSheet(context, transaction: transaction, type: type),
          child: const Text('відкрити'),
        ),
      ),
    );
    await pumpApp(tester, home, size: size, textScale: textScale);
    await tester.tap(find.text('відкрити'));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);
  Finder form() => find.byType(CreateOrEditTransactionSheet);
  FilledButton saveButton(WidgetTester tester) => tester.widget<FilledButton>(find.byType(FilledButton));

  Future<void> pick(WidgetTester tester, String current, String option) async {
    await tester.ensureVisible(find.text(current).first);
    await tester.tap(find.text(current).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(option).last);
    await tester.pumpAndSettle();
  }

  Future<void> fillExpense(WidgetTester tester) async {
    await tester.enterText(field('Сума'), '100');
    await pick(tester, 'Не обрано', 'Продукти');
  }

  testWidgets('збережена з головної витрата не виглядає як помилка', (tester) async {
    await openForm(tester);
    when(create).thenAnswer((_) => Future.delayed(const Duration(milliseconds: 800), () => expense));
    await fillExpense(tester);

    await tester.tap(find.text('Додати витрату'));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.pumpAndSettle();

    verify(create).called(1);
    expect(tester.takeException(), isNull);
    expect(notifications.messages, ['Витрату додано']);
    expect(form(), findsNothing);
  });

  testWidgets('форма з екрана рахунку пише в цей рахунок', (tester) async {
    when(create).thenAnswer((_) async => expense);
    await pumpApp(tester, const TransactionScreen(account: card), size: const Size(800, 1000));
    await tester.tap(find.text('Витрата'));
    await tester.pumpAndSettle();
    await fillExpense(tester);
    await tester.tap(find.text('Додати витрату'));
    await tester.pumpAndSettle();

    verify(
      () => transactionRepository.create(
        type: TransactionType.expense,
        amount: 10000,
        accountId: 2,
        currency: Currency.uah,
        categoryId: 11,
        description: '',
      ),
    ).called(1);
  });

  testWidgets('однойменні рахунки відрізняються валютою, балансом і власником', (tester) async {
    await openForm(tester);
    expect(find.textContaining(RegExp(r'^2.370,00.₴ · спільний$')), findsOneWidget);

    await tester.tap(find.text('Готівка'));
    await tester.pumpAndSettle();

    expect(find.textContaining(RegExp(r'^50,00.\$$')), findsOneWidget);
    expect(find.text('Готівка · особистий'), findsOneWidget);
  });

  testWidgets('порожня, нульова та незрозуміла суми не зберігаються', (tester) async {
    await openForm(tester);
    await pick(tester, 'Не обрано', 'Продукти');

    for (final MapEntry(key: text, value: error) in {
      '': 'Введи суму',
      '0': 'Сума має бути більшою за нуль',
      '1,250': 'Не схоже на суму. Приклад: 1250,50',
    }.entries) {
      await tester.enterText(field('Сума'), '');
      await tester.enterText(field('Сума'), text);
      await tester.tap(find.text('Додати витрату'));
      await tester.pumpAndSettle();
      expect(find.text(error), findsOneWidget);
    }
    verifyNever(create);

    await tester.enterText(field('Сума'), '5');
    await tester.pump();
    expect(find.textContaining('Приклад'), findsNothing);
  });

  testWidgets('валюту видно ще до введення суми', (tester) async {
    await openForm(tester);
    expect(find.text('₴').hitTestable(), findsOneWidget);
  });

  testWidgets('помилка сервера лишає введене й не показує технічний текст', (tester) async {
    when(create).thenAnswer((_) async => throw ApiException('SQLSTATE[23000]', 500));
    await openForm(tester);
    await fillExpense(tester);
    await tester.tap(find.text('Додати витрату'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Сервер зараз не працює'), findsOneWidget);
    expect(find.textContaining('SQLSTATE'), findsNothing);
    expect(find.text('100'), findsOneWidget);
    expect(saveButton(tester).onPressed, isNotNull);
  });

  group('без відповіді сервера', () {
    final saved = expense.copyWith(id: 6, amount: 10000, accountId: 1);

    void answerList(List<Transaction>? list) => when(
      () => transactionRepository.getList(refresh: true),
    ).thenAnswer((_) async => list ?? (throw ApiException('offline', null)));

    setUp(() => when(create).thenAnswer((_) async => throw ApiException('timeout', null)));

    Future<void> submit(WidgetTester tester) async {
      await tester.tap(find.text('Додати витрату'));
      await tester.pumpAndSettle();
    }

    testWidgets('знайдений у списку запис вважається доданим', (tester) async {
      answerList([saved]);
      await openForm(tester);
      await fillExpense(tester);
      await submit(tester);

      expect(notifications.messages, ['Витрату додано']);
      expect(form(), findsNothing);
    });

    testWidgets('такий самий давніший запис не вважається новим', (tester) async {
      when(() => transactionRepository.getList()).thenAnswer((_) async => [saved]);
      answerList([saved]);
      await openForm(tester);
      await fillExpense(tester);
      await submit(tester);

      expect(find.textContaining('цього запису поки немає'), findsOneWidget);
      expect(notifications.messages, isEmpty);
    });

    testWidgets('повторна спроба спершу шукає запис і не створює дубль', (tester) async {
      answerList(null);
      await openForm(tester);
      await fillExpense(tester);
      await submit(tester);
      expect(find.textContaining('невідомо, чи запис збережено'), findsOneWidget);

      await submit(tester);
      verify(create).called(1);

      answerList([saved]);
      await submit(tester);
      verifyNever(create);
      expect(notifications.messages, ['Витрату додано']);
      expect(form(), findsNothing);
    });

    testWidgets('повторна спроба надсилає запис, якого в списку немає', (tester) async {
      answerList([]);
      await openForm(tester);
      await fillExpense(tester);
      await submit(tester);
      when(create).thenAnswer((_) async => saved);
      await submit(tester);

      verify(create).called(2);
      expect(form(), findsNothing);
    });

    testWidgets('змінений після збою запис не губиться', (tester) async {
      answerList(null);
      await openForm(tester);
      await fillExpense(tester);
      await submit(tester);

      answerList([saved]);
      await tester.enterText(field('Сума'), '200');
      await submit(tester);
      expect(find.textContaining(RegExp('Попередній запис на 100,00.₴ уже збережено')), findsOneWidget);
      verify(create).called(1);

      when(create).thenAnswer((_) async => saved);
      await submit(tester);
      verify(create).called(1);
      expect(form(), findsNothing);
    });
  });

  testWidgets('під час збереження поля не відкриваються, а форма потім закривається', (tester) async {
    final response = Completer<Transaction>();
    when(create).thenAnswer((_) => response.future);
    await openForm(tester);
    await fillExpense(tester);
    await tester.tap(find.text('Додати витрату'));
    await tester.pump();

    await tester.tap(find.text('Продукти'), warnIfMissed: false);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(tester.testTextInput.isVisible, isFalse);

    response.complete(expense);
    await tester.pumpAndSettle();
    expect(form(), findsNothing);
  });

  group('помилку видно над клавіатурою', () {
    for (final (size, textScale) in [(const Size(360, 740), 1.0), (const Size(360, 640), 1.3), (const Size(360, 740), 2.0)]) {
      testWidgets('категорія, ${size.height.toInt()} px, шрифт $textScale', (tester) async {
        tester.view.viewInsets = const FakeViewPadding(bottom: 290);
        await openForm(tester, size: size, textScale: textScale);
        await tester.enterText(field('Сума'), '100');
        await tester.tap(find.text('Додати витрату'));
        await tester.pumpAndSettle();

        expect(find.text('Обери категорію').hitTestable(), findsOneWidget);
        expect(tester.testTextInput.isVisible, isFalse);
      });
    }

    testWidgets('сума зарахування отримує фокус', (tester) async {
      tester.view.viewInsets = const FakeViewPadding(bottom: 290);
      await openForm(tester, type: TransactionType.transfer, size: const Size(360, 740));
      await tester.enterText(field('Сума'), '100');
      await pick(tester, 'Не обрано', 'Готівка · особистий');
      await tester.tap(find.text('Додати переказ'));
      await tester.pumpAndSettle();

      expect(find.text('Введи суму').hitTestable(), findsOneWidget);
      final input = find.descendant(of: field('Буде зараховано'), matching: find.byType(EditableText));
      expect(tester.widget<EditableText>(input).focusNode.hasFocus, isTrue);
    });
  });

  group('останній використаний рахунок', () {
    testWidgets('підставляється в новий запис і запам\'ятовується', (tester) async {
      when(() => accountRepository.getLastUsedId()).thenAnswer((_) async => 2);
      when(create).thenAnswer((_) async => expense);
      await openForm(tester);
      expect(find.text('Картка'), findsOneWidget);

      await fillExpense(tester);
      await tester.tap(find.text('Додати витрату'));
      await tester.pumpAndSettle();
      verify(() => accountRepository.saveLastUsedId(2)).called(1);
    });

    testWidgets('якщо його вже немає, береться перший', (tester) async {
      when(() => accountRepository.getLastUsedId()).thenAnswer((_) async => 99);
      await openForm(tester);
      expect(find.text('Готівка'), findsOneWidget);
      expect(find.textContaining('недоступний'), findsNothing);
    });
  });

  testWidgets('під час збереження форму не можна закрити чи надіслати двічі', (tester) async {
    final response = Completer<Transaction>();
    when(create).thenAnswer((_) => response.future);
    await openForm(tester);
    await fillExpense(tester);
    await tester.tap(find.text('Додати витрату'));
    await tester.pump();

    expect(saveButton(tester).onPressed, isNull);
    await tester.tapAt(const Offset(10, 10));
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 1));
    expect(form(), findsOneWidget);

    response.completeError(ApiException('offline', null));
    await tester.pumpAndSettle();
    expect(find.textContaining('Сервер не відповів'), findsOneWidget);
  });

  testWidgets('дотик повз форму питає, лише якщо щось введено', (tester) async {
    await openForm(tester);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(form(), findsNothing);

    await tester.tap(find.text('відкрити'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Сума'), '999');
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Продовжити запис'));
    await tester.pumpAndSettle();
    expect(find.text('999'), findsOneWidget);

    await tester.tap(find.byTooltip('Закрити'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Закрити'));
    await tester.pumpAndSettle();
    expect(form(), findsNothing);
  });

  testWidgets('видалення питає підтвердження', (tester) async {
    when(() => transactionRepository.delete(any())).thenAnswer((_) async {});
    await openForm(tester, transaction: expense);

    await tester.tap(find.text('Видалити запис'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Продукти, 1'), findsOneWidget);
    await tester.tap(find.text('Залишити'));
    await tester.pumpAndSettle();
    verifyNever(() => transactionRepository.delete(any()));

    await tester.tap(find.text('Видалити запис'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Видалити'));
    await tester.pumpAndSettle();
    verify(() => transactionRepository.delete(expense)).called(1);
    expect(form(), findsNothing);
  });

  testWidgets('запис, перенесений на інший рахунок, зникає зі списку старого', (tester) async {
    when(update).thenAnswer((_) async => expense.copyWith(accountId: 1));
    await pumpApp(tester, const TransactionScreen(account: card), size: const Size(800, 1000));
    await tester.tap(find.byTooltip('Редагувати операцію'));
    await tester.pumpAndSettle();
    expect(find.text('1250'), findsOneWidget);

    when(() => transactionRepository.getListByAccount(2)).thenAnswer((_) async => []);
    await pick(tester, 'Картка', 'Готівка · спільний');
    await tester.tap(find.text('Зберегти зміни'));
    await tester.pumpAndSettle();

    verify(() => update(accountId: 1)).called(1);
    expect(notifications.messages, ['Зміни збережено']);
    expect(find.text('Транзакцій ще немає'), findsOneWidget);
  });

  testWidgets('недоступний рахунок запису не замінюється іншим', (tester) async {
    when(() => accountRepository.getList()).thenAnswer((_) async => [cash]);
    await openForm(tester, transaction: expense);

    expect(find.text('Попередній рахунок недоступний, обери інший'), findsOneWidget);
    await tester.tap(find.text('Зберегти зміни'));
    await tester.pumpAndSettle();
    verifyNever(update);
  });

  testWidgets('прихована сума отримання не надсилається', (tester) async {
    when(create).thenAnswer((_) async => expense);
    await openForm(tester, type: TransactionType.transfer);
    await tester.enterText(field('Сума'), '100');
    await pick(tester, 'Не обрано', 'Готівка · особистий');
    await tester.enterText(field('Буде зараховано'), '2');
    await tester.tap(find.text('Готівка').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Картка'));
    await tester.pumpAndSettle();
    expect(find.text('Буде зараховано'), findsNothing);

    await tester.tap(find.widgetWithText(FilledButton, 'Додати переказ'));
    await tester.pumpAndSettle();
    verify(
      () => transactionRepository.create(
        type: TransactionType.transfer,
        amount: 10000,
        accountId: 1,
        currency: Currency.uah,
        targetAccountId: 2,
        // Уся сума, а не введені раніше 2.
        targetAmount: 10000,
        targetCurrency: Currency.uah,
        description: '',
      ),
    ).called(1);
  });

  testWidgets('переказ з одним рахунком пояснює, чого бракує', (tester) async {
    when(() => accountRepository.getList()).thenAnswer((_) async => [cash]);
    await openForm(tester, type: TransactionType.transfer);

    expect(find.text('Для переказу потрібен другий рахунок'), findsOneWidget);
    expect(saveButton(tester).onPressed, isNull);
  });

  testWidgets('тип можна змінити у формі', (tester) async {
    await openForm(tester);
    await tester.tap(find.text('Дохід'));
    await tester.pumpAndSettle();
    expect(find.text('Додати дохід'), findsOneWidget);

    await tester.tap(find.text('Переказ'));
    await tester.pumpAndSettle();
    expect(find.text('Категорія'), findsNothing);
    expect(find.text('На рахунок'), findsOneWidget);
  });

  testWidgets('недавні категорії стосуються лише обраного типу', (tester) async {
    when(() => transactionRepository.getList()).thenAnswer(
      (_) async => [expense.copyWith(id: 9, categoryId: 12), expense.copyWith(id: 8, type: TransactionType.income, categoryId: 40)],
    );
    await openForm(tester);
    await tester.tap(find.text('Не обрано'));
    await tester.pumpAndSettle();

    expect(find.text('Недавні'), findsOneWidget);
    expect(find.text('Кафе'), findsNWidgets(2));
    expect(find.text('Зарплата'), findsNothing);
  });

  testWidgets('категорії відповідають типу операції', (tester) async {
    when(create).thenAnswer((_) async => expense);
    await openForm(tester);
    await fillExpense(tester);
    await tester.tap(find.text('Дохід'));
    await tester.pumpAndSettle();
    expect(find.text('Продукти'), findsNothing);

    await tester.tap(find.text('Додати дохід'));
    await tester.pumpAndSettle();
    expect(find.text('Обери категорію'), findsOneWidget);
    verifyNever(create);

    await pick(tester, 'Не обрано', 'Зарплата');
    await tester.tap(find.text('Додати дохід'));
    await tester.pumpAndSettle();
    verify(create).called(1);
  });

  testWidgets('без категорій для доходів пропонує створити саме таку', (tester) async {
    when(() => categoryRepository.getList()).thenAnswer((_) async => [categories.first]);
    await openForm(tester, type: TransactionType.income);
    expect(find.text('Категорій для доходів ще немає'), findsOneWidget);

    await tester.tap(find.text('Створити категорію'));
    await tester.pumpAndSettle();
    final selector = tester.widget<SegmentedButton<CategoryType>>(find.byType(SegmentedButton<CategoryType>));
    expect(selector.selected, {CategoryType.income});
  });

  group('дата', () {
    DateTime? sentDate() => verify(
      () => transactionRepository.create(
        type: any(named: 'type'),
        amount: any(named: 'amount'),
        accountId: any(named: 'accountId'),
        currency: any(named: 'currency'),
        categoryId: any(named: 'categoryId'),
        targetAccountId: any(named: 'targetAccountId'),
        targetAmount: any(named: 'targetAmount'),
        targetCurrency: any(named: 'targetCurrency'),
        description: any(named: 'description'),
        occurredAt: captureAny(named: 'occurredAt'),
      ),
    ).captured.single as DateTime?;

    testWidgets('незмінена дата не надсилається, тож сервер ставить поточну', (tester) async {
      when(create).thenAnswer((_) async => expense);
      await openForm(tester);
      expect(find.text('Сьогодні'), findsOneWidget);
      await fillExpense(tester);
      await tester.tap(find.text('Додати витрату'));
      await tester.pumpAndSettle();
      expect(sentDate(), isNull);
    });

    testWidgets('витрату можна записати минулим днем', (tester) async {
      when(create).thenAnswer((_) async => expense);
      await openForm(tester);
      await fillExpense(tester);
      await tester.ensureVisible(find.text('Сьогодні'));
      await tester.tap(find.text('Сьогодні'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Previous month'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('15'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Додати витрату'));
      await tester.pumpAndSettle();

      final now = DateTime.now();
      expect(DateUtils.dateOnly(sentDate()!), DateTime(now.year, now.month - 1, 15));
    });

    testWidgets('запис показує свій день, а не день створення', (tester) async {
      await openForm(
        tester,
        transaction: expense.copyWith(occurredAt: DateTime(2026, 3, 5, 12), createdAt: DateTime(2026, 3, 9, 12)),
      );
      expect(find.text('05.03.2026'), findsOneWidget);
    });
  });

  testWidgets('редагувати можна останній доданий запис, де б він не стояв', (tester) async {
    when(() => transactionRepository.getListByAccount(2)).thenAnswer(
      (_) async => [
        expense.copyWith(id: 7, occurredAt: DateTime(2026, 3, 5)),
        expense.copyWith(id: 8, amount: 300, occurredAt: DateTime(2026, 3, 1)),
        expense.copyWith(id: 3, occurredAt: DateTime(2026, 2, 1)),
      ],
    );
    await pumpApp(tester, const TransactionScreen(account: card), size: const Size(800, 1000));
    await tester.tap(find.byTooltip('Редагувати операцію'));
    await tester.pumpAndSettle();
    expect(find.text('01.03.2026'), findsOneWidget);
  });

  testWidgets('вхідний переказ показує отриману суму й валюту', (tester) async {
    final incoming = expense.copyWith(
      id: 9,
      type: TransactionType.transfer,
      categoryId: null,
      category: null,
      accountId: 77,
      targetAccountId: 3,
      amount: 41000,
      targetAmount: 1000,
      targetCurrency: Currency.usd,
    );
    when(() => transactionRepository.getListByAccount(3)).thenAnswer((_) async => [incoming]);
    await pumpApp(tester, const TransactionScreen(account: dollars), size: const Size(800, 1000));

    expect(find.text('Вхідний переказ'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^\+10,00.\$$')), findsOneWidget);
    // Рахунок відправника недоступний, тож сервер не дасть змінити запис.
    expect(find.byTooltip('Редагувати операцію'), findsNothing);
  });

  group('категорії недоступні', () {
    testWidgets('завантаження', (tester) async {
      when(() => categoryRepository.getList()).thenAnswer((_) => Completer<List<Category>>().future);
      await openForm(tester, settle: false);
      expect(find.text('Завантажуємо категорії…'), findsOneWidget);
      expect(saveButton(tester).onPressed, isNull);
    });

    testWidgets('помилка', (tester) async {
      when(() => categoryRepository.getList()).thenAnswer((_) async => throw Exception('offline'));
      await openForm(tester);
      expect(find.text('Не вдалося завантажити категорії'), findsOneWidget);

      when(() => categoryRepository.getList()).thenAnswer((_) async => categories);
      await tester.tap(find.text('Повторити'));
      await tester.pumpAndSettle();
      expect(find.text('Не обрано'), findsOneWidget);
    });

    testWidgets('порожній список', (tester) async {
      when(() => categoryRepository.getList()).thenAnswer((_) async => []);
      await openForm(tester);
      await tester.tap(find.text('Створити категорію'));
      await tester.pumpAndSettle();
      expect(form(), findsOneWidget);
      expect(find.byType(BottomSheet), findsNWidgets(2));
    });
  });

  testWidgets('категорія старого запису видна, навіть якщо її вже немає у списку', (tester) async {
    await openForm(
      tester,
      transaction: expense.copyWith(categoryId: 99, category: const Category(id: 99, name: 'Стара категорія')),
    );
    expect(find.text('Стара категорія'), findsOneWidget);
  });

  testWidgets('на малому екрані з клавіатурою кнопка збереження лишається видимою', (tester) async {
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await openForm(tester, size: const Size(360, 640));

    expect(tester.takeException(), isNull);
    expect(tester.getBottomLeft(find.byType(FilledButton)).dy, lessThanOrEqualTo(640 - 280));
  });

  testWidgets('довгі назви й великий шрифт не ламають форму', (tester) async {
    const long = 'Комунальні послуги, опалення та інтернет для всієї родини';
    when(() => categoryRepository.getList()).thenAnswer((_) async => const [Category(id: 1, name: long)]);
    when(() => accountRepository.getList()).thenAnswer((_) async => [cash.copyWith(name: long, balance: 123456789), dollars]);
    await openForm(tester, size: const Size(360, 640), textScale: 2);
    expect(tester.takeException(), isNull);

    await pick(tester, 'Не обрано', long);
    expect(tester.takeException(), isNull);
  });
}
