import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/services/subscription_maintenance_service.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/ui/core/notification_permission_status_provider.dart';

import '../../fakes/fake_notification_service.dart';
import '../../fakes/fake_subscription_repository.dart';
import '../../fakes/in_memory_subscription_repository.dart';
import '../../helpers/test_providers.dart';

/// Repository yang gagal dibaca (simulasi database rusak).
class _FailingRepository extends InMemorySubscriptionRepository {
  @override
  Stream<List<Subscription>> watchAll() {
    super.watchAll();
    return Stream.error(Exception('database'));
  }
}

void main() {
  late InMemorySubscriptionRepository repo;
  late FakeNotificationService notifications;
  late ProviderContainer container;

  // Tagihan 25 Nov, pengingat H-3 = 22 Nov 09.00 (BR-04), ID 10 (BR-05).
  final active = testSubscription(nextPaymentDate: DateTime.utc(2026, 11, 25));

  setUpAll(() => initializeDateFormatting('id_ID'));

  void createContainer() {
    container = createTestContainer(
      notifications: notifications,
      overrides: [
        subscriptionRepositoryProvider.overrideWithValue(repo),
        subscriptionMaintenanceServiceProvider.overrideWith(
          (ref) => SubscriptionMaintenanceService(
            repo,
            notifications,
            queue: ref.watch(reminderScheduleQueueProvider),
            clock: () => DateTime(2026, 11, 17, 10),
          ),
        ),
      ],
      retry: (_, _) => null,
    );
  }

  setUp(() {
    repo = InMemorySubscriptionRepository([active]);
    notifications = FakeNotificationService(permissionGranted: false);
    createContainer();
  });

  tearDown(() => container.dispose());

  NotificationPermissionStatus notifier() =>
      container.read(notificationPermissionStatusProvider.notifier);

  /// Membaca nilai awal, seperti saat dashboard pertama tampil.
  Future<bool> initial() =>
      container.read(notificationPermissionStatusProvider.future);

  bool? current() => container.read(notificationPermissionStatusProvider).value;

  test('nilai awal dari areNotificationsEnabled, tanpa dialog', () async {
    // BR-07: memeriksa izin tidak boleh menampilkan dialog.
    expect(await initial(), isFalse);
    expect(notifications.permissionRequests, 0);
  });

  group('refresh saat resume (US-04 AC5, BR-11)', () {
    test(
      'ditolak → diizinkan: nilai baru dan pengingat dijadwalkan ulang',
      () async {
        expect(await initial(), isFalse);
        notifications.permissionGranted = true;

        await notifier().refresh();

        expect(current(), isTrue);
        expect(notifications.scheduled.keys, [10]);
        expect(notifications.scheduled[10]?.date, DateTime.utc(2026, 11, 22));
      },
    );

    test('diizinkan → diizinkan: tidak dijadwalkan ulang', () async {
      notifications.permissionGranted = true;
      expect(await initial(), isTrue);

      await notifier().refresh();

      expect(current(), isTrue);
      expect(repo.watchAllCount, 0);
      expect(notifications.scheduled, isEmpty);
    });

    test('diizinkan → ditolak: nilai baru, tidak dijadwalkan ulang', () async {
      notifications.permissionGranted = true;
      expect(await initial(), isTrue);
      notifications.permissionGranted = false;

      await notifier().refresh();

      expect(current(), isFalse);
      expect(repo.watchAllCount, 0);
    });

    test('ditolak → ditolak: tidak dijadwalkan ulang', () async {
      expect(await initial(), isFalse);

      await notifier().refresh();

      expect(current(), isFalse);
      expect(repo.watchAllCount, 0);
    });

    test('nilai sebelumnya belum ada: tidak dijadwalkan ulang', () async {
      // Awal aplikasi: rutinitas harian sudah menjadwalkan ulang (6.3).
      notifications.permissionGranted = true;

      await notifier().refresh();

      expect(current(), isTrue);
      expect(repo.watchAllCount, 0);
    });

    test('dua refresh bersamaan: jadwal ulang hanya sekali', () async {
      // Contoh: resume dan tombol banner hampir bersamaan.
      expect(await initial(), isFalse);
      notifications.permissionGranted = true;

      await Future.wait([notifier().refresh(), notifier().refresh()]);

      expect(current(), isTrue);
      expect(repo.watchAllCount, 1);
    });

    test('pemeriksaan izin gagal: nilai lama tetap, tidak melempar', () async {
      expect(await initial(), isFalse);
      notifications.enabledCheckError = PlatformException(code: 'plugin');

      await notifier().refresh();

      expect(current(), isFalse);
      expect(repo.watchAllCount, 0);
    });

    test('jadwal ulang gagal: dicatat, nilai baru tetap dipakai', () async {
      repo = _FailingRepository();
      container.dispose();
      createContainer();
      expect(await initial(), isFalse);
      notifications.permissionGranted = true;

      await notifier().refresh();

      expect(current(), isTrue);
      expect(repo.watchAllCount, 1);
    });

    test('jadwal ulang memakai antrean bersama (tugas 6.3)', () async {
      expect(await initial(), isFalse);
      // Antrean ditahan oleh tugas lain, misalnya simpan dari form.
      final gate = Completer<void>();
      final blocker = container
          .read(reminderScheduleQueueProvider)
          .run(() => gate.future);
      notifications.permissionGranted = true;

      final refreshing = notifier().refresh();
      await Future<void>.delayed(Duration.zero);
      expect(current(), isTrue);
      // Data belum dibaca: jadwal ulang menunggu giliran di antrean.
      expect(repo.watchAllCount, 0);

      gate.complete();
      await blocker;
      await refreshing;

      expect(repo.watchAllCount, 1);
      expect(notifications.scheduled.keys, [10]);
    });
  });
}
