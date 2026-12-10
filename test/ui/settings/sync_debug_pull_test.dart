import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/data/services/subscription_sync_service.dart';
import 'package:subscription_tracker/ui/settings/view_models/sync_debug_view_model.dart';

import '../../fakes/fake_subscription_server.dart';
import '../../fakes/sync_dtos.dart';
import '../../helpers/test_providers.dart';

// Tugas B.3.4: baris debug "Sinkronkan (debug)" menjalankan putaran lengkap
// (syncAndPull) dan menulis "ditarik N · dihapus M" hanya bila salah satunya
// lebih dari 0 (keputusan K3).

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  group('syncDebugMessage dengan hasil pull', () {
    test('ditarik dan dihapus ditulis bila ada', () {
      expect(
        syncDebugMessage(
          const SyncReport(pushed: 1, pulled: 2, removedByPull: 1),
          const [],
        ),
        'Terkirim 1 · gagal 0 · konflik 0 · ditarik 2 · dihapus 1',
      );
    });

    test('hanya dihapus: tetap menulis keduanya', () {
      expect(
        syncDebugMessage(const SyncReport(removedByPull: 3), const []),
        'Terkirim 0 · gagal 0 · konflik 0 · ditarik 0 · dihapus 3',
      );
    });

    test('tanpa hasil pull: teks B.3.3 tidak berubah', () {
      expect(
        syncDebugMessage(const SyncReport(pushed: 1), const []),
        'Terkirim 1 · gagal 0 · konflik 0',
      );
    });
  });

  test(
    'ViewModel memakai syncAndPull: langganan dari server ditarik',
    () async {
      final server = FakeSubscriptionServer();
      server.addOnServer(
        dataJson(serverDto(id: 0, clientRef: 'lain')),
        clientRef: 'lain',
      );
      final container = createTestContainer(httpAdapter: server);
      addTearDown(container.dispose);
      container.listen(syncDebugViewModelProvider, (_, _) {});

      await container.read(syncDebugViewModelProvider.notifier).sync();

      expect(server.requests, ['GET /subscriptions']);
      expect(
        container.read(syncDebugViewModelProvider).message,
        'Terkirim 0 · gagal 0 · konflik 0 · ditarik 1 · dihapus 0',
      );
    },
  );
}
