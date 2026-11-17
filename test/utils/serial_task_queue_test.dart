import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/utils/serial_task_queue.dart';

void main() {
  late SerialTaskQueue queue;

  setUp(() => queue = SerialTaskQueue());

  test('tugas kedua baru mulai setelah tugas pertama selesai', () async {
    final gate = Completer<void>();
    final events = <String>[];

    final first = queue.run(() async {
      events.add('mulai 1');
      await gate.future;
      events.add('selesai 1');
    });
    final second = queue.run(() async => events.add('mulai 2'));

    await pumpEventQueue();
    expect(events, ['mulai 1']);

    gate.complete();
    await Future.wait([first, second]);
    expect(events, ['mulai 1', 'selesai 1', 'mulai 2']);
  });

  test('tugas berjalan sesuai urutan masuk', () async {
    final order = <int>[];
    await Future.wait([
      for (var i = 0; i < 5; i++)
        queue.run(() async {
          // Jeda berbeda-beda; tanpa antrean urutannya akan terbalik.
          await Future<void>.delayed(Duration(milliseconds: 5 - i));
          order.add(i);
        }),
    ]);

    expect(order, [0, 1, 2, 3, 4]);
  });

  test('nilai kembali diteruskan ke pemanggil', () async {
    expect(await queue.run(() async => 42), 42);
  });

  test('tugas yang gagal tidak memacetkan antrean', () async {
    final failed = queue.run<void>(() async => throw StateError('rusak'));
    final next = queue.run(() async => 'lanjut');

    await expectLater(failed, throwsStateError);
    expect(await next, 'lanjut');
  });
}
