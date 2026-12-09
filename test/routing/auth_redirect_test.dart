import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';
import 'package:subscription_tracker/routing/auth_redirect.dart';
import 'package:subscription_tracker/ui/auth/view_models/auth_session_view_model.dart';

import '../fakes/fake_auth_repository.dart';
import '../helpers/test_providers.dart';

// US-01, K2 (login wajib), tugas B.2.7: aturan redirect router
// (architecture.md bagian 3).
void main() {
  const session = AuthSession(
    accessToken: 'token-rahasia',
    userId: 7,
    email: 'budi@mail.com',
  );
  const loading = AsyncLoading<AuthSession?>();
  const signedOut = AsyncData<AuthSession?>(null);
  const signedIn = AsyncData<AuthSession?>(session);

  String? redirect(AsyncValue<AuthSession?> value, String location) =>
      authRedirect(value, Uri.parse(location));

  group('sesi sedang dibaca dari HP', () {
    test('rute apa pun → /loading, alamat tujuan disimpan di from', () {
      expect(redirect(loading, '/'), '/loading?from=%2F');
      expect(
        redirect(loading, '/subscriptions/3'),
        '/loading?from=%2Fsubscriptions%2F3',
      );
      expect(redirect(loading, '/login'), '/loading?from=%2Flogin');
    });

    test('sudah di /loading → tidak dialihkan', () {
      expect(redirect(loading, '/loading?from=%2F'), isNull);
    });
  });

  group('belum masuk', () {
    test('rute aplikasi → /login', () {
      for (final location in ['/', '/subscriptions', '/settings']) {
        expect(redirect(signedOut, location), '/login', reason: location);
      }
    });

    test('/login dan /register boleh dibuka', () {
      expect(redirect(signedOut, '/login'), isNull);
      expect(redirect(signedOut, '/register'), isNull);
    });

    test('/loading setelah pembacaan selesai → /login (from diabaikan)', () {
      expect(redirect(signedOut, '/loading?from=%2Fsubscriptions'), '/login');
    });

    test('sesi error dianggap belum masuk', () {
      final error = AsyncError<AuthSession?>(
        StateError('rusak'),
        StackTrace.empty,
      );
      expect(redirect(error, '/'), '/login');
      expect(redirect(error, '/login'), isNull);
    });
  });

  group('sudah masuk', () {
    test('rute aplikasi boleh dibuka', () {
      for (final location in ['/', '/subscriptions/3/edit', '/settings']) {
        expect(redirect(signedIn, location), isNull, reason: location);
      }
    });

    test('/login dan /register → Dashboard', () {
      expect(redirect(signedIn, '/login'), '/');
      expect(redirect(signedIn, '/register'), '/');
    });

    test('/loading → alamat di from', () {
      expect(
        redirect(signedIn, '/loading?from=%2Fsubscriptions%2F3'),
        '/subscriptions/3',
      );
      expect(redirect(signedIn, '/loading?from=%2F'), '/');
    });

    test('/loading tanpa from atau from tidak aman → Dashboard', () {
      for (final from in [
        null,
        '',
        'subscriptions',
        '//evil.com/x',
        'https://evil.com',
        '/login',
        '/register',
        '/loading',
      ]) {
        final uri = Uri(
          path: '/loading',
          queryParameters: from == null ? null : {'from': from},
        );
        expect(authRedirect(signedIn, uri), '/', reason: '$from');
      }
    });
  });

  test('sesi dimuat ulang dengan nilai lama → dibaca sebagai nilai itu, '
      'tidak terlempar ke /loading', () async {
    final repository = FakeAuthRepository(storedSession: session);
    final container = createTestContainer(authRepository: repository);
    addTearDown(container.dispose);
    final subscription = container.listen(authSessionProvider, (_, _) {});
    addTearDown(subscription.close);
    await container.read(authSessionProvider.future);

    repository.restoreGate = Completer<void>();
    container.invalidate(authSessionProvider);
    final reloading = container.read(authSessionProvider);
    expect(reloading.isLoading, isTrue);

    expect(authRedirect(reloading, Uri.parse('/settings')), isNull);
    expect(authRedirect(reloading, Uri.parse('/login')), '/');
    repository.restoreGate!.complete();
  });
}
