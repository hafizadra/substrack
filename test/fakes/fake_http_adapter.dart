import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Jawaban palsu untuk satu request.
typedef FakeHttpHandler = FakeHttpResponse Function(RequestOptions options);

/// Isi jawaban [FakeHttpAdapter]: status dan body JSON.
class FakeHttpResponse {
  const FakeHttpResponse(this.statusCode, [this.json])
    : rawBody = null,
      contentType = Headers.jsonContentType;

  /// Body teks apa adanya, misalnya halaman HTML dari proxy atau JSON yang
  /// rusak (tugas B.2.2).
  const FakeHttpResponse.raw(
    this.statusCode,
    String this.rawBody, {
    this.contentType = 'text/html; charset=utf-8',
  }) : json = null;

  final int statusCode;

  /// Body yang dikirim sebagai `application/json`; `null` = body kosong.
  final Object? json;

  /// Bila tidak `null`, dikirim apa adanya menggantikan [json].
  final String? rawBody;

  final String contentType;
}

/// Pengganti jaringan untuk Dio di test: setiap request dijawab [handler]
/// tanpa koneksi sungguhan. Untuk meniru server mati, [handler] melempar
/// `DioException.connectionError(...)` atau `DioException.connectionTimeout(...)`.
class FakeHttpAdapter implements HttpClientAdapter {
  FakeHttpAdapter(this.handler);

  FakeHttpHandler handler;

  /// Semua request yang masuk, berurutan.
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final response = handler(options);
    final json = response.json;
    return ResponseBody.fromString(
      response.rawBody ?? (json == null ? '' : jsonEncode(json)),
      response.statusCode,
      headers: {
        Headers.contentTypeHeader: [response.contentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
