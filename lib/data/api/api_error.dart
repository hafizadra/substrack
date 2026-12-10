import 'dart:io';

import 'package:dio/dio.dart';

/// Kegagalan request ke server SubsTrack, sudah dilepas dari detail dio
/// (tugas B.2.2, architecture.md 7.2–7.3).
///
/// Dipakai semua repository remote; terjemahan ke kegagalan login ada di
/// `auth_failure_mapping.dart`.
sealed class ApiError implements Exception {
  const ApiError();

  /// Menerjemahkan [DioException] menjadi [ApiError].
  factory ApiError.fromDioException(DioException e) => switch (e.type) {
    // Gagal saat membuka koneksi: byte request belum terkirim (B.3.3).
    // Dio 5 melempar `connectionTimeout` hanya dari `openUrl`, dan
    // `connectionError` berisi `SocketException` juga dari `openUrl`
    // (koneksi ditolak, host tidak ditemukan, tanpa jaringan).
    DioExceptionType.connectionTimeout => ApiUnreachable(
      e.type.name,
      requestNotSent: true,
    ),
    DioExceptionType.connectionError => ApiUnreachable(
      e.type.name,
      // `connectionError` berisi `HttpException` ("Connection closed before
      // full header was received") terjadi setelah request terkirim; server
      // mungkin sudah memprosesnya.
      requestNotSent: e.error is SocketException,
    ),
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout => ApiUnreachable(e.type.name),
    DioExceptionType.cancel => const ApiCancelled(),
    DioExceptionType.badCertificate => const ApiBadCertificate(),
    DioExceptionType.badResponse => switch (e.response?.statusCode) {
      final int status => ApiProblem.fromBody(status, e.response?.data),
      null => ApiInvalidResponse(e),
    },
    DioExceptionType.transformTimeout => ApiInvalidResponse(e),
    // `unknown`: lihat jenis error aslinya.
    DioExceptionType.unknown => switch (e.error) {
      // Koneksi putus saat body sedang dibaca.
      SocketException() ||
      HttpException() => ApiUnreachable('${e.error.runtimeType}'),
      HandshakeException() => const ApiBadCertificate(),
      // Termasuk FormatException: header JSON tetapi isinya rusak. Dio
      // membuang status code-nya, jadi jawaban ini tidak bisa dibaca lagi.
      final Object? cause => ApiInvalidResponse(cause ?? e),
    },
  };
}

/// Server tidak tersambung atau koneksi putus. [reason] untuk debug saja.
final class ApiUnreachable extends ApiError {
  const ApiUnreachable(this.reason, {this.requestNotSent = false});

  final String reason;

  /// `true` hanya bila pasti request belum terkirim (gagal saat membuka
  /// koneksi). `false` = mungkin sudah sampai ke server, misalnya timeout
  /// saat menunggu jawaban; petugas sinkronisasi menganggap POST-nya mungkin
  /// sudah tersimpan (architecture.md 7.4.2).
  final bool requestNotSent;

  @override
  String toString() =>
      'ApiUnreachable($reason${requestNotSent ? ', belum terkirim' : ''})';
}

/// Server menjawab dengan status error.
///
/// Bila body berupa ProblemDetail, [code], [detail], dan [fieldErrors] terisi.
/// Bila bukan (halaman HTML dari proxy, body kosong, error bawaan Spring),
/// hanya [statusCode] yang terisi.
final class ApiProblem extends ApiError {
  ApiProblem({
    required this.statusCode,
    this.code,
    this.detail,
    Map<String, String> fieldErrors = const {},
  }) : fieldErrors = Map.unmodifiable(fieldErrors);

  /// Membaca ProblemDetail dengan toleran: kolom yang tipenya salah dianggap
  /// tidak ada, bukan membuat aplikasi crash.
  factory ApiProblem.fromBody(int statusCode, Object? body) {
    if (body is! Map) return ApiProblem(statusCode: statusCode);
    return ApiProblem(
      statusCode: statusCode,
      code: switch (body['code']) {
        final String code => code,
        _ => null,
      },
      detail: switch (body['detail']) {
        final String detail => detail,
        _ => null,
      },
      fieldErrors: switch (body['errors']) {
        final Map errors => {
          for (final MapEntry(:key, :value) in errors.entries)
            if (key is String && value is String) key: value,
        },
        _ => const {},
      },
    );
  }

  final int statusCode;

  /// `code` dari ProblemDetail, misalnya `EMAIL_TAKEN`.
  final String? code;

  /// `detail` dari ProblemDetail; untuk debug, tidak ditampilkan ke pengguna.
  final String? detail;

  /// Isi `errors`: pesan per kolom, misalnya `{'email': '...'}`.
  final Map<String, String> fieldErrors;

  @override
  String toString() =>
      'ApiProblem($statusCode, code: $code, detail: $detail, '
      'fieldErrors: $fieldErrors)';
}

/// Ada jawaban, tetapi tidak bisa dibaca (JSON rusak, atau bentuknya tidak
/// sesuai). Juga dipakai repository bila body 2xx tidak sesuai kontrak,
/// misalnya halaman login Wi-Fi publik yang menjawab 200 HTML.
final class ApiInvalidResponse extends ApiError {
  const ApiInvalidResponse(this.cause);

  final Object cause;

  @override
  String toString() => 'ApiInvalidResponse($cause)';
}

/// Request dibatalkan lewat `CancelToken`.
final class ApiCancelled extends ApiError {
  const ApiCancelled();

  @override
  String toString() => 'ApiCancelled()';
}

/// Sertifikat atau jabat tangan TLS ditolak.
final class ApiBadCertificate extends ApiError {
  const ApiBadCertificate();

  @override
  String toString() => 'ApiBadCertificate()';
}
