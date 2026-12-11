import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/services/secure_token_storage.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';

import '../../helpers/test_providers.dart';

// Tugas P.1.3: nama tampilan di sesi Keychain/Keystore (US-17 PR-2,
// architecture.md 7.5.5, risiko R4). Sesi yang disimpan build B.2/B.3 (tanpa
// displayName) wajib tetap terbaca sebagai masuk dan tidak dihapus; kalau
// tidak, akun di HP yang sudah masuk keluar sendiri saat build baru dipasang.
void main() {
  const key = SecureTokenStorage.sessionKey;
  const installed = {SecureTokenStorage.installedKey: true};
  const raw = FlutterSecureStorage();

  setUp(() => setTestSharedPreferences(installed));

  group('sesi format lama tetap terbaca (R4)', () {
    test('JSON B.2.3 tanpa displayName → masuk, nama null, item tidak '
        'berubah', () async {
      // Persis keluaran jsonEncode di SecureTokenStorage.write versi B.2.3.
      const legacy =
          '{"accessToken":"token-lama","userId":7,"email":"budi@mail.com"}';
      setTestSecureStorage({key: legacy});

      final session = await SecureTokenStorage().read();

      expect(session, isNotNull);
      expect(session!.accessToken, 'token-lama');
      expect(session.userId, 7);
      expect(session.email, 'budi@mail.com');
      expect(session.displayName, isNull);
      expect(await raw.read(key: key), legacy);
    });

    test('displayName null → masuk, nama null, item tidak dihapus', () async {
      const stored =
          '{"accessToken":"token-lama","userId":7,"email":"budi@mail.com",'
          '"displayName":null}';
      setTestSecureStorage({key: stored});

      final session = await SecureTokenStorage().read();

      expect(session, isNotNull);
      expect(session!.userId, 7);
      expect(session.displayName, isNull);
      expect(await raw.read(key: key), stored);
    });
  });

  group('sesi dengan nama', () {
    test('displayName berisi teks → terbaca dengan nama itu', () async {
      setTestSecureStorage({
        key:
            '{"accessToken":"t","userId":7,"email":"budi@mail.com",'
            '"displayName":"Budi Santoso"}',
      });

      final session = await SecureTokenStorage().read();

      expect(session?.displayName, 'Budi Santoso');
      expect(session?.email, 'budi@mail.com');
    });

    test('write sesi bernama lalu read → nama utuh', () async {
      setTestSecureStorage({});
      final storage = SecureTokenStorage();
      const session = AuthSession(
        accessToken: 't',
        userId: 7,
        email: 'budi@mail.com',
        displayName: 'Budi Santoso',
      );

      await storage.write(session);

      expect(await storage.read(), session);
      expect(jsonDecode((await raw.read(key: key))!), {
        'accessToken': 't',
        'userId': 7,
        'email': 'budi@mail.com',
        'displayName': 'Budi Santoso',
      });
    });

    test('write sesi tanpa nama → JSON tanpa kunci displayName '
        '(sama dengan format B.2.3)', () async {
      setTestSecureStorage({});
      const session = AuthSession(
        accessToken: 't',
        userId: 7,
        email: 'budi@mail.com',
      );

      await SecureTokenStorage().write(session);

      expect(jsonDecode((await raw.read(key: key))!), {
        'accessToken': 't',
        'userId': 7,
        'email': 'budi@mail.com',
      });
    });

    // Keputusan K-a: nama hanya hiasan dan diperbarui GET /auth/me, jadi
    // tipe yang salah tidak mengeluarkan pengguna.
    test('displayName bukan teks → tetap masuk, nama null, item tidak '
        'dihapus', () async {
      const stored =
          '{"accessToken":"t","userId":7,"email":"budi@mail.com",'
          '"displayName":123}';
      setTestSecureStorage({key: stored});

      final session = await SecureTokenStorage().read();

      expect(session, isNotNull);
      expect(session!.userId, 7);
      expect(session.displayName, isNull);
      expect(await raw.read(key: key), stored);
    });
  });
}
