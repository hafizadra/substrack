import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/api/api_client.dart';
import 'package:subscription_tracker/data/api/api_error.dart';

import '../../fakes/fake_http_adapter.dart';

// Tugas B.2.2: DioException → ApiError (US-01, architecture.md 7.2–7.3).
// Request melewati ApiClient asli dengan adapter palsu, supaya cara dio
// membaca body (JSON, HTML, JSON rusak) ikut teruji.
void main() {
  /// Mengirim satu request yang dijawab [handler], lalu mengembalikan
  /// ApiError hasil terjemahan DioException-nya.
  Future<ApiError> errorFrom(FakeHttpHandler handler) async {
    final client = ApiClient(
      'http://server.test:8080',
      adapter: FakeHttpAdapter(handler),
    );
    addTearDown(client.close);
    try {
      await client.dio.post<Object?>('/auth/login', data: {'email': 'a@b.c'});
    } on DioException catch (e) {
      return ApiError.fromDioException(e);
    }
    fail('Request seharusnya gagal');
  }

  group('jaringan → ApiUnreachable', () {
    test('koneksi ditolak', () async {
      final error = await errorFrom(
        (o) => throw DioException.connectionError(
          requestOptions: o,
          reason: 'Connection refused',
        ),
      );
      expect(error, isA<ApiUnreachable>());
    });

    test('batas waktu koneksi', () async {
      final error = await errorFrom(
        (o) => throw DioException.connectionTimeout(
          timeout: ApiClient.connectTimeout,
          requestOptions: o,
        ),
      );
      expect(error, isA<ApiUnreachable>());
    });

    test('batas waktu kirim', () async {
      final error = await errorFrom(
        (o) => throw DioException.sendTimeout(
          timeout: const Duration(seconds: 5),
          requestOptions: o,
        ),
      );
      expect(error, isA<ApiUnreachable>());
    });

    test('batas waktu terima', () async {
      final error = await errorFrom(
        (o) => throw DioException.receiveTimeout(
          timeout: ApiClient.receiveTimeout,
          requestOptions: o,
        ),
      );
      expect(error, isA<ApiUnreachable>());
    });

    test(
      'socket putus saat membaca jawaban (unknown + SocketException)',
      () async {
        final error = await errorFrom(
          (_) => throw const SocketException('Connection reset by peer'),
        );
        expect(error, isA<ApiUnreachable>());
      },
    );

    test('koneksi ditutup server (unknown + HttpException)', () async {
      final error = await errorFrom(
        (_) => throw const HttpException('Connection closed while receiving'),
      );
      expect(error, isA<ApiUnreachable>());
    });
  });

  test('dibatalkan → ApiCancelled', () async {
    final error = await errorFrom(
      (o) => throw DioException.requestCancelled(
        requestOptions: o,
        reason: 'dibatalkan',
      ),
    );
    expect(error, isA<ApiCancelled>());
  });

  test('sertifikat ditolak → ApiBadCertificate', () async {
    final error = await errorFrom(
      (o) => throw DioException.badCertificate(requestOptions: o),
    );
    expect(error, isA<ApiBadCertificate>());
  });

  test('jabat tangan TLS gagal → ApiBadCertificate', () async {
    final error = await errorFrom(
      (_) => throw const HandshakeException('WRONG_VERSION_NUMBER'),
    );
    expect(error, isA<ApiBadCertificate>());
  });

  group('ProblemDetail → ApiProblem', () {
    test('409 EMAIL_TAKEN: status, code, dan detail terbaca', () async {
      final error = await errorFrom(
        (_) => const FakeHttpResponse(409, {
          'status': 409,
          'title': 'Email sudah digunakan',
          'detail': 'Email sudah digunakan',
          'instance': '/api/v1/auth/register',
          'code': 'EMAIL_TAKEN',
        }),
      );
      expect(
        error,
        isA<ApiProblem>()
            .having((p) => p.statusCode, 'statusCode', 409)
            .having((p) => p.code, 'code', 'EMAIL_TAKEN')
            .having((p) => p.detail, 'detail', 'Email sudah digunakan')
            .having((p) => p.fieldErrors, 'fieldErrors', isEmpty),
      );
    });

    test('400 VALIDATION: errors per kolom terbaca', () async {
      final error = await errorFrom(
        (_) => const FakeHttpResponse(400, {
          'status': 400,
          'detail': 'Periksa kembali isian yang ditandai.',
          'code': 'VALIDATION',
          'errors': {
            'email': 'Format email tidak valid',
            'password': 'Password maksimal 72 byte',
          },
        }),
      );
      expect(
        error,
        isA<ApiProblem>().having((p) => p.fieldErrors, 'fieldErrors', {
          'email': 'Format email tidak valid',
          'password': 'Password maksimal 72 byte',
        }),
      );
    });

    test('errors bukan Map → fieldErrors kosong', () async {
      final error = await errorFrom(
        (_) => const FakeHttpResponse(400, {
          'code': 'VALIDATION',
          'errors': ['email salah'],
        }),
      );
      expect(
        error,
        isA<ApiProblem>()
            .having((p) => p.code, 'code', 'VALIDATION')
            .having((p) => p.fieldErrors, 'fieldErrors', isEmpty),
      );
    });

    test('entri errors yang bukan String dibuang, sisanya dipakai', () async {
      final error = await errorFrom(
        (_) => const FakeHttpResponse(400, {
          'code': 'VALIDATION',
          'errors': {'email': 'Email wajib diisi', 'password': 42},
        }),
      );
      expect(
        error,
        isA<ApiProblem>().having((p) => p.fieldErrors, 'fieldErrors', {
          'email': 'Email wajib diisi',
        }),
      );
    });

    test('code dan detail bukan String → null', () async {
      final error = await errorFrom(
        (_) => const FakeHttpResponse(409, {'code': 17, 'detail': null}),
      );
      expect(
        error,
        isA<ApiProblem>()
            .having((p) => p.statusCode, 'statusCode', 409)
            .having((p) => p.code, 'code', isNull)
            .having((p) => p.detail, 'detail', isNull),
      );
    });

    test('fieldErrors tidak bisa diubah', () async {
      final error = await errorFrom(
        (_) => const FakeHttpResponse(400, {
          'code': 'VALIDATION',
          'errors': {'email': 'Email wajib diisi'},
        }),
      );
      final problem = error as ApiProblem;
      expect(
        () => problem.fieldErrors['email'] = 'lain',
        throwsUnsupportedError,
      );
    });
  });

  group('body bukan ProblemDetail', () {
    test('503 HTML dari proxy → ApiProblem tanpa code', () async {
      final error = await errorFrom(
        (_) => const FakeHttpResponse.raw(
          503,
          '<html><body><h1>503 Service Unavailable</h1></body></html>',
        ),
      );
      expect(
        error,
        isA<ApiProblem>()
            .having((p) => p.statusCode, 'statusCode', 503)
            .having((p) => p.code, 'code', isNull),
      );
    });

    test('500 error bawaan Spring (/error) → ApiProblem tanpa code', () async {
      final error = await errorFrom(
        (_) => const FakeHttpResponse(500, {
          'timestamp': '2026-12-09T10:00:00.000+00:00',
          'status': 500,
          'error': 'Internal Server Error',
          'path': '/api/v1/auth/login',
        }),
      );
      expect(
        error,
        isA<ApiProblem>()
            .having((p) => p.statusCode, 'statusCode', 500)
            .having((p) => p.code, 'code', isNull)
            .having((p) => p.detail, 'detail', isNull),
      );
    });

    test('500 tanpa body → ApiProblem tanpa code', () async {
      final error = await errorFrom((_) => const FakeHttpResponse(500));
      expect(
        error,
        isA<ApiProblem>()
            .having((p) => p.statusCode, 'statusCode', 500)
            .having((p) => p.code, 'code', isNull),
      );
    });

    test('header JSON tetapi isinya HTML → ApiInvalidResponse', () async {
      final error = await errorFrom(
        (_) => const FakeHttpResponse.raw(
          502,
          '<html>Bad Gateway</html>',
          contentType: 'application/json',
        ),
      );
      expect(
        error,
        isA<ApiInvalidResponse>().having(
          (e) => e.cause,
          'cause',
          isA<FormatException>(),
        ),
      );
    });

    test('header JSON tetapi JSON terpotong → ApiInvalidResponse', () async {
      final error = await errorFrom(
        (_) => const FakeHttpResponse.raw(
          400,
          '{"code": "VALIDATION", "err',
          contentType: 'application/json',
        ),
      );
      expect(error, isA<ApiInvalidResponse>());
    });
  });
}
