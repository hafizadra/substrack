import 'package:subscription_tracker/data/services/token_storage.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';

/// [TokenStorage] di memori, pengganti Keychain/Keystore di test (tugas
/// B.2.3). Bawaan helper test: kosong (belum masuk).
class FakeTokenStorage implements TokenStorage {
  FakeTokenStorage([this.session]);

  /// Sesi tersimpan saat ini.
  AuthSession? session;

  /// Jumlah panggilan [write] dan [clear], untuk memeriksa efek samping.
  int writeCount = 0;
  int clearCount = 0;

  @override
  Future<AuthSession?> read() async => session;

  @override
  Future<void> write(AuthSession session) async {
    writeCount++;
    this.session = session;
  }

  @override
  Future<void> clear() async {
    clearCount++;
    session = null;
  }
}
