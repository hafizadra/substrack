import 'package:dio/dio.dart';

import '../api/api_client.dart';

/// Hasil tombol debug "Cek server".
enum ServerHealth {
  /// `/actuator/health` menjawab 200 dengan `status: UP`.
  connected,

  /// Tidak tersambung: koneksi ditolak, tidak ada rute, izin Jaringan Lokal
  /// iOS ditolak, atau batas waktu habis.
  unreachable,

  /// Ada jawaban, tetapi bukan `UP` (misalnya 503 `DOWN`, 404 karena port
  /// dipakai aplikasi lain, atau isi yang tidak dikenal).
  unhealthy,
}

/// Memeriksa apakah server SubsTrack bisa dihubungi, untuk alat debug di
/// Pengaturan (tugas B.2.1).
class ServerHealthService {
  ServerHealthService(this._client);

  final ApiClient _client;

  /// Alamat server yang sedang dipakai, untuk ditampilkan.
  String get baseUrl => _client.baseUrl;

  Future<ServerHealth> check() async {
    try {
      final response = await _client.dio.get<Object?>(
        _client.serverUrl('/actuator/health'),
      );
      final body = response.data;
      return body is Map && body['status'] == 'UP'
          ? ServerHealth.connected
          : ServerHealth.unhealthy;
    } on DioException catch (e) {
      return switch (e.type) {
        DioExceptionType.connectionError ||
        DioExceptionType.connectionTimeout ||
        DioExceptionType.receiveTimeout ||
        DioExceptionType.sendTimeout => ServerHealth.unreachable,
        DioExceptionType.badResponse ||
        DioExceptionType.transformTimeout ||
        DioExceptionType.badCertificate ||
        DioExceptionType.cancel ||
        DioExceptionType.unknown => ServerHealth.unhealthy,
      };
    }
  }
}
