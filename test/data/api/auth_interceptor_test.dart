import 'package:dio/dio.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/api/api_client.dart';
import 'package:subscription_tracker/data/api/api_error.dart';
import 'package:subscription_tracker/data/api/auth_interceptor.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';

import '../../fakes/fake_http_adapter.dart';
import '../../fakes/fake_token_storage.dart';
import '../../fakes/offline_http_adapter.dart';

// Tugas B.2.8: AuthInterceptor (US-01, K4, architecture.md 7.3). Hanya
// adapter palsu dan FakeTokenStorage; tidak ada server, socket, atau Keychain.
void main() {
  const baseUrl = 'http://server.test:8080';
  const token = 'eyJ.rahasia-sekali.sig';
  const session = AuthSession(
    accessToken: token,
    userId: 7,
    email: 'budi@mail.com',
  );

  late FakeTokenStorage storage;
  late List<String> rejected;

  setUp(() {
    storage = FakeTokenStorage(session);
    rejected = [];
  });

  ApiClient clientWith(HttpClientAdapter adapter) {
    final client = ApiClient(baseUrl, adapter: adapter);
    client.dio.interceptors.add(AuthInterceptor(storage, rejected.add));
    addTearDown(client.close);
    return client;
  }

  FakeHttpAdapter answer(int status, [Object? json]) =>
      FakeHttpAdapter((_) => FakeHttpResponse(status, json));

  FakeHttpAdapter problem(int status, String code) => answer(status, {
    'status': status,
    'title': 'Error',
    'detail': 'Detail dari server',
    'code': code,
  });

  /// Request yang dikirim lalu ditolak dengan [DioException].
  Future<DioException> failing(Future<Object?> request) async {
    try {
      await request;
    } on DioException catch (e) {
      return e;
    }
    fail('Request seharusnya gagal');
  }

  group('menempel token', () {
    test(
      'endpoint berlogin di /api/v1 → Authorization: Bearer <token>',
      () async {
        final adapter = answer(200, {'ok': true});

        await clientWith(adapter).dio.get<Object?>('/subscriptions');

        expect(
          adapter.requests.single.headers['Authorization'],
          'Bearer $token',
        );
      },
    );

    for (final path in ['/auth/login', '/auth/register']) {
      test('$path tidak diberi header', () async {
        final adapter = answer(200, {'ok': true});

        await clientWith(adapter).dio.post<Object?>(path, data: {});

        expect(
          adapter.requests.single.headers.containsKey('Authorization'),
          isFalse,
        );
      });
    }

    test('alamat di luar /api/v1 (cek server) tidak diberi header', () async {
      final adapter = answer(200, {'status': 'UP'});
      final client = clientWith(adapter);

      await client.dio.get<Object?>(client.serverUrl('/actuator/health'));

      expect(
        adapter.requests.single.headers.containsKey('Authorization'),
        isFalse,
      );
    });

    test('header Authorization yang sudah ada tidak ditimpa, tanpa membaca '
        'penyimpanan', () async {
      final adapter = answer(200, {'ok': true});
      storage.readError = StateError('tidak boleh dibaca');

      await clientWith(adapter).dio.get<Object?>(
        '/auth/me',
        options: Options(headers: {'Authorization': 'Bearer token-lain'}),
      );

      expect(
        adapter.requests.single.headers['Authorization'],
        'Bearer token-lain',
      );
    });

    test(
      'header yang sudah ada ditulis huruf kecil juga tidak ditimpa',
      () async {
        final adapter = answer(200, {'ok': true});

        await clientWith(adapter).dio.get<Object?>(
          '/auth/me',
          options: Options(headers: {'authorization': 'Bearer token-lain'}),
        );

        expect(
          adapter.requests.single.headers['Authorization'],
          'Bearer token-lain',
        );
      },
    );

    test('belum masuk → request dikirim tanpa header', () async {
      final adapter = answer(200, {'ok': true});
      storage.session = null;

      await clientWith(adapter).dio.get<Object?>('/subscriptions');

      expect(
        adapter.requests.single.headers.containsKey('Authorization'),
        isFalse,
      );
    });

    test(
      'sesi tidak terbaca → request tidak dikirim, tidak ada sinyal',
      () async {
        final adapter = answer(200, {'ok': true});
        storage.readError = PlatformException(code: 'Keychain terkunci');

        final error = await failing(
          clientWith(adapter).dio.get<Object?>('/subscriptions'),
        );

        expect(adapter.requests, isEmpty);
        expect(error.error, isA<PlatformException>());
        expect(rejected, isEmpty);
      },
    );
  });

  group('401 UNAUTHORIZED', () {
    test('request bertoken → sinyal berisi token itu, error tetap sampai ke '
        'pemanggil', () async {
      final error = await failing(
        clientWith(problem(401, 'UNAUTHORIZED')).dio
            .get<Object?>('/subscriptions'),
      );

      expect(rejected, [token]);
      expect(
        ApiError.fromDioException(error),
        isA<ApiProblem>().having((p) => p.code, 'code', 'UNAUTHORIZED'),
      );
    });

    test('token dari pemanggil (fetchProfile) juga dilaporkan', () async {
      await failing(
        clientWith(problem(401, 'UNAUTHORIZED')).dio.get<Object?>(
          '/auth/me',
          options: Options(headers: {'Authorization': 'Bearer token-lain'}),
        ),
      );

      expect(rejected, ['token-lain']);
    });

    test('INVALID_CREDENTIALS dari login tidak dilaporkan', () async {
      await failing(
        clientWith(problem(401, 'INVALID_CREDENTIALS')).dio
            .post<Object?>('/auth/login', data: {}),
      );

      expect(rejected, isEmpty);
    });

    test('UNAUTHORIZED dari login (bila ada) tidak dilaporkan', () async {
      await failing(
        clientWith(problem(401, 'UNAUTHORIZED')).dio
            .post<Object?>('/auth/login', data: {}),
      );

      expect(rejected, isEmpty);
    });

    test('401 tanpa token (belum masuk) tidak dilaporkan', () async {
      storage.session = null;

      await failing(
        clientWith(problem(401, 'UNAUTHORIZED')).dio
            .get<Object?>('/subscriptions'),
      );

      expect(rejected, isEmpty);
    });

    test(
      '401 tanpa code atau dengan body bukan JSON tidak dilaporkan',
      () async {
        await failing(
          clientWith(answer(401)).dio.get<Object?>('/subscriptions'),
        );
        await failing(
          clientWith(
            FakeHttpAdapter((_) => const FakeHttpResponse.raw(401, '<html>')),
          ).dio.get<Object?>('/subscriptions'),
        );

        expect(rejected, isEmpty);
      },
    );

    test('status lain dan server mati tidak dilaporkan', () async {
      await failing(
        clientWith(problem(403, 'UNAUTHORIZED')).dio.get<Object?>('/x'),
      );
      await failing(
        clientWith(problem(500, 'INTERNAL_ERROR')).dio.get<Object?>('/x'),
      );
      await failing(clientWith(OfflineHttpAdapter()).dio.get<Object?>('/x'));

      expect(rejected, isEmpty);
    });
  });

  test('token tidak muncul di teks error', () async {
    final error = await failing(
      clientWith(problem(401, 'UNAUTHORIZED')).dio.get<Object?>('/x'),
    );

    expect('$error', isNot(contains(token)));
    expect('${ApiError.fromDioException(error)}', isNot(contains(token)));
  });
}
