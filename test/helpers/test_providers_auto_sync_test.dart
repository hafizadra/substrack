import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/providers.dart';

import 'test_providers.dart';

// Tugas B.3.5: helper test mematikan pemicu sinkronisasi otomatis secara
// bawaan, supaya test lama yang membuka aplikasi tidak mengirim request atau
// meninggalkan timer debounce.

void main() {
  test('bawaan: pemicu otomatis mati', () {
    final container = createTestContainer();
    addTearDown(container.dispose);

    expect(container.read(syncTriggersEnabledProvider), isFalse);
    expect(container.read(syncTriggerProvider).automatic, isFalse);
  });

  test('autoSync: true menyalakannya', () {
    final container = createTestContainer(autoSync: true);
    addTearDown(container.dispose);

    expect(container.read(syncTriggersEnabledProvider), isTrue);
    expect(container.read(syncTriggerProvider).automatic, isTrue);
  });
}
