import 'dart:async';

/// Kabar dari `AuthInterceptor` bahwa server menolak sebuah token dengan 401
/// `UNAUTHORIZED` (tugas B.2.8, architecture.md 7.3).
///
/// Interceptor hanya menulis ke sini; `AuthSessionNotifier` yang membaca dan
/// mengeluarkan pengguna. Dengan begitu lapisan data tidak mengenal ViewModel,
/// dan tidak ada lingkaran repository → ApiClient → interceptor → repository.
///
/// Isi kabar adalah token yang ditolak, supaya penolakan atas token lama
/// (pengguna sudah masuk lagi dengan token baru) bisa diabaikan. Token hanya
/// ada di memori dan tidak pernah dicetak.
class SessionRejectionSignal {
  final _controller = StreamController<String>.broadcast();

  /// Token yang ditolak server, satu per respons 401 `UNAUTHORIZED`.
  Stream<String> get rejectedTokens => _controller.stream;

  void reject(String token) {
    if (!_controller.isClosed) _controller.add(token);
  }

  Future<void> close() => _controller.close();
}
