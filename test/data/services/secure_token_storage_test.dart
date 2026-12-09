import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:subscription_tracker/data/services/secure_token_storage.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';

import '../../helpers/test_providers.dart';

// Tugas B.2.3: sesi di Keychain/Keystore + penanda instal ulang
// (US-01, architecture.md 7.3). Keychain diganti penyimpanan di memori lewat
// setTestSecureStorage; tidak ada plugin asli yang dipanggil.
void main() {
  const session = AuthSession(
    accessToken: 'token-abc',
    userId: 7,
    email: 'hafiz@example.com',
  );
  const key = SecureTokenStorage.sessionKey;
  const installed = {SecureTokenStorage.installedKey: true};
  const raw = FlutterSecureStorage();

  String encode(AuthSession s) => jsonEncode({
    'accessToken': s.accessToken,
    'userId': s.userId,
    'email': s.email,
  });

  Future<bool> markerSet() async =>
      (await SharedPreferences.getInstance()).getBool(
        SecureTokenStorage.installedKey,
      ) ==
      true;

  group('penanda instal ulang', () {
    test('instal baru dengan sesi lama di Keychain → sesi dihapus, '
        'penanda ditulis', () async {
      setTestSharedPreferences({});
      setTestSecureStorage({key: encode(session)});

      expect(await SecureTokenStorage().read(), isNull);
      expect(await raw.read(key: key), isNull);
      expect(await markerSet(), isTrue);
    });

    test('penanda ada → sesi tersimpan terbaca', () async {
      setTestSharedPreferences(installed);
      setTestSecureStorage({key: encode(session)});

      expect(await SecureTokenStorage().read(), session);
    });

    test('write pertama pada instal baru tidak ikut terhapus', () async {
      setTestSharedPreferences({});
      setTestSecureStorage({});
      final storage = SecureTokenStorage();

      await storage.write(session);

      expect(await storage.read(), session);
      expect(await markerSet(), isTrue);
    });

    test(
      'read dan write bersamaan pada instal baru → write bertahan',
      () async {
        setTestSharedPreferences({});
        setTestSecureStorage({key: encode(session.copyWith(userId: 1))});
        final storage = SecureTokenStorage();

        await Future.wait([storage.read(), storage.write(session)]);

        expect(await storage.read(), session);
      },
    );

    test('pemeriksaan hanya sekali per objek', () async {
      setTestSharedPreferences(installed);
      setTestSecureStorage({});
      final storage = SecureTokenStorage();
      expect(await storage.read(), isNull);

      // Penanda hilang setelah pemeriksaan pertama: tidak diperiksa ulang,
      // jadi sesi yang baru masuk tidak dihapus.
      await (await SharedPreferences.getInstance()).remove(
        SecureTokenStorage.installedKey,
      );
      await raw.write(key: key, value: encode(session));

      expect(await storage.read(), session);
    });
  });

  test('pemeriksaan gagal → error diteruskan, penanda belum ditulis, '
      'dicoba lagi di operasi berikutnya', () async {
    setTestSharedPreferences({});
    setTestSecureStorage({key: encode(session)});
    final storage = SecureTokenStorage(_DeleteFailsOnce());

    await expectLater(storage.read(), throwsA(isA<StateError>()));
    expect(await markerSet(), isFalse);

    expect(await storage.read(), isNull);
    expect(await raw.read(key: key), isNull);
    expect(await markerSet(), isTrue);
  });

  group('simpan, baca, hapus', () {
    setUp(() {
      setTestSharedPreferences(installed);
      setTestSecureStorage({});
    });

    test(
      'write lalu read → isi sama, disimpan sebagai satu item JSON',
      () async {
        final storage = SecureTokenStorage();
        await storage.write(session);

        expect(await storage.read(), session);
        expect(jsonDecode((await raw.read(key: key))!), {
          'accessToken': 'token-abc',
          'userId': 7,
          'email': 'hafiz@example.com',
        });
      },
    );

    test('write kedua menggantikan sesi pertama', () async {
      final storage = SecureTokenStorage();
      await storage.write(session.copyWith(userId: 1));
      await storage.write(session);

      expect(await storage.read(), session);
    });

    test('clear menghapus sesi, penanda tetap ada', () async {
      final storage = SecureTokenStorage();
      await storage.write(session);
      await storage.clear();

      expect(await storage.read(), isNull);
      expect(await markerSet(), isTrue);
    });

    test('belum pernah masuk → null', () async {
      expect(await SecureTokenStorage().read(), isNull);
    });
  });

  group('isi Keychain rusak → null dan item dihapus', () {
    final cases = {
      'bukan JSON': 'token-lama-tanpa-json',
      'JSON bukan objek': '["token"]',
      'kolom email hilang': '{"accessToken": "t", "userId": 1}',
      'userId bukan angka':
          '{"accessToken": "t", "userId": "1", "email": "a@b.c"}',
      'accessToken null':
          '{"accessToken": null, "userId": 1, "email": "a@b.c"}',
    };
    for (final MapEntry(key: name, value: stored) in cases.entries) {
      test(name, () async {
        setTestSharedPreferences(installed);
        setTestSecureStorage({key: stored});

        expect(await SecureTokenStorage().read(), isNull);
        expect(await raw.read(key: key), isNull);
      });
    }
  });

  test('opsi iOS: tidak ikut iCloud dan tidak pindah perangkat', () {
    expect(
      SecureTokenStorage.iosOptions.accessibility,
      KeychainAccessibility.first_unlock_this_device,
    );
    expect(SecureTokenStorage.iosOptions.synchronizable, isFalse);
    expect(
      SecureTokenStorage.defaultStorage.iOptions,
      same(SecureTokenStorage.iosOptions),
    );
    expect(
      SecureTokenStorage.defaultStorage.aOptions,
      same(SecureTokenStorage.androidOptions),
    );
  });
}

/// Keychain yang gagal sekali saat menghapus, seperti Keychain yang belum bisa
/// dibuka; panggilan berikutnya diteruskan ke penyimpanan di memori.
class _DeleteFailsOnce extends FlutterSecureStorage {
  bool _failed = false;

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) {
    if (!_failed) {
      _failed = true;
      throw StateError('Keychain belum bisa dibuka');
    }
    return super.delete(key: key);
  }
}
