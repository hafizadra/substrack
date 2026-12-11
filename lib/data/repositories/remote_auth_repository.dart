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
    final session = _parseLoginSession(response.data);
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
    final updated = session.copyWith(
      email: user.email,
      displayName: () => user.displayName,
    );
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

  @override
  Future<AuthSession> updateDisplayName(String? displayName) async {
    final current = await _currentSession();
    final response = await _send(
      () => _client.dio.patch<Object?>(
        '/auth/me',
        // Kunci selalu dikirim; `null` = nama dihapus (architecture 7.5.2).
        data: {'displayName': displayName},
        options: _bearer(current),
      ),
    );
    return _saveProfile(current, response.data);
  }

  @override
  Future<AuthSession> changeEmail({
    required String email,
    required String currentPassword,
  }) async {
    final current = await _currentSession();
    final response = await _send(
      () => _client.dio.put<Object?>(
        '/auth/me/email',
        data: {'email': email.trim(), 'currentPassword': currentPassword},
        options: _bearer(current),
      ),
    );
    return _saveProfile(current, response.data);
  }

  @override
  Future<AuthSession> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final current = await _currentSession();
    final response = await _send(
      () => _client.dio.put<Object?>(
        '/auth/me/password',
        data: {'currentPassword': currentPassword, 'newPassword': newPassword},
        options: _bearer(current),
      ),
    );
    final session = _parseLoginSession(response.data);
    if (session == null || session.userId != current.userId) {
      throw authFailureFrom(
        const ApiInvalidResponse('Body ganti password tidak sesuai kontrak'),
      );
    }
    // Token lama sudah dicabut server, jadi token baru ditulis walaupun
    // berbeda dengan token tersimpan; syaratnya hanya pemiliknya sama.
    final stored = await _storageCall('Membaca sesi', _storage.read);
    if (stored?.userId == session.userId) {
      await _storageCall('Menyimpan sesi', () => _storage.write(session));
    }
    return session;
  }

  /// Sesi tersimpan yang tokennya dipakai request profil. Belum masuk →
  /// [SessionExpired] tanpa request ke server.
  Future<AuthSession> _currentSession() async {
    final session = await _storageCall('Membaca sesi', _storage.read);
    if (session == null) throw const SessionExpired();
    return session;
  }

  /// Header dipasang sendiri (pola [fetchProfile]) supaya token yang dikirim
  /// pasti token [session]. `AuthInterceptor` tetap melaporkan 401
  /// `UNAUTHORIZED` atas token ini, jadi alur sesi berakhir tetap berjalan.
  static Options _bearer(AuthSession session) =>
      Options(headers: {'Authorization': 'Bearer ${session.accessToken}'});

  /// Jawaban `UserResponse` dari ubah nama atau email. Email dan nama baru
  /// digabung ke sesi yang tersimpan **saat jawaban tiba** (bukan [current]),
  /// supaya token yang lebih baru (keluar lalu masuk lagi selama request)
  /// tidak tertimpa token lama. Sudah keluar atau berganti akun → tidak
  /// ditulis; sesi hasil tetap dikembalikan.
  Future<AuthSession> _saveProfile(AuthSession current, Object? body) async {
    final user = _parseUser(body);
    if (user == null || user.id != current.userId) {
      throw authFailureFrom(
        const ApiInvalidResponse('Body profil tidak sesuai kontrak'),
      );
    }
    AuthSession withProfile(AuthSession session) => session.copyWith(
      email: user.email,
      displayName: () => user.displayName,
    );
    final stored = await _storageCall('Membaca sesi', _storage.read);
    if (stored == null || stored.userId != user.id) return withProfile(current);
    final updated = withProfile(stored);
    if (updated != stored) {
      await _storageCall('Menyimpan sesi', () => _storage.write(updated));
    }
    return updated;
  }

  /// Server menormalisasi email (trim + huruf kecil); aplikasi ikut
  /// melakukan trim. Password dikirim apa adanya.
  static Map<String, String> _credentials(String email, String password) => {
    'email': email.trim(),
    'password': password,
  };

  /// `LoginResponse` (login dan ganti password): token tidak kosong dan
  /// `user` yang sah.
  static AuthSession? _parseLoginSession(Object? json) => switch (json) {
    {'accessToken': final String token, 'user': final Object? user}
        when token.isNotEmpty =>
      switch (_parseUser(user)) {
        (:final id, :final email, :final displayName) => AuthSession(
          accessToken: token,
          userId: id,
          email: email,
          displayName: displayName,
        ),
        null => null,
      },
    _ => null,
  };

  /// `UserResponse` dari server: `id` dan `email` wajib ada. `displayName`
  /// tidak ada atau `null` = belum diisi; selain teks = tidak sesuai kontrak
  /// (tugas P.1.3, keputusan K-d).
  static ({int id, String email, String? displayName})? _parseUser(
    Object? json,
  ) => switch (json) {
    {'id': final int id, 'email': final String email} &&
            final Map<String, Object?> map
        when email.isNotEmpty =>
      switch (map['displayName']) {
        final String? displayName => (
          id: id,
          email: email,
          displayName: displayName,
        ),
        _ => null,
      },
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
