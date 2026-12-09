import '../../domain/models/auth_session.dart';
import 'token_storage.dart';

/// [TokenStorage] yang mengingat sesi di memori (tugas B.2.8,
/// architecture.md 7.3).
///
/// `AuthInterceptor` membaca token untuk setiap request; tanpa pembungkus
/// ini, setiap request membaca Keychain/Keystore. Di sini hanya pembacaan
/// pertama yang menyentuh [_inner]; berikutnya dari memori.
///
/// - [read] yang datang bersamaan saat memori masih kosong menunggu satu
///   pembacaan yang sama.
/// - [read] yang gagal tidak diingat, jadi dicoba ulang lain kali.
/// - [write] dan [clear] mengosongkan memori dulu, lalu mengisinya hanya
///   bila berhasil. Bila gagal, isi penyimpanan tidak lagi pasti, jadi
///   pembacaan berikutnya kembali ke [_inner].
class CachedTokenStorage implements TokenStorage {
  CachedTokenStorage(this._inner);

  final TokenStorage _inner;

  /// `null` = belum diketahui. `(session: null)` = diketahui belum masuk.
  ({AuthSession? session})? _cached;

  /// Pembacaan [_inner] yang sedang berjalan.
  Future<AuthSession?>? _pendingRead;

  @override
  Future<AuthSession?> read() async {
    if (_cached case (:final session)) return session;
    final pending = _pendingRead ??= _inner.read();
    try {
      final session = await pending;
      // Hanya bila tidak ada write/clear yang mendahului selama menunggu.
      if (identical(_pendingRead, pending)) _cached = (session: session);
      return session;
    } finally {
      if (identical(_pendingRead, pending)) _pendingRead = null;
    }
  }

  @override
  Future<void> write(AuthSession session) async {
    _forget();
    await _inner.write(session);
    _cached = (session: session);
  }

  @override
  Future<void> clear() async {
    _forget();
    await _inner.clear();
    _cached = (session: null);
  }

  void _forget() {
    _cached = null;
    _pendingRead = null;
  }
}
