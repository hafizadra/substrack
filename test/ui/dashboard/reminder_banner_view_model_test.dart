import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/services/notification_permission_service.dart';
import 'package:subscription_tracker/data/services/subscription_maintenance_service.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/ui/core/notification_permission_status_provider.dart';
import 'package:subscription_tracker/ui/dashboard/view_models/reminder_banner_view_model.dart';

import '../../fakes/fake_notification_permission_service.dart';
import '../../fakes/fake_notification_service.dart';
import '../../fakes/fake_subscription_repository.dart';
import '../../fakes/in_memory_subscription_repository.dart';

void main() {
  late FakeSubscriptionRepository repo;
  late FakeNotificationService notifications;
  late FakeNotificationPermissionService permission;
  late ProviderContainer container;

  final active = testSubscription(id: 1);
  final trial = testSubscription(
    id: 2,
    status: SubscriptionStatus.trial,
    trialStartDate: DateTime.utc(2026, 11, 10),
    trialEndDate: DateTime.utc(2026, 11, 24),
    priceAfterTrialIdr: 54990,
  );
  final paused = testSubscription(id: 3, status: SubscriptionStatus.paused);
  final noReminder = testSubscription(id: 4)
      .copyWith(reminderDaysBefore: () => null);

  setUp(() {
    repo = FakeSubscriptionRepository();
    notifications = FakeNotificationService(permissionGranted: false);
    permission = FakeNotificationPermissionService(
      result: PermissionRequestResult.previouslyDenied,
    );
    container = ProviderContainer(
      overrides: [
        subscriptionRepositoryProvider.overrideWithValue(repo),
        notificationServiceProvider.overrideWithValue(notifications),
        notificationPermissionServiceProvider.overrideWithValue(permission),
        // Jadwal ulang saat izin diberikan membaca `watchAll().first`;
        // repository palsu di atas baru mengirim data saat test memanggil
        // `emit`, jadi rutinitas memakai repository memori yang kosong.
        subscriptionMaintenanceServiceProvider.overrideWith(
          (ref) => SubscriptionMaintenanceService(
            InMemorySubscriptionRepository(),
            notifications,
            queue: ref.watch(reminderScheduleQueueProvider),
          ),
        ),
      ],
      retry: (_, _) => null,
    );
  });

  tearDown(() async {
    container.dispose();
    await repo.close();
  });

  ReminderBannerViewModel viewModel() =>
      container.read(reminderBannerViewModelProvider.notifier);

  bool? showBanner() => container.read(reminderBannerViewModelProvider).value;

  /// Mulai mendengarkan ViewModel, seperti layar: ViewModel tetap hidup
  /// selama didengarkan. Dipanggil setelah test mengatur izin palsu.
  void listen() => container.listen(reminderBannerViewModelProvider, (_, _) {});

  /// Mendengarkan, menunggu status izin terbaca, lalu mengirim
  /// [subscriptions].
  Future<void> emit(List<Subscription> subscriptions) async {
    listen();
    await container.read(notificationPermissionStatusProvider.future);
    await container.pump();
    repo.emit(subscriptions);
    await container.pump();
  }

  group('kapan banner tampil (US-04 AC5)', () {
    test('izin mati dan ada TRIAL → tampil', () async {
      await emit([trial]);
      expect(showBanner(), isTrue);
    });

    test('izin mati dan ada ACTIVE dengan pengingat → tampil', () async {
      await emit([active]);
      expect(showBanner(), isTrue);
    });

    test('izin mati tetapi tidak ada yang punya pengingat → tidak', () async {
      // US-04 AC3: PAUSED tidak diingatkan; BR-04: null = mati.
      await emit([paused, noReminder]);
      expect(showBanner(), isFalse);
    });

    test('izin mati tanpa langganan → tidak', () async {
      await emit([]);
      expect(showBanner(), isFalse);
    });

    test('izin aktif → tidak, tanpa membaca langganan', () async {
      notifications.permissionGranted = true;
      listen();
      await container.read(notificationPermissionStatusProvider.future);

      expect(
        await container.read(reminderBannerViewModelProvider.future),
        isFalse,
      );
      expect(repo.watchAllCount, 0);
    });

    test('ikut berubah saat langganan berubah', () async {
      await emit([paused]);
      expect(showBanner(), isFalse);

      repo.emit([paused, trial]);
      await container.pump();
      expect(showBanner(), isTrue);
    });

    test('izin dinyalakan lewat pengaturan → banner hilang', () async {
      await emit([trial]);
      expect(showBanner(), isTrue);

      notifications.permissionGranted = true;
      await container
          .read(notificationPermissionStatusProvider.notifier)
          .refresh();

      // Saat dibangun ulang, nilai lama (`true`) dipertahankan sampai stream
      // baru mengirim nilai, jadi yang ditunggu `future`-nya.
      expect(
        await container.read(reminderBannerViewModelProvider.future),
        isFalse,
      );
    });
  });

  group('tombol "Buka pengaturan" (BR-07)', () {
    test('dialog sudah dijawab sebelumnya → pengaturan dibuka', () async {
      await emit([trial]);

      expect(
        await viewModel().enableReminders(),
        EnableRemindersResult.settingsOpened,
      );
      expect(permission.requests, 1);
      expect(notifications.openSettingsCalls, 1);
    });

    test('dialog baru saja ditolak → pengaturan tidak dibuka', () async {
      permission.result = PermissionRequestResult.denied;
      await emit([trial]);

      expect(await viewModel().enableReminders(), EnableRemindersResult.denied);
      expect(notifications.openSettingsCalls, 0);
      expect(showBanner(), isTrue);
    });

    test('dialog baru saja diizinkan → banner hilang', () async {
      permission
        ..result = PermissionRequestResult.granted
        ..onRequest = () => notifications.permissionGranted = true;
      await emit([trial]);

      expect(
        await viewModel().enableReminders(),
        EnableRemindersResult.granted,
      );

      expect(notifications.openSettingsCalls, 0);
      expect(
        await container.read(reminderBannerViewModelProvider.future),
        isFalse,
      );
    });

    test(
      'plugin gagal meminta izin → failed, pengaturan tidak dibuka',
      () async {
        permission.result = PermissionRequestResult.failed;
        await emit([trial]);

        expect(
          await viewModel().enableReminders(),
          EnableRemindersResult.failed,
        );
        expect(notifications.openSettingsCalls, 0);
      },
    );

    test('pengaturan tidak bisa dibuka → settingsUnavailable', () async {
      notifications.openSettingsResult = false;
      await emit([trial]);

      expect(
        await viewModel().enableReminders(),
        EnableRemindersResult.settingsUnavailable,
      );
    });

    test('plugin gagal membuka pengaturan → settingsUnavailable', () async {
      notifications.openSettingsError = PlatformException(code: 'plugin');
      await emit([trial]);

      expect(
        await viewModel().enableReminders(),
        EnableRemindersResult.settingsUnavailable,
      );
    });

    test('ketukan kedua saat yang pertama berjalan → busy', () async {
      await emit([trial]);

      final first = viewModel().enableReminders();
      final second = viewModel().enableReminders();

      expect(await second, EnableRemindersResult.busy);
      expect(await first, EnableRemindersResult.settingsOpened);
      expect(permission.requests, 1);

      // Setelah selesai, tombol bisa dipakai lagi.
      expect(
        await viewModel().enableReminders(),
        EnableRemindersResult.settingsOpened,
      );
    });
  });
}
