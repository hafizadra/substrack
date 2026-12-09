import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/data/database/app_database.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/repositories/local_category_repository.dart';
import 'package:subscription_tracker/data/repositories/remote_auth_repository.dart';
import 'package:subscription_tracker/data/repositories/scheduling_subscription_repository.dart';
import 'package:subscription_tracker/domain/models/auth_failure.dart';
import 'package:subscription_tracker/utils/serial_task_queue.dart';

import '../fakes/fake_notification_service.dart';
import '../fakes/fake_subscription_repository.dart';
import '../fakes/offline_http_adapter.dart';
import '../helpers/test_providers.dart';

void main() {
  late AppDatabase db;
  late FakeNotificationService notifications;
  late ProviderContainer container;

  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    notifications = FakeNotificationService();
    container = createTestContainer(notifications: notifications, database: db);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test('provider repository memakai implementasi lokal tahap 1', () {
    // Repository Drift dibungkus penjadwal pengingat (tugas 6.2).
    expect(
      container.read(subscriptionRepositoryProvider),
      isA<SchedulingSubscriptionRepository>(),
    );
    expect(
      container.read(categoryRepositoryProvider),
      isA<LocalCategoryRepository>(),
    );
  });

  test('repository membaca database dari appDatabaseProvider', () async {
    final categories = await container
        .read(categoryRepositoryProvider)
        .getAll();
    final subscriptions = await container
        .read(subscriptionRepositoryProvider)
        .watchAll()
        .first;

    expect(categories, hasLength(6));
    expect(subscriptions, isEmpty);
  });

  test('menyimpan lewat provider ikut menjadwalkan pengingat', () async {
    // Tugas 6.2: Drift dan notificationServiceProvider tersambung. Tagihan
    // setahun lagi supaya pengingat H-3 tidak pernah sudah lewat.
    final nextYear = DateTime.now().year + 1;
    await container
        .read(subscriptionRepositoryProvider)
        .add(
          testSubscription(nextPaymentDate: DateTime.utc(nextYear, 6, 15))
              .copyWith(id: () => null),
        );

    // Database baru: id pertama 1, slot tagihan → ID notifikasi 10.
    expect(notifications.scheduled.keys, [10]);
  });

  test('repository dan rutinitas harian memakai antrean yang sama', () async {
    // Tugas 6.3: kalau antreannya berbeda, penjadwalan keduanya bisa saling
    // menyela. Antrean penghitung membuktikan keduanya lewat provider ini.
    final queue = _CountingQueue();
    final scoped = createTestContainer(
      notifications: notifications,
      database: db,
      overrides: [reminderScheduleQueueProvider.overrideWithValue(queue)],
    );
    addTearDown(scoped.dispose);
    final nextYear = DateTime.now().year + 1;

    await scoped
        .read(subscriptionRepositoryProvider)
        .add(
          testSubscription(nextPaymentDate: DateTime.utc(nextYear, 6, 15))
              .copyWith(id: () => null),
        );
    expect(queue.runs, 1);

    await scoped.read(subscriptionMaintenanceServiceProvider).rescheduleAll();
    expect(queue.runs, 2);
  });

  test('repository yang sama dipakai ulang (keepAlive)', () {
    final first = container.read(categoryRepositoryProvider);
    final second = container.read(categoryRepositoryProvider);

    expect(identical(first, second), isTrue);
  });

  group('authRepositoryProvider (tugas B.2.4)', () {
    test('memakai RemoteAuthRepository', () {
      expect(
        container.read(authRepositoryProvider),
        isA<RemoteAuthRepository>(),
      );
    });

    // Tugas B.2.7: bawaan helper sekarang sudah masuk.
    test('bawaan helper: sudah masuk sebagai testSession dan server dianggap '
        'mati, tanpa socket maupun Keychain', () async {
      final adapter = OfflineHttpAdapter();
      final scoped = createTestContainer(
        notifications: notifications,
        database: db,
        httpAdapter: adapter,
      );
      addTearDown(scoped.dispose);
      final repo = scoped.read(authRepositoryProvider);

      expect(await repo.restoreSession(), testSession);
      await expectLater(
        repo.login(email: 'budi@mail.com', password: 'rahasia123'),
        throwsA(const ServerUnreachable()),
      );
      expect(adapter.requests, hasLength(1));
    });
  });
}

/// Antrean yang menghitung tugas yang masuk.
class _CountingQueue extends SerialTaskQueue {
  var runs = 0;

  @override
  Future<T> run<T>(Future<T> Function() task) {
    runs++;
    return super.run(task);
  }
}
