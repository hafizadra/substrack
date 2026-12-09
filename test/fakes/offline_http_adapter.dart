import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Adapter bawaan helper test (tugas B.2.3): setiap request gagal seperti
/// server mati, tanpa membuka socket. Test yang butuh jawaban server memberi
/// `FakeHttpAdapter` lewat parameter `httpAdapter` helper.
class OfflineHttpAdapter implements HttpClientAdapter {
  static const reason =
      'Test tanpa jaringan: berikan httpAdapter ke helper test';

  /// Semua request yang masuk, berurutan.
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    throw DioException.connectionError(requestOptions: options, reason: reason);
  }

  @override
  void close({bool force = false}) {}
}
