import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/api/api_client.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/services/server_health_service.dart';
import 'package:subscription_tracker/ui/settings/view_models/server_check_view_model.dart';

import '../../fakes/fake_http_adapter.dart';
import '../../helpers/test_providers.dart';

// Tugas B.2.1: baris "Server … [Cek server]" di alat debug Pengaturan.
void main() {
  const baseUrl = 'http://server.test:8080';
  late FakeHttpAdapter adapter;
  late ProviderContainer container;

  setUp(() {
    adapter = FakeHttpAdapter(
      (_) => const FakeHttpResponse(200, {'status': 'UP'}),
    );
    container = createTestContainer(
      overrides: [
        apiBaseUrlProvider.overrideWithValue(baseUrl),
        apiClientProvider.overrideWithValue(
          ApiClient(baseUrl, adapter: adapter),
        ),
      ],
    );
  });

  tearDown(() => container.dispose());

  ServerCheckState state() => container.read(serverCheckViewModelProvider);

  test('awal: menampilkan alamat, belum ada hasil, tanpa request', () {
    expect(state().baseUrl, baseUrl);
    expect(state().isChecking, isFalse);
    expect(state().result, isNull);
    expect(adapter.requests, isEmpty);
  });

  test('server menyala → terhubung', () async {
    final sub = container.listen(serverCheckViewModelProvider, (_, _) {});
    addTearDown(sub.close);

    await container.read(serverCheckViewModelProvider.notifier).check();

    expect(state().isChecking, isFalse);
    expect(state().result, ServerHealth.connected);
  });

  test(
    'server mati → tidak dapat dihubungi; isChecking selama menunggu',
    () async {
      final sub = container.listen(serverCheckViewModelProvider, (_, _) {});
      addTearDown(sub.close);
      adapter.handler = (options) => throw DioException.connectionError(
        requestOptions: options,
        reason: 'Connection refused',
      );

      // Belum di-await: isChecking sudah true sebelum jawaban datang.
      final checking = container
          .read(serverCheckViewModelProvider.notifier)
          .check();
      expect(state().isChecking, isTrue);
      await checking;

      expect(state().isChecking, isFalse);
      expect(state().result, ServerHealth.unreachable);
    },
  );

  test(
    'ketuk lagi selama masih mengecek → tidak mengirim request kedua',
    () async {
      final sub = container.listen(serverCheckViewModelProvider, (_, _) {});
      addTearDown(sub.close);
      final notifier = container.read(serverCheckViewModelProvider.notifier);

      await Future.wait([notifier.check(), notifier.check()]);

      expect(adapter.requests, hasLength(1));
    },
  );
}
