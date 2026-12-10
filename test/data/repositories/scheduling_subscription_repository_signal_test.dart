import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/data/repositories/scheduling_subscription_repository.dart';
import 'package:subscription_tracker/utils/serial_task_queue.dart';

import '../../fakes/fake_notification_service.dart';
import '../../fakes/fake_subscription_repository.dart';

// Tugas B.3.5: `onChanged` di SchedulingSubscriptionRepository, pemicu
// sinkronisasi ±2 detik setelah perubahan (architecture.md 7.4.3). Test lama
// repository ini ada di scheduling_subscription_repository_test.dart dan tidak
// diubah.

void main() {
  late FakeSubscriptionRepository inner;
  late int changes;
  late SchedulingSubscriptionRepository repo;

  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  setUp(() {
    inner = FakeSubscriptionRepository();
    changes = 0;
    repo = SchedulingSubscriptionRepository(
      inner,
      FakeNotificationService(),
      queue: SerialTaskQueue(),
      clock: () => DateTime(2026, 11, 17, 8),
      onChanged: () => changes++,
    );
  });

  tearDown(() => inner.close());

  test('add, update, dan delete yang berhasil masing-masing mengabari '
      'sekali', () async {
    final saved = await repo.add(testSubscription().copyWith(id: () => null));
    expect(changes, 1);

    await repo.update(saved.copyWith(priceIdr: 60000));
    expect(changes, 2);

    await repo.delete(saved.id!);
    expect(changes, 3);
  });

  test('penulisan yang gagal tidak mengabari', () async {
    inner
      ..addError = StateError('database gagal')
      ..updateError = StateError('database gagal')
      ..deleteError = StateError('database gagal');

    await expectLater(
      repo.add(testSubscription().copyWith(id: () => null)),
      throwsStateError,
    );
    await expectLater(repo.update(testSubscription()), throwsStateError);
    await expectLater(repo.delete(1), throwsStateError);

    expect(changes, 0);
  });

  test('membaca data tidak mengabari', () async {
    await repo.getById(1);
    repo.watchAll();

    expect(changes, 0);
  });

  test('tanpa onChanged (bawaan) tetap berjalan seperti sebelumnya', () async {
    final plain = SchedulingSubscriptionRepository(
      inner,
      FakeNotificationService(),
      queue: SerialTaskQueue(),
    );

    final saved = await plain.add(testSubscription().copyWith(id: () => null));
    await plain.delete(saved.id!);

    expect(inner.deletedIds, [saved.id]);
  });
}
