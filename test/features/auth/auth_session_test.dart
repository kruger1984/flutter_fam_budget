import 'dart:async';

import 'package:family_budget/core/api/api_client.dart';
import 'package:family_budget/core/api/api_exception.dart';
import 'package:family_budget/core/api/http_pod.dart';
import 'package:family_budget/core/cache/cache_pods.dart';
import 'package:family_budget/core/cache/prefs_app_cache.dart';
import 'package:family_budget/core/providers/bootstrap_providers.dart';
import 'package:family_budget/core/utils/talker_pod.dart';
import 'package:family_budget/features/account/repository/account_repository.dart';
import 'package:family_budget/features/auth/models/auth_session.dart';
import 'package:family_budget/features/auth/models/user.dart';
import 'package:family_budget/features/auth/providers/auth_provider.dart';
import 'package:family_budget/features/auth/repository/auth_repository.dart';
import 'package:family_budget/features/family/models/family.dart';
import 'package:family_budget/features/family/models/role.dart';
import 'package:family_budget/features/family/providers/family_pod.dart';
import 'package:family_budget/features/family/repository/family_repository.dart';
import 'package:family_budget/features/home/home_screen.dart';
import 'package:family_budget/i18n/strings.g.dart';
import 'package:family_budget/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talker/talker.dart';

import '../../support/memory_auth_token_store.dart';

class MockAuthRepository extends Mock implements AuthRepository {}
class MockFamilyRepository extends Mock implements FamilyRepository {}
class MockAccountRepository extends Mock implements AccountRepository {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MemoryAuthTokenStore store;
  late MockAuthRepository authRepository;
  late MockFamilyRepository familyRepository;
  late MockAccountRepository accountRepository;
  late SharedPreferences prefs;

