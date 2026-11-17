import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/ui/core/daily_maintenance_provider.dart';
import 'package:subscription_tracker/ui/core/today_provider.dart';

import '../../fakes/fake_subscription_repository.dart';

void main() {
  late FakeSubscriptionRepository repo;
  late DateTime today;
  late ProviderContainer container;

  final trial = testSubscription(
    nextPaymentDate: DateTime.utc(2026, 11, 17),
    status: SubscriptionStatus.trial,
    trialStartDate: DateTime.utc(2026, 11, 10),
    trialEndDate: DateTime.utc(2026, 11, 17),
    priceAfterTrialIdr: 54990,
  );

  setUp(() {
    repo = FakeSubscriptionRepository();
    today = DateTime.utc(2026, 11, 17);
    container = ProviderContainer(
      overrides: [
        subscriptionRepositoryProvider.overrideWithValue(repo),
        // Membaca variabel `today`, supaya test bisa mengganti hari lalu
        // meng-invalidate provider seperti saat aplikasi di-resume.
        todayProvider.overrideWith((ref) => today),
      ],
      retry: (_, _) => null,
    );
  });

  tearDown(() async {
    container.dispose();
    await repo.close();
  });

  /// Menunggu rutinitas yang sedang berjalan dengan isi database [trial].
  Future<({int updated, int skipped})> runWithTrial() {
    final result = container.read(dailyMaintenanceProvider.future);
    repo.emit([trial]);
    return result;
  }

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
    expect(repo.watchAllCount, 1);

    await resumeOn(DateTime.utc(2026, 11, 18));

    expect(await runWithTrial(), (updated: 1, skipped: 0));
    expect(repo.watchAllCount, 2);
    expect(repo.updated.single.status, SubscriptionStatus.active);
  });

  test('resume di hari yang sama: rutinitas tidak berjalan ulang', () async {
    await runWithTrial();

    await resumeOn(DateTime.utc(2026, 11, 17));
    await container.read(dailyMaintenanceProvider.future);

    expect(repo.watchAllCount, 1);
  });
}
