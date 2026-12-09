import 'package:dio/dio.dart';

import '../../config/api_config.dart';

/// Klien HTTP ke server SubsTrack (tugas B.2.1).
///
/// [dio] sudah mengarah ke `baseUrl + /api/v1`, jadi pemanggil cukup menulis
/// path seperti `/auth/login`. Endpoint di luar `/api/v1` (misalnya
/// `/actuator/health`) memakai [serverUrl].
class ApiClient {
  ApiClient(this.baseUrl, {HttpClientAdapter? adapter})
    : dio = Dio(
        BaseOptions(
          baseUrl: '$baseUrl$apiPathPrefix',
          connectTimeout: connectTimeout,
          receiveTimeout: receiveTimeout,
        ),
      ) {
    // Test memasang adapter palsu supaya tidak ada koneksi jaringan sungguhan.
    if (adapter != null) dio.httpClientAdapter = adapter;
  }

  /// Batas waktu membuka koneksi; server yang mati atau IP yang salah cepat
  /// terdeteksi.
  static const connectTimeout = Duration(seconds: 5);

  /// Batas waktu menunggu jawaban setelah tersambung.
  static const receiveTimeout = Duration(seconds: 10);

  /// Alamat dasar server tanpa `/api/v1`, misalnya `http://localhost:8080`.
  final String baseUrl;

  final Dio dio;

  /// Alamat lengkap untuk [path] di luar `/api/v1`. Dio memakai URL lengkap
  /// apa adanya dan mengabaikan `baseUrl`.
  String serverUrl(String path) => '$baseUrl$path';

  void close() => dio.close(force: true);
}
