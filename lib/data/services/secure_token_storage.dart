import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/auth_session.dart';
import 'token_storage.dart';

/// [TokenStorage] di Keychain (iOS) dan Keystore (Android), tugas B.2.3
/// (architecture.md 7.3).
///
/// iOS menyimpan Keychain walaupun aplikasi dihapus. Karena itu, sebelum
/// operasi pertama, penanda [installedKey] di shared_preferences (yang ikut
/// terhapus saat aplikasi dihapus) diperiksa; bila belum ada, sesi lama di
/// Keychain dihapus dulu.
class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage([this._storage = defaultStorage]);

  /// Kunci item sesi (JSON `accessToken`, `userId`, `email`, dan sejak P.1.3
  /// `displayName` bila ada). Sesi tanpa nama ditulis tanpa kunci
  /// `displayName`, sama persis dengan format B.2.3.
  static const sessionKey = 'auth_session';

  /// Kunci penanda instal di shared_preferences, berisi `true`.
  static const installedKey = 'auth_installed';

  /// iOS: `first_unlock_this_device` = tidak ikut iCloud Keychain dan tidak
  /// dipulihkan ke perangkat lain dari cadangan, tetapi tetap bisa dibaca
  /// saat layar terkunci setelah HP dibuka sekali sejak dinyalakan.
  static const iosOptions = IOSOptions(
    accessibility: KeychainAccessibility.first_unlock_this_device,
    synchronizable: false,
  );

  /// Android: bawaan plugin. Kunci dibuat di Keystore dan tidak bisa keluar
  /// dari perangkat; data yang dipulihkan tanpa kuncinya dihapus plugin
  /// (`resetOnError`), sehingga terbaca sebagai belum masuk.
  static const androidOptions = AndroidOptions.defaultOptions;

  static const defaultStorage = FlutterSecureStorage(
    iOptions: iosOptions,
    aOptions: androidOptions,
  );

  final FlutterSecureStorage _storage;

  /// Pemeriksaan penanda instal; dibuat sekali dan ditunggu oleh semua
  /// operasi, termasuk yang dipanggil bersamaan.
  Future<void>? _installCheck;

  @override
  Future<AuthSession?> read() async {
    await _ensureInstallChecked();
    final raw = await _storage.read(key: sessionKey);
    if (raw == null) return null;
    final session = _decode(raw);
    // Isi rusak tidak bisa dipakai lagi; dibuang supaya tidak dibaca ulang.
    if (session == null) await _storage.delete(key: sessionKey);
    return session;
  }

  @override
  Future<void> write(AuthSession session) async {
    await _ensureInstallChecked();
    await _storage.write(
      key: sessionKey,
      value: jsonEncode({
        'accessToken': session.accessToken,
        'userId': session.userId,
        'email': session.email,
        'displayName': ?session.displayName,
      }),
    );
  }

  @override
  Future<void> clear() async {
    await _ensureInstallChecked();
    await _storage.delete(key: sessionKey);
  }

  Future<void> _ensureInstallChecked() => _installCheck ??= _checkInstall()
      .catchError((Object error, StackTrace stackTrace) {
        // Gagal (misalnya Keychain belum bisa dibaca): coba lagi di operasi
        // berikutnya, error tetap diteruskan ke pemanggil.
        _installCheck = null;
        Error.throwWithStackTrace(error, stackTrace);
      });

  /// Hapus dulu, baru tulis penanda: bila aplikasi mati di antaranya,
  /// penghapusan diulang saat dibuka lagi, dan itu aman.
  Future<void> _checkInstall() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(installedKey) == true) return;
    await _storage.delete(key: sessionKey);
    await prefs.setBool(installedKey, true);
  }

  static AuthSession? _decode(String raw) {
    final Object? json;
    try {
      json = jsonDecode(raw);
    } on FormatException {
      return null;
    }
    // `displayName` sengaja tidak ada di pattern: map pattern hanya cocok bila
    // semua kunci yang disebut ada, jadi sesi B.2.3 (tanpa kunci itu) akan
    // dianggap rusak dan dihapus (risiko R4, tugas P.1.3). Nama dibaca
    // terpisah; selain teks dibaca sebagai belum diisi (keputusan K-a).
    return switch (json) {
      {
            'accessToken': final String accessToken,
            'userId': final int userId,
            'email': final String email,
          } &&
          final Map<String, Object?> map =>
        AuthSession(
          accessToken: accessToken,
          userId: userId,
          email: email,
          displayName: switch (map['displayName']) {
            final String name => name,
            _ => null,
          },
        ),
      _ => null,
    };
  }
}
