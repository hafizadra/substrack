import 'dart:async';

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/services/cached_token_storage.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';

import '../../fakes/fake_token_storage.dart';

// Tugas B.2.8: sesi diingat di memori, supaya AuthInterceptor tidak membaca
// Keychain/Keystore di setiap request (architecture.md 7.3).
void main() {
  const session = AuthSession(
    accessToken: 'token-a',
    userId: 7,
    email: 'budi@mail.com',
  );
  const other = AuthSession(
    accessToken: 'token-b',
    userId: 8,
    email: 'sari@mail.com',
  );

  late _CountingTokenStorage inner;
  late CachedTokenStorage storage;

  setUp(() {
    inner = _CountingTokenStorage(session);
    storage = CachedTokenStorage(inner);
  });

  test('penyimpanan asli hanya dibaca sekali untuk banyak read', () async {
    for (var i = 0; i < 5; i++) {
      expect(await storage.read(), session);
    }

    expect(inner.readCount, 1);
  });

  test('"belum masuk" juga diingat', () async {
    inner.session = null;

    expect(await storage.read(), isNull);
    expect(await storage.read(), isNull);
    expect(inner.readCount, 1);
  });

  test('read bersamaan menunggu satu pembacaan yang sama', () async {
    inner.readGate = Completer<void>();

    final reads = [storage.read(), storage.read(), storage.read()];
    inner.readGate!.complete();

    expect(await Future.wait(reads), [session, session, session]);
    expect(inner.readCount, 1);
  });

  test('read gagal tidak diingat; berikutnya dicoba lagi', () async {
    inner.readError = PlatformException(code: 'terkunci');

    await expectLater(storage.read(), throwsA(isA<PlatformException>()));

    inner.readError = null;
    expect(await storage.read(), session);
    expect(inner.readCount, 2);
  });

  test('write dan clear langsung terlihat tanpa membaca ulang', () async {
    await storage.read();

    await storage.write(other);
    expect(await storage.read(), other);
    expect(inner.session, other);

    await storage.clear();
    expect(await storage.read(), isNull);
    expect(inner.session, isNull);

    expect(inner.readCount, 1);
  });

  test('clear gagal → memori dikosongkan; berikutnya membaca penyimpanan '
      'asli', () async {
    await storage.read();
    inner.clearError = PlatformException(code: 'gagal');

    await expectLater(storage.clear(), throwsA(isA<PlatformException>()));

    expect(await storage.read(), session);
    expect(inner.readCount, 2);
  });

  test('write gagal → sesi baru tidak diingat', () async {
    await storage.read();
    inner.writeError = PlatformException(code: 'gagal');

    await expectLater(storage.write(other), throwsA(isA<PlatformException>()));

    expect(await storage.read(), session);
    expect(inner.readCount, 2);
  });

  test(
    'write selama read berjalan: hasil read lama tidak menimpa memori',
    () async {
      inner.readGate = Completer<void>();
      final staleRead = storage.read();

      await storage.write(other);
      inner.readGate!.complete();
      expect(await staleRead, session);

      expect(await storage.read(), other);
    },
  );
}

/// [FakeTokenStorage] yang menghitung pembacaan dan bisa ditahan.
class _CountingTokenStorage extends FakeTokenStorage {
  _CountingTokenStorage(super.session);

  int readCount = 0;
  Completer<void>? readGate;

  @override
  Future<AuthSession?> read() async {
    readCount++;
    // Nilai diambil sebelum gerbang, seperti Keychain lambat yang menjawab
    // dengan isi saat pembacaan dimulai.
    final snapshot = super.read();
    if (readGate case final gate?) await gate.future;
    return snapshot;
  }
}
