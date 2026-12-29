import 'dart:async';

import 'package:family_budget/core/api/api_client.dart';
import 'package:family_budget/core/api/api_exception.dart';
import 'package:family_budget/features/auth/repository/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:talker/talker.dart';

import '../../support/memory_auth_token_store.dart';

class MockApiClient extends Mock implements ApiClient {}
class MockTalker extends Mock implements Talker {}

void main() {
  late MockApiClient mockApi;
  late MemoryAuthTokenStore store;
  late AuthRepository repository;

  setUp(() {
    mockApi = MockApiClient();
    store = MemoryAuthTokenStore();
    repository = AuthRepository(mockApi, MockTalker(), store);
  });

  group('loginWithSocialToken()', () {
    const body = {'provider': 'google', 'token': 'google-token'};

    test('повинен відправити POST auth/social, зберегти токен і повернути користувача', () async {
      when(() => mockApi.post(path: 'auth/social', body: body)).thenAnswer((_) async => {
        'success': true,
        'data': {
          'user': {'id': 7, 'name': 'Олена', 'email': 'olena@example.com', 'avatar': ''},
          'token': 'app-token',
        },
      });

      final session = await repository.loginWithSocialToken(provider: 'google', token: 'google-token');

      expect(session.token, 'app-token');
      expect(session.user?.id, 7);
      expect(session.user?.email, 'olena@example.com');
      expect(await store.readToken(), 'app-token');
      verify(() => mockApi.post(path: 'auth/social', body: body)).called(1);
    });

    test('повинен викинути ApiException і не зберігати токен, якщо його немає у відповіді', () async {
      when(() => mockApi.post(path: 'auth/social', body: body)).thenAnswer((_) async => {'success': true, 'data': null});

      await expectLater(
        repository.loginWithSocialToken(provider: 'google', token: 'google-token'),
        throwsA(isA<ApiException>()),
      );
      expect(await store.readToken(), isNull);
    });
  });

  test('restoreSession() не повинен повторно підставляти відхилений DEV_AUTH_TOKEN', () async {
    repository = AuthRepository(mockApi, MockTalker(), store, devAuthToken: 'expired');
    when(() => mockApi.get(path: 'auth/me')).thenThrow(ApiException('Unauthenticated', 401));

    expect(await repository.restoreSession(), isNull);
    expect(await repository.restoreSession(), isNull);

    expect(await store.readToken(), isNull);
    verify(() => mockApi.get(path: 'auth/me')).called(1);
  });

  group('logout()', () {
    test('повинен відкликати токен на сервері до видалення з пристрою', () async {
      await store.saveToken('app-token');
      String? tokenDuringRequest;
      when(() => mockApi.post(path: 'auth/logout')).thenAnswer((_) async {
        tokenDuringRequest = await store.readToken();
        return null;
      });

      await repository.logout();

      expect(tokenDuringRequest, 'app-token');
      expect(await store.readToken(), isNull);
    });

    test('повинен видалити токен з пристрою, навіть якщо сервер повернув помилку', () async {
      await store.saveToken('app-token');
      when(() => mockApi.post(path: 'auth/logout')).thenThrow(ApiException('Server error', 500));

      await repository.logout();

      expect(await store.readToken(), isNull);
    });

    testWidgets('не повинен чекати сервер довше 5 секунд', (tester) async {
      await store.saveToken('app-token');
      when(() => mockApi.post(path: 'auth/logout')).thenAnswer((_) => Completer<dynamic>().future);

      unawaited(repository.logout());
      await tester.pump(const Duration(seconds: 4));
      expect(await store.readToken(), 'app-token');
      await tester.pump(const Duration(seconds: 2));
      expect(await store.readToken(), isNull);
    });
  });
}
