import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/data/database/app_database.dart';
import 'package:subscription_tracker/data/database/sync_state.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/services/sync_prefs.dart';
import 'package:subscription_tracker/domain/models/auth_failure.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/ui/auth/view_models/auth_session_view_model.dart';
import 'package:subscription_tracker/ui/auth/view_models/guarded_sign_in.dart';
import 'package:subscription_tracker/ui/auth/view_models/login_view_model.dart';
import 'package:subscription_tracker/ui/auth/view_models/register_view_model.dart';
import 'package:subscription_tracker/ui/core/auto_sync_provider.dart';

import '../../fakes/fake_auth_repository.dart';
import '../../fakes/fake_notification_service.dart';
import '../../fakes/fake_subscription_server.dart';
import '../../helpers/test_providers.dart';

// Tugas B.3.6: penjaga ganti akun di layar Masuk dan Daftar (SY-13, SY-14,
// architecture.md 7.4.5 dan 7.4.6). Keadaan awal: sesi sebelumnya berakhir
// (401), jadi belum masuk tetapi data dan antrean akun sebelumnya masih di
// HP. Token di FakeTokenStorage bawaan mewakili token yang baru disimpan
// login, supaya pemicu sinkronisasi bisa berjalan bila tidak ditahan.

/// Akun yang sama dengan pemilik data (userId 1).
const _sameAccount = testSession;

/// Akun lain (userId 2), dengan token yang diterima server palsu.
const _otherAccount = AuthSession(
  accessToken: 'token-test',
  userId: 2,
  email: 'lain@test.com',
);

class _ThrowingCancelAll extends FakeNotificationService {
  @override
  Future<void> cancelAll() async =>
      throw PlatformException(code: 'plugin gagal');
}

Future<void> settle() async {
  for (var i = 0; i < 20; i++) {
    await pumpEventQueue();
  }
}

