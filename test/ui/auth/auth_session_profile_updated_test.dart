import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/domain/models/auth_failure.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';
import 'package:subscription_tracker/ui/auth/view_models/auth_session_view_model.dart';

import '../../fakes/fake_auth_repository.dart';
import '../../helpers/test_providers.dart';

// Tugas P.1.3: AuthSessionNotifier.profileUpdated (US-17 PR-2, PR-8;
// architecture.md 7.5.5). Pause/resume sinkron saat ganti password (R6)
// ada di P.1.4; di sini hanya perilaku notifier.
void main() {
  const session = AuthSession(
    accessToken: 'token-lama',
    userId: 7,
    email: 'budi@mail.com',
  );
  final named = session.copyWith(displayName: () => 'Budi');

  Future<ProviderContainer> signedInContainer(
    FakeAuthRepository repository,
  ) async {
    final container = createTestContainer(authRepository: repository);
    addTearDown(container.dispose);
    await container.read(authSessionProvider.future);
    return container;
  }

  test('userId sama → state diganti tanpa loading, pemberitahuan tidak '
      'disentuh', () async {
    final container = await signedInContainer(
      FakeAuthRepository(storedSession: session),
    );
    container.read(sessionNoticeProvider.notifier).show('Pemberitahuan lama');
    final states = <AsyncValue<AuthSession?>>[];
    final subscription = container.listen(
      authSessionProvider,
      (_, next) => states.add(next),
    );
    addTearDown(subscription.close);

    container.read(authSessionProvider.notifier).profileUpdated(named);

    expect(container.read(authSessionProvider).value, named);
    expect(states, hasLength(1));
    expect(states.single.isLoading, isFalse);
    expect(container.read(sessionNoticeProvider), 'Pemberitahuan lama');
  });

  test('nama dihapus → state tanpa nama', () async {
    final container = await signedInContainer(
      FakeAuthRepository(storedSession: named),
    );

    container.read(authSessionProvider.notifier).profileUpdated(session);

    expect(container.read(authSessionProvider).value?.displayName, isNull);
  });

  test('sudah keluar → diabaikan, tetap belum masuk', () async {
    final container = await signedInContainer(FakeAuthRepository());

    container.read(authSessionProvider.notifier).profileUpdated(named);

    expect(container.read(authSessionProvider).value, isNull);
  });

  test('akun lain → diabaikan', () async {
    final container = await signedInContainer(
      FakeAuthRepository(storedSession: session),
    );

    container
        .read(authSessionProvider.notifier)
        .profileUpdated(
          const AuthSession(
            accessToken: 'token-akun-lain',
            userId: 8,
            email: 'lain@mail.com',
          ),
        );

    expect(container.read(authSessionProvider).value, session);
  });

  test('pengeluaran karena 401 sedang berjalan → diabaikan, berakhir keluar '
      'dengan pemberitahuan (keputusan K-e)', () async {
    final repository = FakeAuthRepository(storedSession: session)
      ..logoutGate = Completer<void>();
    final container = await signedInContainer(repository);

    container.read(sessionRejectionSignalProvider).reject(session.accessToken);
    await pumpEventQueue();
    container
        .read(authSessionProvider.notifier)
        .profileUpdated(session.copyWith(accessToken: 'token-baru'));
    expect(container.read(authSessionProvider).value, session);

    repository.logoutGate!.complete();
    await pumpEventQueue();

    expect(container.read(authSessionProvider).value, isNull);
    expect(
      container.read(sessionNoticeProvider),
      const SessionExpired().message,
    );
  });

  test('ganti password berhasil → tetap masuk dengan token baru, tanpa '
      'pemberitahuan sesi berakhir (PR-8, bagian notifier)', () async {
    const renewed = AuthSession(
      accessToken: 'token-baru',
      userId: 7,
      email: 'budi@mail.com',
    );
    final repository = FakeAuthRepository(storedSession: session)
      ..changePasswordResult = renewed;
    final container = await signedInContainer(repository);

    final result = await container
        .read(authRepositoryProvider)
        .changePassword(currentPassword: 'lama1234', newPassword: 'baru1234');
    container.read(authSessionProvider.notifier).profileUpdated(result);
    // Token lama yang ditolak setelah token baru dipakai tidak berpengaruh.
    container.read(sessionRejectionSignalProvider).reject(session.accessToken);
    await pumpEventQueue();

    expect(container.read(authSessionProvider).value, renewed);
    expect(repository.storedSession, renewed);
    expect(repository.logoutCount, 0);
    expect(container.read(sessionNoticeProvider), isNull);
  });
}
