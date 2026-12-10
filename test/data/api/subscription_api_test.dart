import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/api/api_client.dart';
import 'package:subscription_tracker/data/api/auth_interceptor.dart';
import 'package:subscription_tracker/data/api/subscription_api.dart';
import 'package:subscription_tracker/data/api/subscription_api_failure.dart';
import 'package:subscription_tracker/data/api/subscription_dto.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';

import '../../fakes/fake_http_adapter.dart';
import '../../fakes/fake_token_storage.dart';
import '../../fakes/subscription_examples.dart';

// Tugas B.3.2: SubscriptionApi dan pemetaan kegagalannya (architecture.md
// 7.4.3, 7.4.4). Hanya FakeHttpAdapter; tidak ada server atau socket.
void main() {
  const baseUrl = 'http://server.test:8080';
  const token = 'eyJ.token-langganan.sig';
  const session = AuthSession(
    accessToken: token,
    userId: 7,
    email: 'budi@mail.com',
  );

  late List<String> rejectedTokens;

  setUp(() => rejectedTokens = []);

  /// [SubscriptionApi] di atas ApiClient + AuthInterceptor sungguhan, seperti
  /// `apiClientProvider`.
  SubscriptionApi apiWith(FakeHttpAdapter adapter) {
    final client = ApiClient(baseUrl, adapter: adapter);
    client.dio.interceptors.add(
      AuthInterceptor(FakeTokenStorage(session), rejectedTokens.add),
    );
    addTearDown(client.close);
    return SubscriptionApi(client);
  }

  /// Jawaban server untuk contoh body [example] (semua kunci data ada).
  Map<String, Object?> serverJson(
    String example, {
    int id = 41,
    String clientRef = 'ref_netflix_0000000001',
    int version = 0,
  }) {
    final body = Map<String, Object?>.from(
      jsonDecode(example) as Map<String, Object?>,
    )..remove('version');
    return {
      'id': id,
      'clientRef': clientRef,
      for (final key in SubscriptionDto.dataKeys)
        key: key == 'isConverted' ? false : null,
      ...body,
      'version': version,
      'createdAt': '2026-12-08T09:15:30.123Z',
      'updatedAt': '2026-12-08T09:15:30.123Z',
    };
  }

  const local = SubscriptionDto(
    clientRef: 'ref_netflix_0000000001',
    name: 'Netflix',
    priceIdr: 54990,
    billingPeriod: BillingPeriod.monthly,
    billingDay: 12,
    nextPaymentDate: '2026-12-12',
    status: SubscriptionStatus.active,
    statusChangedAt: '2026-12-08',
    categoryId: 1,
    catalogServiceId: 1,
    reminderDaysBefore: 3,
    isConverted: false,
  );

  final synced = SubscriptionDto.fromJson(serverJson(exampleBulanan));

  FakeHttpAdapter answer(int status, [Object? json]) =>
      FakeHttpAdapter((_) => FakeHttpResponse(status, json));

  Map<String, Object?> problem(
    int status,
    String code, [
    Map<String, String>? errors,
  ]) => {
    'status': status,
    'title': 'Error',
    'detail': 'Detail dari server',
    'instance': '/api/v1/subscriptions',
    'code': code,
    'errors': ?errors,
  };

  Future<SubscriptionApiFailure> failure(Future<Object?> request) async {
    try {
      await request;
    } on SubscriptionApiFailure catch (e) {
      return e;
    }
    fail('Request seharusnya gagal');
  }

  group('request yang dikirim', () {
    test('fetchAll: GET /api/v1/subscriptions dengan token', () async {
      final adapter = answer(200, []);

      await apiWith(adapter).fetchAll();

      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(request.uri.toString(), '$baseUrl/api/v1/subscriptions');
      expect(request.headers['Authorization'], 'Bearer $token');
    });

    test('fetchOne: GET /api/v1/subscriptions/{remoteId}', () async {
      final adapter = answer(200, serverJson(exampleBulanan));

      await apiWith(adapter).fetchOne(41);

      expect(adapter.requests.single.method, 'GET');
      expect(adapter.requests.single.uri.path, '/api/v1/subscriptions/41');
    });

    test('create: POST dengan clientRef dan semua kunci data, '
        'null eksplisit', () async {
      final adapter = answer(201, serverJson(exampleBulanan));

      await apiWith(adapter).create(local);

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.uri.path, '/api/v1/subscriptions');
      expect(request.data, local.toCreateJson());
      expect(request.data, containsPair('trialStartDate', null));
      expect(request.data, isNot(contains('id')));
      expect(request.data, isNot(contains('version')));
    });

    test('update: PUT /{remoteId} dengan isi lengkap + version', () async {
      final adapter = answer(200, serverJson(exampleBulanan, version: 1));

      await apiWith(adapter).update(synced);

      final request = adapter.requests.single;
      expect(request.method, 'PUT');
      expect(request.uri.path, '/api/v1/subscriptions/41');
      expect(request.data, synced.toUpdateJson());
      expect(request.data, containsPair('version', 0));
      expect(request.data, isNot(contains('clientRef')));
    });

    test('delete: DELETE /{remoteId}', () async {
      final adapter = answer(204);

      await apiWith(adapter).delete(41);

      expect(adapter.requests.single.method, 'DELETE');
      expect(adapter.requests.single.uri.path, '/api/v1/subscriptions/41');
    });

    test('update tanpa remoteId atau version → ArgumentError, '
        'tidak ada request', () async {
      final adapter = answer(200, serverJson(exampleBulanan));
      final api = apiWith(adapter);

      await expectLater(api.update(local), throwsArgumentError);
      expect(adapter.requests, isEmpty);
    });
  });

  group('jawaban berhasil', () {
    test('fetchAll: daftar kosong', () async {
      expect(await apiWith(answer(200, [])).fetchAll(), isEmpty);
    });

    test('fetchAll: semua item terbaca berurutan', () async {
      final adapter = answer(200, [
        serverJson(exampleBulanan, id: 1, clientRef: 'a'),
        serverJson(exampleTrial, id: 2, clientRef: 'b'),
        serverJson(exampleTahunan, id: 3, clientRef: 'c'),
      ]);

      final list = await apiWith(adapter).fetchAll();

      expect([for (final s in list) s.remoteId], [1, 2, 3]);
      expect(list[1].status, SubscriptionStatus.trial);
      expect(list[2].billingMonth, 3);
    });

    test(
      'create 201 → created true, remoteId dan version dari server',
      () async {
        final result = await apiWith(
          answer(201, serverJson(exampleBulanan, id: 55, version: 0)),
        ).create(local);

        expect(result.created, isTrue);
        expect(result.subscription.remoteId, 55);
        expect(result.subscription.version, 0);
      },
    );

    test('create 200 (clientRef sudah ada, SY-3) → created false, '
        'isi yang tersimpan di server dikembalikan', () async {
      // Server mengabaikan isi request dan menjawab data lama.
      final stored = serverJson(exampleBulanan, id: 55, version: 2)
        ..['priceIdr'] = 49990;

      final result = await apiWith(answer(200, stored)).create(local);

      expect(result.created, isFalse);
      expect(result.subscription.remoteId, 55);
      expect(result.subscription.version, 2);
      expect(result.subscription.priceIdr, 49990);
    });

    test('update 200 → version baru dari server', () async {
      final updated = await apiWith(
        answer(200, serverJson(exampleUbah, version: 1)),
      ).update(synced);

      expect(updated.version, 1);
      expect(updated.priceIdr, 65990);
    });
  });

  group('jawaban 2xx yang tidak sesuai kontrak → RemoteUnexpected', () {
    final cases =
        <String, (FakeHttpAdapter, Future<Object?> Function(SubscriptionApi))>{
          'fetchAll: satu item rusak, seluruh daftar ditolak': (
            answer(200, [
              serverJson(exampleBulanan, id: 1),
              serverJson(exampleTrial, id: 2)..['priceIdr'] = '59990',
            ]),
            (api) => api.fetchAll(),
          ),
          'fetchAll: body objek, bukan array': (
            answer(200, serverJson(exampleBulanan)),
            (api) => api.fetchAll(),
          ),
          'fetchAll: halaman HTML 200 (login Wi-Fi publik)': (
            FakeHttpAdapter(
              (_) =>
                  const FakeHttpResponse.raw(200, '<html>Login Wi-Fi</html>'),
            ),
            (api) => api.fetchAll(),
          ),
          'fetchOne: id jawaban beda dengan yang diminta': (
            answer(200, serverJson(exampleBulanan, id: 99)),
            (api) => api.fetchOne(41),
          ),
          'create: clientRef jawaban beda': (
            answer(201, serverJson(exampleBulanan, clientRef: 'lain')),
            (api) => api.create(local),
          ),
          'create: status 202': (
            answer(202, serverJson(exampleBulanan)),
            (api) => api.create(local),
          ),
          'update: id jawaban beda': (
            answer(200, serverJson(exampleBulanan, id: 99)),
            (api) => api.update(synced),
          ),
          'update: body kosong': (answer(200), (api) => api.update(synced)),
          'delete: status 200, bukan 204': (
            answer(200, {'ok': true}),
            (api) => api.delete(41),
          ),
        };

    for (final MapEntry(key: label, value: (adapter, call)) in cases.entries) {
      test(label, () async {
        expect(await failure(call(apiWith(adapter))), isA<RemoteUnexpected>());
      });
    }
  });

  group('pemetaan error (status + code)', () {
    final calls = <String, Future<Object?> Function(SubscriptionApi)>{
      'fetchAll': (api) => api.fetchAll(),
      'fetchOne': (api) => api.fetchOne(41),
      'create': (api) => api.create(local),
      'update': (api) => api.update(synced),
      'delete': (api) => api.delete(41),
    };

    final cases = <String, (FakeHttpAdapter Function(), Matcher)>{
      '404 SUBSCRIPTION_NOT_FOUND → RemoteNotFound': (
        () => answer(404, problem(404, 'SUBSCRIPTION_NOT_FOUND')),
        isA<RemoteNotFound>(),
      ),
      '404 tanpa code (HTML proxy) → RemoteUnexpected, bukan dihapus': (
        () => FakeHttpAdapter(
          (_) => const FakeHttpResponse.raw(404, '<html>Not Found</html>'),
        ),
        isA<RemoteUnexpected>(),
      ),
      '404 dengan code lain → RemoteUnexpected': (
        () => answer(404, problem(404, 'NOT_FOUND')),
        isA<RemoteUnexpected>(),
      ),
      '409 SUBSCRIPTION_CONFLICT → RemoteConflict': (
        () => answer(409, problem(409, 'SUBSCRIPTION_CONFLICT')),
        isA<RemoteConflict>(),
      ),
      '409 EMAIL_TAKEN → RemoteUnexpected': (
        () => answer(409, problem(409, 'EMAIL_TAKEN')),
        isA<RemoteUnexpected>(),
      ),
      '400 VALIDATION → RemoteRejected dengan pesan per kolom': (
        () => answer(
          400,
          problem(400, 'VALIDATION', {
            'reminderDaysBefore':
                'Untuk siklus mingguan, pengingat hanya boleh 1 atau 3 hari '
                'sebelum.',
          }),
        ),
        isA<RemoteRejected>().having((f) => f.fieldErrors, 'fieldErrors', {
          'reminderDaysBefore':
              'Untuk siklus mingguan, pengingat hanya boleh 1 atau 3 hari '
              'sebelum.',
        }),
      ),
      '400 MALFORMED_REQUEST → RemoteUnexpected': (
        () => answer(400, problem(400, 'MALFORMED_REQUEST')),
        isA<RemoteUnexpected>(),
      ),
      '401 UNAUTHORIZED → RemoteSessionExpired': (
        () => answer(401, problem(401, 'UNAUTHORIZED')),
        isA<RemoteSessionExpired>(),
      ),
      '401 tanpa code → RemoteUnexpected': (
        () => answer(401),
        isA<RemoteUnexpected>(),
      ),
      '500 → RemoteServerError': (
        () => answer(500, problem(500, 'INTERNAL_ERROR')),
        isA<RemoteServerError>().having((f) => f.statusCode, 'status', 500),
      ),
      '503 HTML → RemoteServerError': (
        () => FakeHttpAdapter(
          (_) => const FakeHttpResponse.raw(503, '<html>Busy</html>'),
        ),
        isA<RemoteServerError>().having((f) => f.statusCode, 'status', 503),
      ),
      'server mati (connectionError) → RemoteUnreachable': (
        () => FakeHttpAdapter(
          (options) => throw DioException.connectionError(
            requestOptions: options,
            reason: 'Connection refused',
          ),
        ),
        isA<RemoteUnreachable>(),
      ),
      'connectionTimeout → RemoteUnreachable': (
        () => FakeHttpAdapter(
          (options) => throw DioException.connectionTimeout(
            timeout: ApiClient.connectTimeout,
            requestOptions: options,
          ),
        ),
        isA<RemoteUnreachable>(),
      ),
      'receiveTimeout (POST mungkin sudah sampai) → RemoteUnreachable': (
        () => FakeHttpAdapter(
          (options) => throw DioException.receiveTimeout(
            timeout: ApiClient.receiveTimeout,
            requestOptions: options,
          ),
        ),
        isA<RemoteUnreachable>(),
      ),
      'sertifikat ditolak → RemoteUnexpected': (
        () => FakeHttpAdapter(
          (options) =>
              throw DioException.badCertificate(requestOptions: options),
        ),
        isA<RemoteUnexpected>(),
      ),
    };

    for (final MapEntry(key: callName, value: call) in calls.entries) {
      for (final MapEntry(key: label, value: (adapter, matcher))
          in cases.entries) {
        test('$callName: $label', () async {
          expect(await failure(call(apiWith(adapter()))), matcher);
        });
      }
    }

    test('401 UNAUTHORIZED tetap dilaporkan AuthInterceptor ke '
        'SessionRejectionSignal (aturan B.2.8)', () async {
      await failure(
        apiWith(answer(401, problem(401, 'UNAUTHORIZED'))).fetchAll(),
      );

      expect(rejectedTokens, [token]);
    });

    test('409 tidak melaporkan sesi ditolak', () async {
      await failure(
        apiWith(answer(409, problem(409, 'SUBSCRIPTION_CONFLICT')))
            .update(synced),
      );

      expect(rejectedTokens, isEmpty);
    });
  });
}
