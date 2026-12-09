import 'package:dio/dio.dart';

import '../../domain/models/auth_session.dart';
import '../services/token_storage.dart';
import 'api_error.dart';

/// Pos pemeriksaan setiap request ke server SubsTrack (tugas B.2.8,
/// architecture.md 7.3).
///
/// - **Request:** request ke `/api/v1/…` yang butuh login diberi
///   `Authorization: Bearer <token>` dari [TokenStorage]. Yang dilewati:
///   `/auth/login` dan `/auth/register` ([publicPaths]), alamat di luar
///   `/api/v1` (misalnya `/actuator/health`), dan request yang sudah membawa
///   header `Authorization` (misalnya `fetchProfile`): header itu tidak
///   ditimpa.
/// - **Error:** 401 dengan `code: UNAUTHORIZED` atas request yang membawa
///   token dilaporkan ke [_onSessionRejected], lalu error diteruskan apa
///   adanya ke pemanggil (menjadi `SessionExpired`). 401
///   `INVALID_CREDENTIALS` dari login tidak dilaporkan.
///
/// Interceptor ini tidak mencetak apa pun, supaya token tidak masuk log.
class AuthInterceptor extends Interceptor {
  /// [_onSessionRejected] menerima token yang ditolak server.
  AuthInterceptor(this._storage, this._onSessionRejected);

  final TokenStorage _storage;
  final void Function(String token) _onSessionRejected;

  /// Path (relatif terhadap `/api/v1`) yang tidak butuh login.
  static const publicPaths = {'/auth/login', '/auth/register'};

  static const _authorization = 'Authorization';
  static const _bearerPrefix = 'Bearer ';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Peta header dio tidak membedakan huruf besar-kecil, jadi
    // `authorization` dari pemanggil juga terdeteksi.
    if (!_needsLogin(options) || options.headers.containsKey(_authorization)) {
      return handler.next(options);
    }
    final AuthSession? session;
    try {
      session = await _storage.read();
    } on Exception catch (error, stackTrace) {
      // Keychain terkunci atau rusak: request tidak dikirim tanpa token.
      // Server akan menjawab 401 dan pengguna dikeluarkan padahal sesinya
      // masih sah.
      return handler.reject(
        DioException(
          requestOptions: options,
          error: error,
          stackTrace: stackTrace,
          message: 'Sesi tidak terbaca; request tidak dikirim',
        ),
      );
    }
    if (session != null) {
      options.headers[_authorization] = '$_bearerPrefix${session.accessToken}';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final token = _bearerToken(err.requestOptions);
    if (token != null &&
        _needsLogin(err.requestOptions) &&
        _isSessionRejection(err)) {
      _onSessionRejected(token);
    }
    handler.next(err);
  }

  /// Benar bila [options] menuju `/api/v1/…` (alamat dasar dio) dan bukan
  /// [publicPaths].
  static bool _needsLogin(RequestOptions options) {
    final base = Uri.parse(options.baseUrl);
    final uri = options.uri;
    if (uri.scheme != base.scheme ||
        uri.host != base.host ||
        uri.port != base.port) {
      return false;
    }
    final basePath = base.path;
    if (!uri.path.startsWith('$basePath/')) return false;
    return !publicPaths.contains(uri.path.substring(basePath.length));
  }

  /// Token di header `Authorization: Bearer …` request, bila ada.
  static String? _bearerToken(RequestOptions options) =>
      switch (options.headers[_authorization]) {
        final String value
            when value.startsWith(_bearerPrefix) &&
                value.length > _bearerPrefix.length =>
          value.substring(_bearerPrefix.length),
        _ => null,
      };

  /// 401 dengan `code: UNAUTHORIZED`. 401 lain (tanpa `code`, atau
  /// `INVALID_CREDENTIALS`) tidak mengeluarkan pengguna.
  static bool _isSessionRejection(DioException err) => switch (err.response) {
    Response(statusCode: 401, :final data) =>
      ApiProblem.fromBody(401, data).code == 'UNAUTHORIZED',
    _ => false,
  };
}
