import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/services/sync_prefs.dart';
import 'package:subscription_tracker/domain/models/auth_failure.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/ui/auth/view_models/auth_session_view_model.dart';

import '../../fakes/fake_auth_repository.dart';
import '../../helpers/test_providers.dart';

// Tugas B.3.6 (SY-14): sesi yang dipulihkan dari HP hanya dipakai bila
// pemiliknya `last_user_id`. HP yang naik dari B.3.5 dalam keadaan masuk
// (`last_user_id` belum ada) mengadopsi akun itu sebagai pemilik.

const _other = AuthSession(
  accessToken: 'token-lain',
  userId: 2,
  email: 'lain@test.com',
);

void main() {
  test('naik dari B.3.5 dalam keadaan masuk (last_user_id belum ada) → sesi '
      'dipakai dan akun itu dicatat sebagai pemilik', () async {
    final repository = FakeAuthRepository(storedSession: testSession);
    final container = createTestContainer(authRepository: repository);
    addTearDown(container.dispose);

    expect(await container.read(authSessionProvider.future), testSession);
    expect(await SyncPrefs().lastUserId(), testSession.userId);
    expect(repository.logoutCount, 0);
  });

  test('pemilik sama → sesi dipakai', () async {
    final repository = FakeAuthRepository(storedSession: testSession);
    final container = createTestContainer(
      authRepository: repository,
      sharedPreferences: {SyncPrefs.lastUserIdKey: testSession.userId},
    );
    addTearDown(container.dispose);

    expect(await container.read(authSessionProvider.future), testSession);
    expect(repository.logoutCount, 0);
  });

  test('sesi milik akun lain → ditolak: sesi dihapus, belum masuk; data dan '
      'pemilik tetap', () async {
    final repository = FakeAuthRepository(storedSession: _other);
    final container = createTestContainer(
      authRepository: repository,
      sharedPreferences: {SyncPrefs.lastUserIdKey: testSession.userId},
    );
    addTearDown(container.dispose);
    await container
        .read(subscriptionRepositoryProvider)
        .add(
          Subscription(
            name: 'Netflix',
            priceIdr: 54990,
            billingPeriod: BillingPeriod.monthly,
            billingDay: 15,
            nextPaymentDate: DateTime.utc(2030, 1, 15),
            status: SubscriptionStatus.active,
            statusChangedAt: DateTime.utc(2026, 12, 1),
            createdAt: DateTime(2000),
            updatedAt: DateTime(2000),
          ),
        );

    expect(await container.read(authSessionProvider.future), isNull);
    expect(repository.logoutCount, 1);
    expect(repository.storedSession, isNull);
    expect(await SyncPrefs().lastUserId(), testSession.userId);
    final remaining = await container
        .read(subscriptionRepositoryProvider)
        .watchAll()
        .first;
    expect(remaining.map((s) => s.name), ['Netflix']);
  });

  test('sesi akun lain gagal dihapus → tetap belum masuk', () async {
    final repository = FakeAuthRepository(storedSession: _other)
      ..logoutError = const UnexpectedFailure();
    final container = createTestContainer(
      authRepository: repository,
      sharedPreferences: {SyncPrefs.lastUserIdKey: testSession.userId},
    );
    addTearDown(container.dispose);

    expect(await container.read(authSessionProvider.future), isNull);
    expect(repository.storedSession, _other);
  });

  test('masuk saat pemulihan masih berjalan tidak ditimpa penolakan', () async {
    final repository = FakeAuthRepository(storedSession: _other)
      ..restoreGate = Completer<void>();
    final container = createTestContainer(
      authRepository: repository,
      sharedPreferences: {SyncPrefs.lastUserIdKey: testSession.userId},
    );
    addTearDown(container.dispose);
    final subscription = container.listen(authSessionProvider, (_, _) {});
    addTearDown(subscription.close);

    container.read(authSessionProvider.notifier).signedIn(testSession);
    repository.restoreGate!.complete();
    await pumpEventQueue();

    expect(container.read(authSessionProvider).value, testSession);
    expect(repository.logoutCount, 0);
  });
}