  const family = Family(id: 1, name: 'Стара сім\'я', role: Role.owner, owner: User(id: 1), users: []);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    store = MemoryAuthTokenStore();
    authRepository = MockAuthRepository();
    familyRepository = MockFamilyRepository();
    accountRepository = MockAccountRepository();
    when(() => accountRepository.getList()).thenAnswer((_) async => []);
    when(() => familyRepository.getFamily(1)).thenAnswer((_) async => family);
    when(() => authRepository.restoreSession()).thenAnswer((_) async {
      final token = await store.readToken();
      return token == null ? null : AuthSession(token: token);
    });
  });

  ProviderContainer makeContainer() {
    final container = ProviderContainer(
      overrides: [
        talkerProvider.overrideWithValue(Talker(settings: TalkerSettings(useConsoleLogs: false))),
        sharedPreferencesProvider.overrideWithValue(prefs),
        authTokenStoreProvider.overrideWithValue(store),
        authRepositoryProvider.overrideWithValue(authRepository),
        familyRepositoryProvider.overrideWithValue(familyRepository),
        accountRepositoryProvider.overrideWithValue(accountRepository),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<void> openSession(ProviderContainer container) async {
    await store.saveToken('current');
    final cache = container.read(appCacheProvider);
    await cache.putRaw(namespace: 'auth', key: 'active_family_id', value: '1');
    await cache.putRaw(namespace: 'families', key: 'user_families_list', value: '[]');
    expect(await container.read(authProvider.future), isNotNull);
    expect(await container.read(familyProvider.future), family);
  }

  Future<void> expectFamilyCleared(ProviderContainer container) async {
    final cache = container.read(appCacheProvider);
    expect(await cache.getRaw(namespace: 'auth', key: 'active_family_id'), isNull);
    expect(await cache.getRaw(namespace: 'families', key: 'user_families_list'), isNull);
    expect(await container.read(familyProvider.future), isNull);
  }

  test('logout() повинен очистити сесію, активну сім\'ю та список сімей', () async {
    final container = makeContainer();
    await openSession(container);
    when(() => authRepository.logout()).thenAnswer((_) => store.clearToken());

    await container.read(authProvider.notifier).logout();

    expect(await container.read(authProvider.future), isNull);
    await expectFamilyCleared(container);
  });

  test('повторний logout() повинен чекати на перший, а не запускати новий', () async {
    final container = makeContainer();
    await openSession(container);
    final serverResponse = Completer<void>();
    when(() => authRepository.logout()).thenAnswer((_) => serverResponse.future);

    final notifier = container.read(authProvider.notifier);
    final both = Future.wait([notifier.logout(), notifier.logout()]);
    serverResponse.complete();
    await both;

    verify(() => authRepository.logout()).called(1);
  });

  test('без сесії на старті повинен очистити сім\'ю, що лишилася в кеші', () async {
    final container = makeContainer();
    final cache = container.read(appCacheProvider);
    await cache.putRaw(namespace: 'auth', key: 'active_family_id', value: '1');
    await cache.putRaw(namespace: 'families', key: 'user_families_list', value: '[]');
    container.listen(familyProvider, (_, _) {});

    expect(await container.read(authProvider.future), isNull);

    await expectFamilyCleared(container);
  });

  testWidgets('під час виходу повинен показати індикатор, а потім екран входу', (tester) async {
    final container = makeContainer();
    await openSession(container);
    final serverResponse = Completer<void>();
    when(() => authRepository.logout()).thenAnswer((_) => serverResponse.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TranslationProvider(child: const App()),
      ),
    );
    await tester.pumpAndSettle();
    tester.stateList<ScaffoldState>(find.byType(Scaffold)).firstWhere((s) => s.hasDrawer).openDrawer();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Вийти'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    serverResponse.complete();
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Continue with Google'), findsOneWidget);
  });

  group('401 від API', () {
    Future<void> requestRejectedWith401(ProviderContainer container, {Future<void> Function()? beforeResponse}) async {
      final dio = container.read(dioProvider);
      DioAdapter(dio: dio, matcher: const UrlRequestMatcher(matchMethod: true))
        .onGet('v1/accounts', (server) => server.reply(401, {'message': 'Unauthenticated'}, delay: const Duration(milliseconds: 50)));

      final request = expectLater(ApiClient(dio).get(path: 'v1/accounts'), throwsA(isA<ApiException>()));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await beforeResponse?.call();
      await request;
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }

    test('повинен завершити сесію, якщо відхилено поточний токен', () async {
      final container = makeContainer();
      await openSession(container);
      var familyLostBeforeSession = false;
      container.listen(authProvider, (_, _) {});
      container.listen(familyProvider, (_, next) {
        if (!next.isLoading && next.value == null && container.read(authProvider).value != null) familyLostBeforeSession = true;
      });

      await requestRejectedWith401(container);

      expect(await store.readToken(), isNull);
      expect(await container.read(authProvider.future), isNull);
      await expectFamilyCleared(container);
      expect(familyLostBeforeSession, isFalse, reason: 'інакше роутер на мить відкриє вибір сім\'ї');
    });

    test('не повинен завершити нову сесію, якщо відхилено старий токен', () async {
      final container = makeContainer();
      await openSession(container);

      await requestRejectedWith401(container, beforeResponse: () => store.saveToken('new'));

      expect(await store.readToken(), 'new');
      expect(await container.read(familyProvider.future), family);
    });
  });

  group('сервер недоступний', () {
    Future<void> pumpApp(WidgetTester tester) async {
      final container = makeContainer();
      await store.saveToken('current');
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: TranslationProvider(child: const App()),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('повинен показати помилку з\'єднання, а після повтору — головний екран', (tester) async {
      await PrefsAppCache(prefs).putRaw(namespace: 'auth', key: 'active_family_id', value: '1');
      when(() => familyRepository.getFamily(1)).thenThrow(ApiException('Connection error', null));

      await pumpApp(tester);
      expect(find.text('Немає з\'єднання із сервером'), findsOneWidget);
      expect(find.text('Створити'), findsNothing);

      when(() => familyRepository.getFamily(1)).thenAnswer((_) async => family);
      await tester.tap(find.text('Повторити'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('без активної сім\'ї повинен показати помилку з\'єднання, а після повтору — вибір сім\'ї', (tester) async {
      when(() => familyRepository.getList()).thenThrow(ApiException('Connection error', null));

      await pumpApp(tester);
      expect(find.text('Немає з\'єднання із сервером'), findsOneWidget);
      expect(find.text('Створити'), findsNothing);

      when(() => familyRepository.getList()).thenAnswer((_) async => [family]);
      await tester.tap(find.text('Повторити'));
      await tester.pumpAndSettle();
      expect(find.text('Створити'), findsOneWidget);
    });

    testWidgets('якщо доступу до сім\'ї більше немає, повинен відкрити вибір сім\'ї', (tester) async {
      await PrefsAppCache(prefs).putRaw(namespace: 'auth', key: 'active_family_id', value: '1');
      when(() => familyRepository.getFamily(1)).thenThrow(ApiException('Forbidden', 403));
      when(() => familyRepository.getList()).thenAnswer((_) async => []);

      await pumpApp(tester);

      expect(find.text('Створити'), findsOneWidget);
    });
  });

  testWidgets('екран входу повинен показати помилку після кожної невдалої спроби', (tester) async {
    var attempt = 0;
    when(() => authRepository.loginWithGoogle()).thenAnswer((_) async {
      attempt++;
      await Future<void>.delayed(const Duration(milliseconds: 100));
      throw ApiException('Помилка $attempt', 401);
    });

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: makeContainer(),
        child: TranslationProvider(child: const App()),
      ),
    );
    await tester.pumpAndSettle();

    for (var i = 1; i <= 2; i++) {
      await tester.tap(find.text('Continue with Google'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Continue with Google'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(find.textContaining('Помилка $i'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    }
  });
}
