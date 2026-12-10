import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';

import '../fakes/fake_subscription_server.dart';
import '../helpers/test_providers.dart';

// Tugas B.3.3: provider sinkronisasi. Test provider lama ada di
// providers_test.dart dan tidak diubah.

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  test('service, store, dan API keepAlive: objek yang sama setiap dibaca', () {
    final container = createTestContainer();
    addTearDown(container.dispose);

    expect(
      container.read(subscriptionSyncServiceProvider),
      same(container.read(subscriptionSyncServiceProvider)),
    );
    expect(
      container.read(subscriptionSyncStoreProvider),
      same(container.read(subscriptionSyncStoreProvider)),
    );
    expect(
      container.read(subscriptionApiProvider),
      same(container.read(subscriptionApiProvider)),
    );
  });

  test('store memakai database yang sama dengan repository, API memakai '
      'ApiClient yang sama (token terpasang)', () async {
    final server = FakeSubscriptionServer();
    final container = createTestContainer(httpAdapter: server);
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

    expect(
      await container.read(subscriptionSyncStoreProvider).pendingChanges(),
      hasLength(1),
    );
    final report = await container.read(subscriptionSyncServiceProvider).sync();
    expect(report.pushed, 1);
    expect(server.rows, hasLength(1));
  });
}
