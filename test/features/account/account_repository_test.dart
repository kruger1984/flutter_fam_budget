import 'package:family_budget/core/api/api_client.dart';
import 'package:family_budget/core/cache/app_cache.dart';
import 'package:family_budget/features/account/models/account.dart';
import 'package:family_budget/features/account/models/account_type.dart';
import 'package:family_budget/features/account/models/currency.dart';
import 'package:family_budget/features/account/repository/account_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:talker/talker.dart';

class MockApiClient extends Mock implements ApiClient {}

class MockTalker extends Mock implements Talker {}

class MockAppCache extends Mock implements AppCache {}

void main() {
  late AccountRepository repository;
  late MockApiClient mockApi;
  late MockAppCache mockCache;
  late MockTalker mockTalker;

  setUp(() {
    mockApi = MockApiClient();
    mockCache = MockAppCache();
    mockTalker = MockTalker();
    repository = AccountRepository(mockApi, mockTalker, mockCache);

    when(
      () => mockCache.getRaw(
        namespace: any(named: 'namespace'),
        key: any(named: 'key'),
      ),
    ).thenAnswer((_) async => null);

    when(
      () => mockCache.remove(
        namespace: any(named: 'namespace'),
        key: any(named: 'key'),
      ),
    ).thenAnswer((_) async => {});

    when(
      () => mockCache.putRaw(
        namespace: any(named: 'namespace'),
        key: any(named: 'key'),
        value: any(named: 'value'),
        ttl: any(named: 'ttl'),
      ),
    ).thenAnswer((_) async => {});
  });

  test('create() повинен повернути Account та очистити кеш при успішному створенні (201)', () async {
    // ARRANGE
    const accountId = 1;
    const familyId = 11;
    const name = 'Сімейний рахунок грн';
    const type = AccountType.cash;
    const currency = Currency.uah;
    const balance = 0;

    final mockJsonResponse = {
      "success": true,
      "data": {
        "id": accountId,
        "name": name,
        "type": type.name,
        "currency": currency.name.toUpperCase(),
        "balance": balance,
        "user_id": 1,
        "family_id": null,
        "is_personal": true,
      },
    };

    when(() => mockCache.getRaw(namespace: 'auth', key: 'active_family_id'))
        .thenAnswer((_) async => familyId.toString());

    when(
      () => mockApi.post(
        path: 'v1/accounts',
        body: any(named: 'body'),
      ),
    ).thenAnswer((_) async => mockJsonResponse);

    // ACT
    final result = await repository.create(name: name, type: type, currency: currency, balance: balance, isPersonal: true);

    // ASSERT
    expect(result, isA<Account>());
    expect(result.id, accountId);

    verify(
      () => mockCache.remove(
        namespace: 'accounts',
        key: 'user_accounts_family_$familyId',
      ),
    ).called(1);
  });

  test('update() повинен відправити PUT запит та очистити кеш', () async {
    // 1. ARRANGE
    const accountId = 1;
    const familyId = 11;
    const updatedName = 'Оновлена Зарплатна Картка';
    const updatedType = AccountType.card;
    const existingBalance = 5000;
    const existingCurrency = Currency.uah;

    final mockJsonResponse = {
      "success": true,
      "data": {
        "id": accountId,
        "name": updatedName,
        "type": updatedType.name,
        "currency": existingCurrency.name.toUpperCase(),
        "balance": existingBalance,
        "user_id": 1,
        "family_id": null,
        "is_personal": true,
      },
    };

    when(() => mockCache.getRaw(namespace: 'auth', key: 'active_family_id'))
        .thenAnswer((_) async => familyId.toString());

    when(
      () => mockApi.put(
        path: 'v1/accounts/$accountId',
        data: any(named: 'data'),
      ),
    ).thenAnswer((_) async => mockJsonResponse);

    // 2. ACT
    final result = await repository.update(id: accountId, name: updatedName, type: updatedType);

    // 3. ASSERT
    expect(result, isA<Account>());
    verify(() => mockApi.put(path: 'v1/accounts/$accountId', data: any(named: 'data'))).called(1);
    verify(() => mockCache.remove(namespace: 'accounts', key: 'user_accounts_family_$familyId')).called(1);
  });

  test('getList() повинен правильно мапити список рахунків користувача і сім\'ї', () async {
    // 1. ARRANGE

    final familyId = 11;
    final userId = 1;
    final mockJsonResponse = {
      "success": true,
      "data": [
        {"id": 10, "name": 'my Account', "type": 'bank', "currency": 'USD', "balance": 0, "user_id": userId, "family_id": null, "is_personal": true},
        {"id": 20, "name": 'Family Account', "type": 'cash', "currency": 'UAH', "balance": 0, "family_id": familyId, "is_personal": false},
      ],
    };

    when(() => mockCache.getRaw(namespace: 'auth', key: 'active_family_id')).thenAnswer((_) async => familyId.toString());

    when(() => mockApi.get(path: 'v1/accounts')).thenAnswer((_) async => mockJsonResponse);
    when(
      () => mockCache.putRaw(
        namespace: any(named: 'namespace'),
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((_) async => Future.value());

    // 2. ACT
    final result = await repository.getList();

    // 3. ASSERT
    expect(result.length, 2);

    // Перевіряємо першу сім'ю (де ти власник)
    expect(result[0].id, 10);
    expect(result[0].type, AccountType.bank);
    expect(result[0].currency, Currency.usd);
    expect(result[0].isPersonal, true);

    // Перевіряємо другу сім'ю (де ти член)
    expect(result[1].id, 20);
    expect(result[1].type, AccountType.cash);
    expect(result[1].isPersonal, false);

    verify(
      () => mockCache.putRaw(
        namespace: 'accounts',
        key: 'user_accounts_family_$familyId',
        value: any(named: 'value'),
        ttl: any(named: 'ttl'),
      ),
    ).called(1);
  });

  test('delete() повинен відправити DELETE запит та очистити кеш', () async {
    // 1. ARRANGE
    const accountId = 1;
    const familyId = 11;

    when(() => mockCache.getRaw(namespace: 'auth', key: 'active_family_id'))
        .thenAnswer((_) async => familyId.toString());

    when(() => mockApi.delete(path: any(named: 'path'))).thenAnswer((_) async => null);

    // 2. ACT
    await repository.delete(accountId);

    // 3. ASSERT
    verify(() => mockApi.delete(path: 'v1/accounts/$accountId')).called(1);
    verify(() => mockCache.remove(namespace: 'accounts', key: 'user_accounts_family_$familyId')).called(1);
  });

  test('getList(refresh: true) повинен завантажити рахунки з API, навіть якщо є кеш', () async {
    when(() => mockCache.getRaw(namespace: 'auth', key: 'active_family_id')).thenAnswer((_) async => '11');
    when(() => mockCache.getRaw(namespace: 'accounts', key: 'user_accounts_family_11')).thenAnswer((_) async => '[]');
    when(() => mockApi.get(path: 'v1/accounts')).thenAnswer(
      (_) async => {
        "data": [
          {"id": 20, "name": 'Family Account', "type": 'cash', "currency": 'UAH', "balance": 0, "family_id": 11, "is_personal": false},
        ],
      },
    );

    final result = await repository.getList(refresh: true);

    expect(result.single.id, 20);
  });

  test('останній використаний рахунок зберігається окремо для кожної сім\'ї', () async {
    when(() => mockCache.getRaw(namespace: 'auth', key: 'active_family_id')).thenAnswer((_) async => '11');
    when(() => mockCache.getRaw(namespace: 'accounts', key: 'last_used_family_11')).thenAnswer((_) async => 7);
    when(() => mockCache.getRaw(namespace: 'accounts', key: 'last_used_family_12')).thenAnswer((_) async => null);

    await repository.saveLastUsedId(7);
    verify(() => mockCache.putRaw(namespace: 'accounts', key: 'last_used_family_11', value: 7)).called(1);
    expect(await repository.getLastUsedId(), 7);

    when(() => mockCache.getRaw(namespace: 'auth', key: 'active_family_id')).thenAnswer((_) async => '12');
    expect(await repository.getLastUsedId(), isNull);
  });
}
