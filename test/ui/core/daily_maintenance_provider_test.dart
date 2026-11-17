import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/ui/core/daily_maintenance_provider.dart';
import 'package:subscription_tracker/ui/core/today_provider.dart';

import '../../fakes/fake_notification_service.dart';
import '../../fakes/fake_subscription_repository.dart';
import '../../fakes/in_memory_subscription_repository.dart';

void main() {
  late InMemorySubscriptionRepository repo;
  late DateTime today;
  late ProviderContainer container;

  final trial = testSubscription(
    nextPaymentDate: DateTime.utc(2026, 11, 17),
    status: SubscriptionStatus.trial,
    trialStartDate: DateTime.utc(2026, 11, 10),
    trialEndDate: DateTime.utc(2026, 11, 17),
    priceAfterTrialIdr: 54990,
  );

  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  setUp(() {
    repo = InMemorySubscriptionRepository([trial]);
    today = DateTime.utc(2026, 11, 17);
    container = ProviderContainer(
      overrides: [
        subscriptionRepositoryProvider.overrideWithValue(repo),
        // Rutinitas ikut menjadwalkan ulang pengingat (tugas 6.3).
        notificationServiceProvider.overrideWithValue(
          FakeNotificationService(),
        ),
        // Membaca variabel `today`, supaya test bisa mengganti hari lalu
        // meng-invalidate provider seperti saat aplikasi di-resume.
        todayProvider.overrideWith((ref) => today),
      ],
      retry: (_, _) => null,
    );
  });

  tearDown(() => container.dispose());

  /// Menunggu rutinitas yang sedang berjalan dengan isi database [trial].
  Future<({int updated, int skipped})> runWithTrial() =>
      container.read(dailyMaintenanceProvider.future);

  /// Simulasi aplikasi kembali dari latar belakang pada tanggal [date].
  Future<void> resumeOn(DateTime date) async {
    today = date;
    container.invalidate(todayProvider);
    await container.pump();
  }

  // BR-06: dijalankan saat aplikasi dibuka dengan tanggal todayProvider.
  test('hari ini sesudah trial berakhir: trial dikonversi', () async {
    today = DateTime.utc(2026, 11, 18);

    expect(await runWithTrial(), (updated: 1, skipped: 0));
    expect(repo.updated.single.status, SubscriptionStatus.active);
    expect(repo.updated.single.statusChangedAt, DateTime.utc(2026, 11, 18));
  });

  test('dibuka lagi keesokan harinya: rutinitas berjalan ulang', () async {
    expect(await runWithTrial(), (updated: 0, skipped: 0));
    // Satu rutinitas membaca data dua kali: konversi dan jadwal ulang
    // (tugas 6.3).
    expect(repo.watchAllCount, 2);

    await resumeOn(DateTime.utc(2026, 11, 18));

    expect(await runWithTrial(), (updated: 1, skipped: 0));
    expect(repo.watchAllCount, 4);
    expect(repo.updated.single.status, SubscriptionStatus.active);
  });

  test('resume di hari yang sama: rutinitas tidak berjalan ulang', () async {
    await runWithTrial();
    expect(repo.watchAllCount, 2);

    await resumeOn(DateTime.utc(2026, 11, 17));
    await container.read(dailyMaintenanceProvider.future);

    expect(repo.watchAllCount, 2);
  });
}
