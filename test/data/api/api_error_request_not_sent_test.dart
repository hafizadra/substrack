import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/api/api_error.dart';
import 'package:subscription_tracker/data/api/subscription_api_failure.dart';

// Tugas B.3.3: `requestNotSent` hanya true bila request pasti belum sampai
// ke server. Dio 5 IOHttpClientAdapter melempar `connectionTimeout` dan
// `connectionError` + SocketException dari `openUrl` (sebelum request
// dikirim), sedangkan `connectionError` + HttpException ("Connection closed
// before full header was received") dari `request.close()`, setelah
// request terkirim.

void main() {
  final options = RequestOptions(path: '/subscriptions');

  bool notSent(DioException e) => switch (ApiError.fromDioException(e)) {
    ApiUnreachable(:final requestNotSent) => requestNotSent,
    final other => fail('Bukan ApiUnreachable: $other'),
  };

  test(
    'koneksi ditolak / tanpa jaringan (SocketException) → belum terkirim',
    () {
      expect(
        notSent(
          DioException.connectionError(
            requestOptions: options,
            reason: 'Connection refused',
            error: const SocketException('Connection refused'),
          ),
        ),
        isTrue,
      );
    },
  );

  test('connectionTimeout → belum terkirim', () {
    expect(
      notSent(
        DioException.connectionTimeout(
          requestOptions: options,
          timeout: const Duration(seconds: 5),
        ),
      ),
      isTrue,
    );
  });

  test('koneksi putus sebelum header jawaban (HttpException) → mungkin '
      'terkirim', () {
    expect(
      notSent(
        DioException.connectionError(
          requestOptions: options,
          reason: 'Connection closed before full header was received',
          error: const HttpException(
            'Connection closed before full header was received',
          ),
        ),
      ),
      isFalse,
    );
  });

  test('connectionError tanpa penyebab yang dikenal → mungkin terkirim', () {
    expect(
      notSent(
        DioException.connectionError(requestOptions: options, reason: 'x'),
      ),
      isFalse,
    );
  });

  test('sendTimeout dan receiveTimeout → mungkin terkirim', () {
    for (final e in [
      DioException.sendTimeout(
        timeout: const Duration(seconds: 1),
        requestOptions: options,
      ),
      DioException.receiveTimeout(
        timeout: const Duration(seconds: 10),
        requestOptions: options,
      ),
    ]) {
      expect(notSent(e), isFalse, reason: e.type.name);
    }
  });

  test('SocketException saat membaca jawaban (unknown) → mungkin terkirim', () {
    expect(
      notSent(
        DioException(
          requestOptions: options,
          error: const SocketException('Connection reset by peer'),
        ),
      ),
      isFalse,
    );
  });

  test('RemoteUnreachable meneruskan penanda', () {
    final failure = SubscriptionApiFailure.fromApiError(
      const ApiUnreachable('connectionError', requestNotSent: true),
    );

    expect(failure, isA<RemoteUnreachable>());
    expect((failure as RemoteUnreachable).requestNotSent, isTrue);
    expect(
      (SubscriptionApiFailure.fromApiError(
        const ApiUnreachable('x'),
      ) as RemoteUnreachable).requestNotSent,
      isFalse,
    );
  });
}
