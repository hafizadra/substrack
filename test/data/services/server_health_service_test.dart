import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/api/api_client.dart';
import 'package:subscription_tracker/data/services/server_health_service.dart';

import '../../fakes/fake_http_adapter.dart';

// Tugas B.2.1: tombol debug "Cek server" (architecture.md 7.3).
void main() {
  const baseUrl = 'http://server.test:8080';

  ServerHealthService serviceWith(FakeHttpAdapter adapter) =>
      ServerHealthService(ApiClient(baseUrl, adapter: adapter));

  test('ApiClient mengarah ke /api/v1 dengan timeout 5 dan 10 detik', () {
    final client = ApiClient(baseUrl);
    addTearDown(client.close);

    expect(client.dio.options.baseUrl, '$baseUrl/api/v1');
    expect(client.dio.options.connectTimeout, const Duration(seconds: 5));
    expect(client.dio.options.receiveTimeout, const Duration(seconds: 10));
  });

  group('dengan adapter palsu', () {
    test(
      '200 status UP → terhubung; memanggil /actuator/health di luar /api/v1',
      () async {
        final adapter = FakeHttpAdapter(
          (_) => const FakeHttpResponse(200, {'status': 'UP'}),
        );

        expect(await serviceWith(adapter).check(), ServerHealth.connected);
        expect(adapter.requests.single.method, 'GET');
        expect(
          adapter.requests.single.uri.toString(),
          '$baseUrl/actuator/health',
        );
      },
    );

    test('koneksi ditolak → tidak dapat dihubungi', () async {
      final adapter = FakeHttpAdapter(
        (options) => throw DioException.connectionError(
          requestOptions: options,
          reason: 'Connection refused',
        ),
      );

      expect(await serviceWith(adapter).check(), ServerHealth.unreachable);
    });

    test('batas waktu koneksi habis → tidak dapat dihubungi', () async {
      final adapter = FakeHttpAdapter(
        (options) => throw DioException.connectionTimeout(
          timeout: ApiClient.connectTimeout,
          requestOptions: options,
        ),
      );

      expect(await serviceWith(adapter).check(), ServerHealth.unreachable);
    });

    test(
      'batas waktu menunggu jawaban habis → tidak dapat dihubungi',
      () async {
        final adapter = FakeHttpAdapter(
          (options) => throw DioException.receiveTimeout(
            timeout: ApiClient.receiveTimeout,
            requestOptions: options,
          ),
        );

        expect(await serviceWith(adapter).check(), ServerHealth.unreachable);
      },
    );

    test('503 status DOWN → menjawab tetapi tidak UP', () async {
      final adapter = FakeHttpAdapter(
        (_) => const FakeHttpResponse(503, {'status': 'DOWN'}),
      );

      expect(await serviceWith(adapter).check(), ServerHealth.unhealthy);
    });

    test(
      '404 (port dipakai aplikasi lain) → menjawab tetapi tidak UP',
      () async {
        final adapter = FakeHttpAdapter((_) => const FakeHttpResponse(404));

        expect(await serviceWith(adapter).check(), ServerHealth.unhealthy);
      },
    );

    test('200 tanpa status UP → menjawab tetapi tidak UP', () async {
      final adapter = FakeHttpAdapter(
        (_) => const FakeHttpResponse(200, {'hello': 'world'}),
      );

      expect(await serviceWith(adapter).check(), ServerHealth.unhealthy);
    });
  });

  // Socket sungguhan di 127.0.0.1, supaya pemetaan error dan tipe konten
  // actuator diuji lewat adapter asli Dio, bukan hanya lewat adapter palsu.
  group('dengan socket lokal sungguhan', () {
    test(
      'tipe konten actuator (+json) dibaca sebagai JSON → terhubung',
      () async {
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((request) {
          request.response
            ..headers.set(
              HttpHeaders.contentTypeHeader,
              'application/vnd.spring-boot.actuator.v3+json',
            )
            ..write('{"status":"UP"}')
            ..close();
        });
        final client = ApiClient('http://127.0.0.1:${server.port}');
        addTearDown(client.close);

        expect(
          await ServerHealthService(client).check(),
          ServerHealth.connected,
        );
      },
    );

    test('port tertutup (server mati) → tidak dapat dihubungi', () async {
      // Pinjam port kosong lalu tutup lagi: koneksi ke sana pasti ditolak.
      final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final port = socket.port;
      await socket.close();
      final client = ApiClient('http://127.0.0.1:$port');
      addTearDown(client.close);

      expect(
        await ServerHealthService(client).check(),
        ServerHealth.unreachable,
      );
    });
  });
}
