import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/repositories/subscription_repository.dart';
import 'package:subscription_tracker/data/services/subscription_sync_service.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';

import '../../fakes/fake_subscription_server.dart';
import '../../helpers/test_providers.dart';

// Tugas B.3.5: `SyncReport.uploaded`, jumlah langganan baru yang diterima
// server, untuk pemberitahuan unggah pertama (SY-2).

void main() {
  late FakeSubscriptionServer server;
  late ProviderContainer container;

  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  setUp(() {
    server = FakeSubscriptionServer();
    container = createTestContainer(httpAdapter: server);
  });

  tearDown(() => container.dispose());

  SubscriptionRepository repo() =>
      container.read(subscriptionRepositoryProvider);
  SubscriptionSyncService service() =>
      container.read(subscriptionSyncServiceProvider);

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

  test(
    'hanya POST langganan baru yang dihitung; PUT dan DELETE tidak',
    () async {
      final updated = await repo().add(monthly('Netflix'));
      final deleted = await repo().add(monthly('Spotify'));
      expect((await service().syncAndPull()).uploaded, 2);

      await repo().update(updated.copyWith(priceIdr: 65000));
      await repo().delete(deleted.id!);
      await repo().add(monthly('Canva'));
      final report = await service().syncAndPull();

      expect(report.stoppedBy, isNull);
      expect(report.pushed, 3);
      expect(report.uploaded, 1);
    },
  );

  test('POST yang jawabannya hilang lalu dikirim ulang (200) dihitung sekali '
      'di putaran yang menerimanya', () async {
    await repo().add(monthly('Netflix'));
    server.swallowResponseOf.add('POST');

    final lost = await service().syncAndPull();
    final resent = await service().syncAndPull();

    expect(lost.uploaded, 0);
    expect(lost.stoppedBy, SyncStop.unreachable);
    expect(resent.uploaded, 1);
    expect(server.rows, hasLength(1));
  });

  test(
    'tombstone yang dikirim lewat POST lalu DELETE tidak dihitung',
    () async {
      final saved = await repo().add(monthly('Netflix'));
      server.swallowResponseOf.add('POST');
      await service().syncAndPull();
      await repo().delete(saved.id!);

      final report = await service().syncAndPull();

      expect(report.uploaded, 0);
      expect(server.rows, isEmpty);
    },
  );

  test('offline: tidak ada yang dihitung', () async {
    await repo().add(monthly('Netflix'));
    server.offline = true;

    final report = await service().syncAndPull();

    expect(report.uploaded, 0);
    expect(report.stoppedBy, SyncStop.unreachable);
  });

  test('merge menjumlahkan uploaded', () {
    const a = SyncReport(pushed: 2, uploaded: 1);
    const b = SyncReport(pushed: 3, uploaded: 2);

    expect(a.merge(b).uploaded, 3);
    expect(a.merge(b).pushed, 5);
    expect(a.toString(), contains('uploaded: 1'));
  });
}
