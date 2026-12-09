import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/domain/models/auth_failure.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';
import 'package:subscription_tracker/ui/auth/view_models/auth_session_view_model.dart';

import '../../fakes/fake_auth_repository.dart';
import '../../fakes/fake_token_storage.dart';
import '../../helpers/test_providers.dart';

// US-01, tugas B.2.5: sesi aktif di aplikasi.
void main() {
  const session = AuthSession(
    accessToken: 'token-rahasia',
    userId: 7,
    email: 'budi@mail.com',
  );

  test('belum ada sesi tersimpan → null', () async {
    final container = createTestContainer(authRepository: FakeAuthRepository());
    addTearDown(container.dispose);

    expect(await container.read(authSessionProvider.future), isNull);
  });

  test('sesi tersimpan di HP dipulihkan', () async {
    final container = createTestContainer(
      authRepository: FakeAuthRepository(storedSession: session),
    );
    addTearDown(container.dispose);

    expect(await container.read(authSessionProvider.future), session);
  });

  test('bawaan helper (repository asli, penyimpanan kosong) → null', () async {
    final container = createTestContainer(tokenStorage: FakeTokenStorage());
    addTearDown(container.dispose);

    expect(await container.read(authSessionProvider.future), isNull);
  });

  test('signedIn mengganti sesi', () async {
    final container = createTestContainer(authRepository: FakeAuthRepository());
    addTearDown(container.dispose);
    await container.read(authSessionProvider.future);

    container.read(authSessionProvider.notifier).signedIn(session);

    expect(container.read(authSessionProvider).value, session);
  });

  test('signedIn sebelum pemulihan selesai tidak ditimpa hasil pemulihan '
      'yang lebih lama', () async {
    final repository = FakeAuthRepository()..restoreGate = Completer<void>();
    final container = createTestContainer(authRepository: repository);
    addTearDown(container.dispose);
    final subscription = container.listen(authSessionProvider, (_, _) {});
    addTearDown(subscription.close);

    container.read(authSessionProvider.notifier).signedIn(session);
    repository.restoreGate!.complete();
    await pumpEventQueue();

    expect(container.read(authSessionProvider).value, session);
  });

  // Tugas B.2.7: keluar. K3: hanya sesi yang dihapus.
  group('signOut', () {
    test('berhasil → sesi di HP dihapus, state null', () async {
      final repository = FakeAuthRepository(storedSession: session);
      final container = createTestContainer(authRepository: repository);
      addTearDown(container.dispose);
      await container.read(authSessionProvider.future);

      final result = await container
          .read(authSessionProvider.notifier)
          .signOut();

      expect(result, isTrue);
      expect(repository.logoutCount, 1);
      expect(repository.storedSession, isNull);
      expect(
        container.read(authSessionProvider),
        const AsyncData<AuthSession?>(null),
      );
    });

    test('gagal menghapus sesi → false, tetap masuk', () async {
      final repository = FakeAuthRepository(storedSession: session)
        ..logoutError = const UnexpectedFailure();
      final container = createTestContainer(authRepository: repository);
      addTearDown(container.dispose);
      await container.read(authSessionProvider.future);

      final result = await container
          .read(authSessionProvider.notifier)
          .signOut();

      expect(result, isFalse);
      expect(container.read(authSessionProvider).value, session);
      expect(repository.storedSession, session);
    });

    test('selama proses keluar state tidak menjadi loading', () async {
      final repository = FakeAuthRepository(storedSession: session);
      final container = createTestContainer(authRepository: repository);
      addTearDown(container.dispose);
      await container.read(authSessionProvider.future);
      final states = <AsyncValue<AuthSession?>>[];
      final subscription = container.listen(
        authSessionProvider,
        (_, next) => states.add(next),
      );
      addTearDown(subscription.close);

      await container.read(authSessionProvider.notifier).signOut();

      expect(states, [const AsyncData<AuthSession?>(null)]);
    });
  });
}
