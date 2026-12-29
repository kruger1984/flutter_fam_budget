import 'package:family_budget/features/auth/models/auth_session.dart';
import 'package:family_budget/features/auth/providers/auth_session_revision_pod.dart';
import 'package:family_budget/features/auth/repository/auth_repository.dart';
import 'package:family_budget/features/family/providers/family_pod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/cache/app_cache.dart';
import '../../../core/cache/cache_pods.dart';
import '../../../core/utils/talker_pod.dart';
import '../models/user.dart';

part 'auth_provider.g.dart';

@Riverpod(keepAlive: true)
class Auth extends _$Auth {
  Future<void>? _pendingLogout;

  @override
  Future<AuthSession?> build() async {
    ref.watch(authSessionRevisionProvider);
    final cache = ref.read(appCacheProvider);
    final session = await ref.read(authRepositoryProvider).restoreSession();

    // No session: signed out earlier or the token was rejected with 401.
    if (session == null) {
      await _clearFamilyCache(cache);
      if (ref.mounted) ref.invalidate(familyProvider);
    }
    return session;
  }

  /// Family data belongs to the signed-in user and must not reach the next one.
  Future<void> _clearFamilyCache(AppCache cache) async {
    await cache.remove(namespace: 'auth', key: 'active_family_id');
    await cache.remove(namespace: 'families', key: 'user_families_list');
  }

  Future<void> login({required String email, required String password}) {
    return _signIn((repository) => repository.login(email: email, password: password));
  }

  Future<void> loginWithGoogle() => _signIn((repository) => repository.loginWithGoogle());

  Future<void> loginWithApple() => _signIn((repository) => repository.loginWithApple());

  Future<void> _signIn(Future<AuthSession> Function(AuthRepository repository) signIn) async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() => signIn(ref.read(authRepositoryProvider)));
    if (ref.mounted) state = result;
  }

  /// Repeated calls while a logout is running wait for the same logout.
  Future<void> logout() => _pendingLogout ??= _logout().whenComplete(() => _pendingLogout = null);

  Future<void> _logout() async {
    final cache = ref.read(appCacheProvider);
    await ref.read(authRepositoryProvider).logout();
    await _clearFamilyCache(cache);
    if (!ref.mounted) return;

    state = const AsyncData(null);
    ref.invalidate(familyProvider);
  }

  Future<void> refreshUser() async {
    final currentSession = state.value;
    if (currentSession == null) return;

    try {
      final updatedUser = await ref.read(authRepositoryProvider).getUser();

      state = AsyncData(currentSession.copyWith(user: updatedUser));
    } catch (e, st) {
      ref.read(talkerProvider).error('Не вдалося оновити юзера після покупки', e, st);
    }
  }
}

@riverpod
User? currentUser(Ref ref) {
  return ref.watch(authProvider).value?.user;
}