void main() {
  late FakeSubscriptionServer server;
  late FakeNotificationService notifications;
  late FakeAuthRepository auth;

  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  setUp(() {
    server = FakeSubscriptionServer();
    notifications = FakeNotificationService();
  });

  ProviderContainer container({
    required AuthSession loginAs,
    int? owner = 1,
    bool autoSync = false,
    FakeNotificationService? notificationService,
  }) {
    auth = FakeAuthRepository(loginResult: loginAs);
    final created = createTestContainer(
      httpAdapter: server,
      authRepository: auth,
      notifications: notificationService ?? notifications,
      autoSync: autoSync,
      sharedPreferences: {
        SyncPrefs.lastUserIdKey: ?owner,
        SyncPrefs.lastSyncedAtKey: 1765000000000,
        SyncPrefs.initialUploadDoneKey: true,
      },
    );
    addTearDown(created.dispose);
    return created;
  }

  Subscription monthly(String name) => Subscription(
    name: name,
    priceIdr: 54990,
    billingPeriod: BillingPeriod.monthly,
    billingDay: 15,
    nextPaymentDate: DateTime.utc(2030, 1, 15),
    status: SubscriptionStatus.active,
    statusChangedAt: DateTime.utc(2026, 12, 1),
    createdAt: DateTime(2000),
    updatedAt: DateTime(2000),
  );

  Future<List<SubscriptionRow>> rows(ProviderContainer c) {
    final db = c.read(appDatabaseProvider);
    return db.select(db.subscriptions).get();
  }

  /// Data akun sebelumnya: [synced] baris tersinkron dan [pending] baris
  /// yang belum terkirim, masing-masing dengan pengingat.
  Future<void> seed(
    ProviderContainer c, {
    int synced = 0,
    int pending = 0,
  }) async {
    final repo = c.read(subscriptionRepositoryProvider);
    final db = c.read(appDatabaseProvider);
    for (var i = 0; i < synced; i++) {
      final added = await repo.add(monthly('Lama $i'));
      await (db.update(
        db.subscriptions,
      )..where((s) => s.id.equals(added.id!))).write(
        SubscriptionsCompanion(
          syncState: const Value(SyncState.synced),
          remoteId: Value(100 + i),
          remoteVersion: const Value(0),
        ),
      );
    }
    for (var i = 0; i < pending; i++) {
      await repo.add(monthly('Belum terkirim $i'));
    }
    // FakeAuthRepository tanpa sesi tersimpan: belum masuk.
    expect(await c.read(authSessionProvider.future), isNull);
    await settle();
    server.requests.clear();
  }

  final asked = <int>[];
  setUp(asked.clear);
  ConfirmDiscard answer(bool discard) => (unsent) async {
    asked.add(unsent);
    return discard;
  };

  Future<bool> login(ProviderContainer c, {ConfirmDiscard? confirm}) => c
      .read(loginViewModelProvider.notifier)
      .submit(
        email: 'budi@mail.com',
        password: 'rahasia123',
        confirmDiscard: confirm,
      );

  group('LoginViewModel', () {
    test('SY-13: akun yang sama → tanpa dialog, data dan antrean tetap, lalu '
        'antrean terkirim', () async {
      final c = container(loginAs: _sameAccount, autoSync: true);
      c.read(autoSyncProvider);
      await seed(c, pending: 1);

      expect(await login(c, confirm: answer(true)), isTrue);
      await settle();

      expect(asked, isEmpty);
      expect(c.read(authSessionProvider).value, _sameAccount);
      expect(server.rows.values.map((r) => r['name']), ['Belum terkirim 0']);
      expect(await SyncPrefs().lastUserId(), 1);
    });

    test('7.4.5: belum ada last_user_id (data tahap 1) → tanpa dialog, data '
        'tetap dan diunggah ke akun yang masuk', () async {
      final c = container(loginAs: _otherAccount, owner: null, autoSync: true);
      c.read(autoSyncProvider);
      await seed(c, pending: 2);

      expect(await login(c, confirm: answer(true)), isTrue);
      await settle();

      expect(asked, isEmpty);
      expect(server.rows, hasLength(2));
      expect(await SyncPrefs().lastUserId(), 2);
    });

    test('SY-14: akun lain, semua sudah terkirim → dihapus tanpa dialog, '
        'termasuk pengingat dan status sinkron', () async {
      final c = container(loginAs: _otherAccount);
      await seed(c, synced: 2);
      expect(notifications.scheduled, hasLength(2));

      expect(await login(c, confirm: answer(true)), isTrue);

      expect(asked, isEmpty);
      expect(await rows(c), isEmpty);
      expect(notifications.scheduled, isEmpty);
      final prefs = SyncPrefs();
      expect(await prefs.lastSyncedAt(), isNull);
      expect(await prefs.lastUserId(), 2);
      expect(c.read(authSessionProvider).value, _otherAccount);
    });

    test('SY-14: akun lain dengan perubahan belum terkirim → ditanya; "Hapus '
        'dan masuk" → data lama tidak pernah terunggah ke akun baru', () async {
      final c = container(loginAs: _otherAccount, autoSync: true);
      c.read(autoSyncProvider);
      await seed(c, synced: 1, pending: 2);

      expect(await login(c, confirm: answer(true)), isTrue);
      await settle();

      expect(asked, [2]);
      expect(await rows(c), isEmpty);
      expect(server.requests.where((r) => !r.startsWith('GET')), isEmpty);
      expect(server.rows, isEmpty);
      expect(await SyncPrefs().lastUserId(), 2);
      expect(c.read(authSessionProvider).value, _otherAccount);
    });

    test('Batal → tetap belum masuk, sesi baru dihapus, pemberitahuan tampil; '
        'data, antrean, pengingat, dan pemilik lama utuh', () async {
      final c = container(loginAs: _otherAccount, autoSync: true);
      c.read(autoSyncProvider);
      await seed(c, synced: 1, pending: 1);

      expect(await login(c, confirm: answer(false)), isFalse);
      await settle();

      expect(asked, [1]);
      expect(auth.logoutCount, 1);
      expect(auth.storedSession, isNull);
      expect(c.read(authSessionProvider).value, isNull);
      expect(c.read(sessionNoticeProvider), switchCancelledMessage);
      final state = c.read(loginViewModelProvider);
      expect(state.isSubmitting, isFalse);
      expect(state.failure, isNull);
      expect(await rows(c), hasLength(2));
      expect(notifications.scheduled, hasLength(2));
      final prefs = SyncPrefs();
      expect(await prefs.lastUserId(), 1);
      expect(await prefs.lastSyncedAt(), isNotNull);
      expect(server.requests, isEmpty);
      expect(c.read(subscriptionSyncServiceProvider).isPaused, isFalse);
    });

    test('tanpa confirmDiscard → dianggap Batal (tidak pernah menghapus '
        'perubahan diam-diam)', () async {
      final c = container(loginAs: _otherAccount);
      await seed(c, pending: 1);

      expect(await login(c), isFalse);
      expect(await rows(c), hasLength(1));
      expect(c.read(authSessionProvider).value, isNull);
    });

    test('selama dialog terbuka, pemicu apa pun tidak mengirim apa pun '
        '(token sudah tersimpan)', () async {
      final c = container(loginAs: _otherAccount, autoSync: true);
      c.read(autoSyncProvider);
      await seed(c, pending: 1);

      expect(
        await login(
          c,
          confirm: (unsent) async {
            final trigger = c.read(syncTriggerProvider);
            await trigger.resumed();
            await trigger.syncNow();
            await c.read(subscriptionSyncServiceProvider).syncAndPull();
            return false;
          },
        ),
        isFalse,
      );

      expect(server.requests, isEmpty);
      expect(server.rows, isEmpty);
    });

    test('data lama gagal dihapus → pesan kesalahan, sesi baru dihapus, tetap '
        'belum masuk', () async {
      final c = container(
        loginAs: _otherAccount,
        notificationService: _ThrowingCancelAll(),
      );
      await seed(c, pending: 1);

      expect(await login(c, confirm: answer(true)), isFalse);

      expect(
        c.read(loginViewModelProvider).bannerMessage,
        const UnexpectedFailure().message,
      );
      expect(auth.storedSession, isNull);
      expect(c.read(authSessionProvider).value, isNull);
      expect(await rows(c), hasLength(1));
      expect(await SyncPrefs().lastUserId(), 1);
      expect(c.read(subscriptionSyncServiceProvider).isPaused, isFalse);
    });

    test('login gagal → tahanan sinkronisasi tetap dilepas', () async {
      final c = container(loginAs: _otherAccount);
      await seed(c);
      auth.loginError = const InvalidCredentials();

      expect(await login(c, confirm: answer(true)), isFalse);

      expect(c.read(subscriptionSyncServiceProvider).isPaused, isFalse);
      expect(await SyncPrefs().lastUserId(), 1);
    });
  });

  group('RegisterViewModel', () {
    Future<RegisterResult> register(
      ProviderContainer c, {
      required bool discard,
    }) => c
        .read(registerViewModelProvider.notifier)
        .submit(
          email: 'lain@test.com',
          password: 'rahasia123',
          confirmDiscard: answer(discard),
        );

    test('akun baru setelah 401 dengan perubahan belum terkirim → ditanya; '
        'Batal → switchCancelled dan pemberitahuan, data utuh', () async {
      final c = container(loginAs: _otherAccount);
      await seed(c, pending: 1);

      expect(await register(c, discard: false), RegisterResult.switchCancelled);

      expect(asked, [1]);
      expect(c.read(sessionNoticeProvider), switchCancelledMessage);
      expect(c.read(authSessionProvider).value, isNull);
      expect(auth.storedSession, isNull);
      expect(await rows(c), hasLength(1));
      expect(c.read(registerViewModelProvider).isSubmitting, isFalse);
    });

    test(
      '"Hapus dan masuk" → data lama dihapus, masuk, pemilik baru',
      () async {
        final c = container(loginAs: _otherAccount);
        await seed(c, pending: 1);

        expect(await register(c, discard: true), RegisterResult.signedIn);

        expect(await rows(c), isEmpty);
        expect(c.read(authSessionProvider).value, _otherAccount);
        expect(await SyncPrefs().lastUserId(), 2);
      },
    );
  });
}
