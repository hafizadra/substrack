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
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/ui/auth/view_models/auth_session_view_model.dart';
import 'package:subscription_tracker/ui/core/auto_sync_provider.dart';
import 'package:subscription_tracker/ui/settings/view_models/sign_out_view_model.dart';

import '../../fakes/fake_auth_repository.dart';
import '../../fakes/fake_notification_service.dart';
import '../../fakes/fake_subscription_server.dart';
import '../../fakes/fake_token_storage.dart';
import '../../helpers/test_providers.dart';

// Tugas B.3.6: Keluar atas kemauan sendiri (S7 menggantikan K3, SY-11,
// SY-12, architecture.md 7.4.6). Sesi berakhir (401) di tengah Keluar tetap
// mengikuti SY-13.

Future<void> settle() async {
  for (var i = 0; i < 20; i++) {
    await pumpEventQueue();
  }
}

class _ThrowingCancelAll extends FakeNotificationService {
  @override
  Future<void> cancelAll() async =>
      throw PlatformException(code: 'plugin gagal');
}

void main() {
  late FakeSubscriptionServer server;
  late FakeNotificationService notifications;
  late FakeTokenStorage tokens;

  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  setUp(() {
    server = FakeSubscriptionServer();
    notifications = FakeNotificationService();
    tokens = FakeTokenStorage(testSession);
  });

  /// Sudah masuk sebagai [testSession] (userId 1) dan pemiliknya tercatat.
  Future<ProviderContainer> signedIn({
    FakeNotificationService? notificationService,
    FakeAuthRepository? authRepository,
    bool autoSync = false,
    Duration? timeout,
  }) async {
    final container = createTestContainer(
      httpAdapter: server,
      notifications: notificationService ?? notifications,
      tokenStorage: tokens,
      authRepository: authRepository,
      autoSync: autoSync,
      sharedPreferences: {
        SyncPrefs.lastUserIdKey: testSession.userId,
        SyncPrefs.lastSyncedAtKey: 1765000000000,
        SyncPrefs.initialUploadDoneKey: true,
      },
      overrides: [
        if (timeout != null)
          signOutSyncTimeoutProvider.overrideWithValue(timeout),
      ],
    );
    addTearDown(container.dispose);
    expect(await container.read(authSessionProvider.future), isNotNull);
    // GET /auth/me dari pemeriksaan sesi yang dipulihkan (B.2.8).
    await settle();
    server.requests.clear();
    return container;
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

  Future<void> add(ProviderContainer c, String name) =>
      c.read(subscriptionRepositoryProvider).add(monthly(name));

  Future<List<SubscriptionRow>> rows(ProviderContainer c) {
    final db = c.read(appDatabaseProvider);
    return db.select(db.subscriptions).get();
  }

  /// Satu langganan yang sudah tersinkron, dengan pengingatnya.
  Future<void> addSynced(ProviderContainer c, String name) async {
    await add(c, name);
    await c.read(subscriptionSyncServiceProvider).syncAndPull();
    expect(
      (await rows(c)).every((r) => r.syncState == SyncState.synced),
      isTrue,
    );
    server.requests.clear();
  }

  final asked = <int>[];
  Future<bool> Function(int) answer(bool discard) => (unsent) async {
    asked.add(unsent);
    return discard;
  };
  setUp(asked.clear);

  Future<SignOutResult> signOut(ProviderContainer c, {bool discard = false}) =>
      c
          .read(signOutViewModelProvider.notifier)
          .signOut(confirmDiscard: answer(discard));

  group('SY-11: semua perubahan terkirim', () {
    test('langganan, pengingat, status sinkron, dan sesi dihapus tanpa dialog '
        'kedua; server tetap; last_user_id tetap', () async {
      final c = await signedIn();
      await addSynced(c, 'Netflix');
      expect(notifications.scheduled, isNotEmpty);

      final result = await signOut(c);

      expect(result, SignOutResult.signedOut);
      expect(asked, isEmpty);
      expect(await rows(c), isEmpty);
      expect(notifications.scheduled, isEmpty);
      expect(server.rows.values.map((r) => r['name']), ['Netflix']);
      expect(await tokens.read(), isNull);
      expect(c.read(authSessionProvider).value, isNull);
      final prefs = SyncPrefs();
      expect(await prefs.lastSyncedAt(), isNull);
      expect(await prefs.lastUserId(), testSession.userId);
      expect(c.read(subscriptionSyncServiceProvider).isPaused, isFalse);
      expect(c.read(signOutViewModelProvider), isFalse);
    });

    test(
      'perubahan yang belum terkirim dikirim dulu, lalu dihapus dari HP',
      () async {
        final c = await signedIn();
        await add(c, 'Spotify');

        final result = await signOut(c);

        expect(result, SignOutResult.signedOut);
        expect(asked, isEmpty);
        expect(server.requests.first, 'POST /subscriptions');
        expect(server.rows.values.map((r) => r['name']), ['Spotify']);
        expect(await rows(c), isEmpty);
      },
    );

    test(
      'offline tanpa perubahan belum terkirim → tetap keluar tanpa dialog',
      () async {
        final c = await signedIn();
        await addSynced(c, 'Netflix');
        server.offline = true;

        expect(await signOut(c), SignOutResult.signedOut);
        expect(asked, isEmpty);
        expect(await rows(c), isEmpty);
      },
    );
  });

  group('SY-12: masih ada perubahan belum terkirim', () {
    test('offline → ditanya dengan jumlahnya; Batal → tidak ada yang dihapus, '
        'tetap masuk, sinkronisasi tidak ditahan', () async {
      final c = await signedIn();
      await addSynced(c, 'Netflix');
      await add(c, 'Spotify');
      await add(c, 'iCloud');
      server.offline = true;

      final result = await signOut(c);

      expect(result, SignOutResult.cancelled);
      expect(asked, [2]);
      expect(await rows(c), hasLength(3));
      expect(notifications.scheduled, hasLength(3));
      expect(await tokens.read(), testSession);
      expect(c.read(authSessionProvider).value, isNotNull);
      expect(await SyncPrefs().lastSyncedAt(), isNotNull);
      expect(c.read(subscriptionSyncServiceProvider).isPaused, isFalse);

      // Antrean tetap terkirim saat server bisa dihubungi lagi.
      server.offline = false;
      await c.read(subscriptionSyncServiceProvider).syncAndPull();
      expect(server.rows, hasLength(3));
    });

    test('"Keluar dan hapus" → semua dihapus seperti SY-11; tidak ada yang '
        'sampai ke server', () async {
      final c = await signedIn();
      await add(c, 'Spotify');
      server.offline = true;

      final result = await signOut(c, discard: true);

      expect(result, SignOutResult.signedOut);
      expect(asked, [1]);
      expect(await rows(c), isEmpty);
      expect(notifications.scheduled, isEmpty);
      expect(server.rows, isEmpty);
      expect(c.read(authSessionProvider).value, isNull);
    });

    test('langganan yang gagal disinkronkan (failed) ikut dihitung, walau '
        'server menyala', () async {
      final c = await signedIn();
      await add(c, 'Ditolak');
      final db = c.read(appDatabaseProvider);
      await db
          .update(db.subscriptions)
          .write(
            const SubscriptionsCompanion(
              syncState: Value(SyncState.failed),
              syncError: Value('billingMonth'),
            ),
          );

      expect(await signOut(c), SignOutResult.cancelled);
      expect(asked, [1]);
      expect(await rows(c), hasLength(1));
    });
  });

  test('batas waktu: putaran ditahan setelah request yang sedang berjalan; '
      'pull tidak berjalan', () async {
    final c = await signedIn(timeout: const Duration(milliseconds: 50));
    await add(c, 'Netflix');
    final hold = server.hold('POST');

    final signingOut = signOut(c);
    await hold.reached;
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(c.read(subscriptionSyncServiceProvider).isPaused, isTrue);
    hold.release();
    final result = await signingOut;

    expect(result, SignOutResult.signedOut);
    expect(server.requests, ['POST /subscriptions']);
    expect(server.rows, hasLength(1));
    expect(await rows(c), isEmpty);
  });

  test('SY-13: 401 di tengah putaran → berhenti tanpa menghapus; data, '
      'antrean, dan pengingat tetap', () async {
    final c = await signedIn();
    await add(c, 'Spotify');
    server.unauthorized = true;

    final result = await signOut(c, discard: true);
    await settle();

    expect(result, SignOutResult.sessionExpired);
    expect(asked, isEmpty);
    expect((await rows(c)).single.syncState, SyncState.pendingCreate);
    expect(notifications.scheduled, hasLength(1));
    expect(c.read(authSessionProvider).value, isNull);
    expect(await SyncPrefs().lastUserId(), testSession.userId);
    expect(c.read(subscriptionSyncServiceProvider).isPaused, isFalse);
  });

  test(
    'setelah data dihapus tidak ada putaran lagi dari pemicu mana pun',
    () async {
      final c = await signedIn(autoSync: true);
      c.read(autoSyncProvider);
      await settle();
      await addSynced(c, 'Netflix');

      expect(await signOut(c), SignOutResult.signedOut);
      final trigger = c.read(syncTriggerProvider);
      await trigger.syncNow();
      await trigger.resumed();
      await c.read(subscriptionSyncServiceProvider).syncAndPull();
      await settle();

      expect(server.requests, ['GET /subscriptions']);
      expect(await rows(c), isEmpty);
    },
  );

  test('debounce yang menunggu dibatalkan saat Keluar dimulai', () async {
    final c = await signedIn(autoSync: true);
    c.read(autoSyncProvider);
    await settle();
    await add(c, 'Netflix');
    final trigger = c.read(syncTriggerProvider);
    expect(trigger.hasPendingRequest, isTrue);

    await signOut(c);

    expect(trigger.hasPendingRequest, isFalse);
  });

  test('pengingat gagal dibatalkan → gagal, tidak ada yang dihapus, tetap '
      'masuk', () async {
    final c = await signedIn(notificationService: _ThrowingCancelAll());
    await addSynced(c, 'Netflix');

    final result = await signOut(c);

    expect(result, SignOutResult.failed);
    expect(await rows(c), hasLength(1));
    expect(c.read(authSessionProvider).value, isNotNull);
    expect(await SyncPrefs().lastSyncedAt(), isNotNull);
    expect(c.read(subscriptionSyncServiceProvider).isPaused, isFalse);
    expect(c.read(signOutViewModelProvider), isFalse);
  });

  test('sesi gagal dihapus → gagal, tetap masuk; data sudah kosong dan '
      'ditarik lagi oleh putaran berikutnya', () async {
    final auth = FakeAuthRepository(storedSession: testSession)
      ..logoutError = const UnexpectedFailure();
    final c = await signedIn(authRepository: auth);
    await addSynced(c, 'Netflix');

    final result = await signOut(c);

    expect(result, SignOutResult.failed);
    expect(c.read(authSessionProvider).value, testSession);
    expect(await rows(c), isEmpty);

    await c.read(subscriptionSyncServiceProvider).syncAndPull();
    expect((await rows(c)).single.name, 'Netflix');
  });

  test('panggilan kedua selama Keluar berjalan diabaikan', () async {
    final c = await signedIn();
    final hold = server.hold('GET');

    final first = signOut(c);
    await hold.reached;
    expect(await signOut(c), SignOutResult.ignored);
    hold.release();

    expect(await first, SignOutResult.signedOut);
    expect(server.requests, ['GET /subscriptions']);
  });
}
