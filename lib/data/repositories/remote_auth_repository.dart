import 'dart:developer' as developer;

import 'package:dio/dio.dart';

import '../../domain/models/auth_failure.dart';
import '../../domain/models/auth_session.dart';
import '../api/api_client.dart';
import '../api/api_error.dart';
import '../api/auth_failure_mapping.dart';
import '../services/token_storage.dart';
import 'auth_repository.dart';

/// Pencatat kegagalan penyimpanan sesi. Isi sesi (token) tidak pernah
/// diberikan ke fungsi ini.
typedef AuthErrorLogger = void Function(
  String message,
  Object error,
  StackTrace stackTrace,
);

/// [AuthRepository] lewat server SubsTrack (tugas B.2.4, architecture.md 7.3).
///
/// - Semua [DioException] diterjemahkan lewat `authFailureFrom`, tanpa aturan
///   khusus per endpoint.
/// - Body 2xx yang tidak sesuai kontrak menjadi [ApiInvalidResponse]; isi
///   body tidak ikut disimpan karena bisa memuat token.
/// - Kegagalan [TokenStorage] dicatat lewat [AuthErrorLogger], lalu dilempar
///   sebagai [UnexpectedFailure], kecuali di [restoreSession].
class RemoteAuthRepository implements AuthRepository {
  RemoteAuthRepository(this._client, this._storage, {AuthErrorLogger? log})
    : _log = log ?? _developerLog;

  final ApiClient _client;
  final TokenStorage _storage;
  final AuthErrorLogger _log;

  @override
  Future<void> register({
    required String email,
    required String password,
  }) async {
    final response = await _send(
      () => _client.dio.post<Object?>(
        '/auth/register',
        data: _credentials(email, password),
      ),
    );
    if (_parseUser(response.data) == null) {
      throw authFailureFrom(
        const ApiInvalidResponse('Body register tidak sesuai kontrak'),
      );
    }
  }

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final response = await _send(
      () => _client.dio.post<Object?>(
        '/auth/login',
        data: _credentials(email, password),
      ),
    );
    final session = switch (response.data) {
      {'accessToken': final String token, 'user': final Object? user}
          when token.isNotEmpty =>
        switch (_parseUser(user)) {
          (:final id, :final email) => AuthSession(
            accessToken: token,
            userId: id,
            email: email,
          ),
          null => null,
        },
      _ => null,
    };
    if (session == null) {
      throw authFailureFrom(
        const ApiInvalidResponse('Body login tidak sesuai kontrak'),
      );
    }
    await _storageCall('Menyimpan sesi', () => _storage.write(session));
    return session;
  }

  @override
  Future<AuthSession?> restoreSession() async {
    try {
      return await _storage.read();
    } on Exception catch (error, stackTrace) {
      // Keychain/Keystore bisa sementara tidak terbaca. Sesi tidak dihapus,
      // supaya bisa terbaca lagi di percobaan berikutnya.
      _log('Sesi tidak terbaca', error, stackTrace);
      return null;
    }
  }

  @override
  Future<AuthSession> fetchProfile(AuthSession session) async {
    // Header dipasang sendiri karena yang diperiksa adalah [session], bukan
    // sesi tersimpan. AuthInterceptor tidak menimpa header yang sudah ada,
    // tetapi tetap melaporkan 401 UNAUTHORIZED atas token ini.
    final response = await _send(
      () => _client.dio.get<Object?>(
        '/auth/me',
        options: Options(
          headers: {'Authorization': 'Bearer ${session.accessToken}'},
        ),
      ),
    );
    final user = _parseUser(response.data);
    if (user == null || user.id != session.userId) {
      throw authFailureFrom(
        const ApiInvalidResponse('Body profil tidak sesuai kontrak'),
      );
    }
    final updated = session.copyWith(email: user.email);
    if (updated != session) {
      // Hanya bila sesi tersimpan masih memakai token ini: pengguna yang
      // keluar atau berganti akun selama request berjalan tidak dipulihkan.
      final stored = await _storageCall('Membaca sesi', _storage.read);
      if (stored?.accessToken == session.accessToken) {
        await _storageCall('Menyimpan sesi', () => _storage.write(updated));
      }
    }
    return updated;
  }

  @override
  Future<void> logout() => _storageCall('Menghapus sesi', _storage.clear);

  /// Server menormalisasi email (trim + huruf kecil); aplikasi ikut
  /// melakukan trim. Password dikirim apa adanya.
  static Map<String, String> _credentials(String email, String password) => {
    'email': email.trim(),
    'password': password,
  };

  /// `UserResponse` dari server: `id` dan `email` wajib ada.
  static ({int id, String email})? _parseUser(Object? json) => switch (json) {
    {'id': final int id, 'email': final String email} when email.isNotEmpty => (
      id: id,
      email: email,
    ),
    _ => null,
  };

  static Future<Response<Object?>> _send(
    Future<Response<Object?>> Function() request,
  ) async {
    try {
      return await request();
    } on DioException catch (e, stackTrace) {
      Error.throwWithStackTrace(
        authFailureFrom(ApiError.fromDioException(e)),
        stackTrace,
      );
    }
  }

  /// Menjalankan operasi [TokenStorage]. `Exception` (misalnya
  /// `PlatformException` dari Keychain) dicatat lalu menjadi
  /// [UnexpectedFailure]; `Error` (bug) dibiarkan terlempar.
  Future<T> _storageCall<T>(String action, Future<T> Function() call) async {
    try {
      return await call();
    } on Exception catch (error, stackTrace) {
      _log('$action gagal', error, stackTrace);
      Error.throwWithStackTrace(
        UnexpectedFailure('$action gagal: ${error.runtimeType}'),
        stackTrace,
      );
    }
  }

  static void _developerLog(
    String message,
    Object error,
    StackTrace stackTrace,
  ) => developer.log(
    message,
    name: 'AuthRepository',
    error: error,
    stackTrace: stackTrace,
  );
}
