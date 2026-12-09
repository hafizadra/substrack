import 'package:dio/dio.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/api/api_client.dart';
import 'package:subscription_tracker/data/repositories/remote_auth_repository.dart';
import 'package:subscription_tracker/domain/models/auth_failure.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';

import '../../fakes/fake_http_adapter.dart';
import '../../fakes/fake_token_storage.dart';
import '../../fakes/offline_http_adapter.dart';

// Tugas B.2.4: AuthRepository lewat server (US-01, architecture.md 7.2–7.3).
// Hanya adapter palsu dan FakeTokenStorage; tidak ada socket atau Keychain.
void main() {
  const baseUrl = 'http://server.test:8080';
  const token = 'eyJ.rahasia-sekali.sig';
  const session = AuthSession(
    accessToken: token,
    userId: 7,
    email: 'budi@mail.com',
  );
  const userJson = {
    'id': 7,
    'email': 'budi@mail.com',
    'role': 'USER',
    'createdAt': '2026-12-09T01:02:03.456Z',
  };
  const loginJson = {
    'accessToken': token,
    'tokenType': 'Bearer',
    'expiresIn': 604800,
    'user': userJson,
  };

  late FakeTokenStorage storage;
  late List<String> logs;

  setUp(() {
    storage = FakeTokenStorage();
    logs = [];
  });

  RemoteAuthRepository repoWith(HttpClientAdapter adapter) {
    final client = ApiClient(baseUrl, adapter: adapter);
    addTearDown(client.close);
    return RemoteAuthRepository(
      client,
      storage,
      log: (message, error, stackTrace) => logs.add('$message | $error'),
    );
  }

  FakeHttpAdapter answer(int status, [Object? json]) =>
      FakeHttpAdapter((_) => FakeHttpResponse(status, json));

  FakeHttpAdapter problem(
    int status,
    String code, [
    Map<String, String>? errors,
  ]) => answer(status, {
    'status': status,
    'title': 'Judul',
    'detail': 'Teks server',
    'code': code,
    'errors': ?errors,
  });

  FakeHttpAdapter timeout() => FakeHttpAdapter(
    (o) => throw DioException.connectionTimeout(
      timeout: ApiClient.connectTimeout,
      requestOptions: o,
    ),
  );

  final storageError = PlatformException(
    code: 'KeychainLocked',
    message: 'Keychain terkunci',
  );

  group('register', () {
    test(
      'mengirim POST /api/v1/auth/register; email di-trim, password utuh',
      () async {
        final adapter = answer(201, userJson);

        await repoWith(adapter)
            .register(email: '  budi@mail.com ', password: '  rahasia 1 ');

        final request = adapter.requests.single;
        expect(request.method, 'POST');
        expect(request.uri.toString(), '$baseUrl/api/v1/auth/register');
        expect(request.data, {
          'email': 'budi@mail.com',
          'password': '  rahasia 1 ',
        });
      },
    );

    test(
      '201 → selesai tanpa menyentuh sesi (server tidak memberi token)',
      () async {
        await repoWith(answer(201, userJson))
            .register(email: 'budi@mail.com', password: 'rahasia123');

        expect(storage.writeCount, 0);
        expect(storage.clearCount, 0);
        expect(storage.session, isNull);
      },
    );

    test('409 EMAIL_TAKEN → EmailTaken', () {
      expect(
        repoWith(problem(409, 'EMAIL_TAKEN'))
            .register(email: 'budi@mail.com', password: 'rahasia123'),
        throwsA(const EmailTaken()),
      );
    });

    test('400 VALIDATION → ValidationFailed dengan pesan per kolom', () {
      expect(
        repoWith(
          problem(400, 'VALIDATION', {'password': 'Password terlalu panjang.'}),
        ).register(email: 'budi@mail.com', password: '😀' * 20),
        throwsA(ValidationFailed({'password': 'Password terlalu panjang.'})),
      );
    });

    test('2xx dengan body tidak sesuai kontrak → UnexpectedFailure', () {
      expect(
        repoWith(
          FakeHttpAdapter(
            (_) => const FakeHttpResponse.raw(200, '<html>Login Wi-Fi</html>'),
          ),
        ).register(email: 'budi@mail.com', password: 'rahasia123'),
        throwsA(isA<UnexpectedFailure>()),
      );
    });

    test('server mati → ServerUnreachable', () {
      expect(
        repoWith(OfflineHttpAdapter())
            .register(email: 'budi@mail.com', password: 'rahasia123'),
        throwsA(const ServerUnreachable()),
      );
    });
  });

  group('login', () {
    test(
      'mengirim POST /api/v1/auth/login; email di-trim, password utuh',
      () async {
        final adapter = answer(200, loginJson);

        await repoWith(adapter)
            .login(email: ' budi@mail.com  ', password: ' rahasia123 ');

        final request = adapter.requests.single;
        expect(request.method, 'POST');
        expect(request.uri.toString(), '$baseUrl/api/v1/auth/login');
        expect(request.data, {
          'email': 'budi@mail.com',
          'password': ' rahasia123 ',
        });
      },
    );

    test('200 → sesi dari jawaban server, tersimpan sekali', () async {
      final result = await repoWith(
        answer(200, {
          ...loginJson,
          'user': {...userJson, 'email': 'budi@mail.com'},
        }),
      ).login(email: 'Budi@Mail.com', password: 'rahasia123');

      expect(result, session);
      // Email dari server (sudah huruf kecil), bukan dari isian.
      expect(result.email, 'budi@mail.com');
      expect(storage.session, session);
      expect(storage.writeCount, 1);
    });

    test('401 INVALID_CREDENTIALS → InvalidCredentials, bukan SessionExpired '
        '(dibedakan lewat code)', () async {
      final repo = repoWith(problem(401, 'INVALID_CREDENTIALS'));

      final failure = await repo
          .login(email: 'budi@mail.com', password: 'salah12345')
          .then<Object?>((_) => null, onError: (Object e) => e);

      expect(failure, const InvalidCredentials());
      expect(failure, isNot(const SessionExpired()));
      expect(storage.writeCount, 0);
    });

    test('400 VALIDATION → ValidationFailed', () {
      expect(
        repoWith(problem(400, 'VALIDATION', {'email': 'Email wajib diisi'}))
            .login(email: '', password: 'rahasia123'),
        throwsA(ValidationFailed({'email': 'Email wajib diisi'})),
      );
    });

    test('500 → ServerFailure', () {
      expect(
        repoWith(problem(500, 'INTERNAL_ERROR'))
            .login(email: 'budi@mail.com', password: 'rahasia123'),
        throwsA(const ServerFailure()),
      );
    });

    test('koneksi ditolak → ServerUnreachable', () {
      expect(
        repoWith(OfflineHttpAdapter())
            .login(email: 'budi@mail.com', password: 'rahasia123'),
        throwsA(const ServerUnreachable()),
      );
    });

    test('batas waktu habis → ServerUnreachable', () async {
      await expectLater(
        repoWith(timeout())
            .login(email: 'budi@mail.com', password: 'rahasia123'),
        throwsA(const ServerUnreachable()),
      );
      expect(storage.writeCount, 0);
    });

    final incomplete = <String, Object?>{
      'tanpa accessToken': {...loginJson}..remove('accessToken'),
      'accessToken kosong': {...loginJson, 'accessToken': ''},
      'accessToken bukan teks': {...loginJson, 'accessToken': 123},
      'tanpa user': {...loginJson}..remove('user'),
      'user.id bukan bilangan bulat': {
        ...loginJson,
        'user': {...userJson, 'id': '7'},
      },
      'tanpa user.email': {
        ...loginJson,
        'user': {...userJson}..remove('email'),
      },
      'body daftar, bukan objek': [loginJson],
    };
    for (final MapEntry(key: name, value: body) in incomplete.entries) {
      test('200 $name → UnexpectedFailure, sesi tidak disimpan', () async {
        await expectLater(
          repoWith(answer(200, body))
              .login(email: 'budi@mail.com', password: 'rahasia123'),
          throwsA(isA<UnexpectedFailure>()),
        );
        expect(storage.writeCount, 0);
      });
    }

    test('200 halaman HTML (login Wi-Fi publik) → UnexpectedFailure', () async {
      await expectLater(
        repoWith(
          FakeHttpAdapter(
            (_) => const FakeHttpResponse.raw(200, '<html>Login Wi-Fi</html>'),
          ),
        ).login(email: 'budi@mail.com', password: 'rahasia123'),
        throwsA(isA<UnexpectedFailure>()),
      );
      expect(storage.writeCount, 0);
    });

    test('HTTP berhasil tetapi sesi gagal disimpan → UnexpectedFailure, '
        'dicatat tanpa token, sesi tidak dihapus', () async {
      storage.writeError = storageError;

      await expectLater(
        repoWith(answer(200, loginJson))
            .login(email: 'budi@mail.com', password: 'rahasia123'),
        throwsA(isA<UnexpectedFailure>()),
      );
      expect(storage.session, isNull);
      expect(storage.clearCount, 0);
      expect(logs, hasLength(1));
      expect(logs.single, isNot(contains(token)));
    });
  });

  group('restoreSession', () {
    test('ada sesi → sesi itu, tanpa request ke server', () async {
      storage.session = session;
      final adapter = OfflineHttpAdapter();

      expect(await repoWith(adapter).restoreSession(), session);
      expect(adapter.requests, isEmpty);
    });

    test('belum masuk → null', () async {
      expect(await repoWith(OfflineHttpAdapter()).restoreSession(), isNull);
    });

    test('penyimpanan gagal dibaca → null, sesi tidak dihapus, '
        'dicatat tanpa token', () async {
      storage
        ..session = session
        ..readError = storageError;

      expect(await repoWith(OfflineHttpAdapter()).restoreSession(), isNull);
      expect(storage.clearCount, 0);
      expect(storage.session, session);
      expect(logs, hasLength(1));
      expect(logs.single, contains('Sesi tidak terbaca'));
      expect(logs.single, isNot(contains(token)));
    });

    test('Error (bug), bukan Exception, tetap terlempar', () {
      storage.readError = StateError('bug');

      expect(
        repoWith(OfflineHttpAdapter()).restoreSession(),
        throwsA(isA<StateError>()),
      );
    });
  });

  group('fetchProfile', () {
    test('GET /api/v1/auth/me dengan header Bearer dari sesi', () async {
      final adapter = answer(200, userJson);

      await repoWith(adapter).fetchProfile(session);

      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(request.uri.toString(), '$baseUrl/api/v1/auth/me');
      expect(request.headers['Authorization'], 'Bearer $token');
    });

    test('email sama → sesi sama, tidak ada penulisan', () async {
      storage.session = session;

      expect(
        await repoWith(answer(200, userJson)).fetchProfile(session),
        session,
      );
      expect(storage.writeCount, 0);
    });

    test('email berubah → sesi tersimpan diperbarui', () async {
      storage.session = session;
      final updated = session.copyWith(email: 'baru@mail.com');

      final result = await repoWith(
        answer(200, {...userJson, 'email': 'baru@mail.com'}),
      ).fetchProfile(session);

      expect(result, updated);
      expect(storage.session, updated);
    });

    test('sudah keluar selama request → tidak dipulihkan', () async {
      final result = await repoWith(
        answer(200, {...userJson, 'email': 'baru@mail.com'}),
      ).fetchProfile(session);

      expect(result.email, 'baru@mail.com');
      expect(storage.session, isNull);
      expect(storage.writeCount, 0);
    });

    test('sudah masuk dengan token lain → sesi baru tidak ditimpa', () async {
      final other = session.copyWith(accessToken: 'token-lain');
      storage.session = other;

      await repoWith(answer(200, {...userJson, 'email': 'baru@mail.com'}))
          .fetchProfile(session);

      expect(storage.session, other);
      expect(storage.writeCount, 0);
    });

    test('401 UNAUTHORIZED → SessionExpired, bukan InvalidCredentials '
        '(dibedakan lewat code); sesi tidak dihapus di sini', () async {
      storage.session = session;

      final failure = await repoWith(problem(401, 'UNAUTHORIZED'))
          .fetchProfile(session)
          .then<Object?>((_) => null, onError: (Object e) => e);

      expect(failure, const SessionExpired());
      expect(failure, isNot(const InvalidCredentials()));
      expect(storage.session, session);
      expect(storage.clearCount, 0);
    });

    test('id berbeda dengan sesi → UnexpectedFailure, tidak ditulis', () async {
      storage.session = session;

      await expectLater(
        repoWith(answer(200, {...userJson, 'id': 8, 'email': 'lain@mail.com'}))
            .fetchProfile(session),
        throwsA(isA<UnexpectedFailure>()),
      );
      expect(storage.writeCount, 0);
    });

    test('body tidak lengkap → UnexpectedFailure', () {
      expect(
        repoWith(answer(200, {'id': 7})).fetchProfile(session),
        throwsA(isA<UnexpectedFailure>()),
      );
    });

    test('server mati → ServerUnreachable', () {
      expect(
        repoWith(OfflineHttpAdapter()).fetchProfile(session),
        throwsA(const ServerUnreachable()),
      );
    });

    test('gagal menyimpan email baru → UnexpectedFailure, dicatat tanpa '
        'token', () async {
      storage
        ..session = session
        ..writeError = storageError;

      await expectLater(
        repoWith(answer(200, {...userJson, 'email': 'baru@mail.com'}))
            .fetchProfile(session),
        throwsA(isA<UnexpectedFailure>()),
      );
      expect(storage.session, session);
      expect(logs.single, isNot(contains(token)));
    });

    test('gagal membaca sesi sebelum menyimpan email baru → '
        'UnexpectedFailure, dicatat tanpa token, sesi tidak ditulis', () async {
      storage
        ..session = session
        ..readError = storageError;

      await expectLater(
        repoWith(answer(200, {...userJson, 'email': 'baru@mail.com'}))
            .fetchProfile(session),
        throwsA(isA<UnexpectedFailure>()),
      );
      expect(storage.writeCount, 0);
      expect(storage.session, session);
      expect(logs.single, contains('Membaca sesi gagal'));
      expect(logs.single, isNot(contains(token)));
    });
  });

  group('logout', () {
    test('menghapus sesi tanpa request ke server', () async {
      storage.session = session;
      final adapter = OfflineHttpAdapter();

      await repoWith(adapter).logout();

      expect(storage.session, isNull);
      expect(storage.clearCount, 1);
      expect(adapter.requests, isEmpty);
    });

    test(
      'gagal menghapus → UnexpectedFailure (pengguna tahu masih masuk)',
      () async {
        storage
          ..session = session
          ..clearError = storageError;

        await expectLater(
          repoWith(OfflineHttpAdapter()).logout(),
          throwsA(isA<UnexpectedFailure>()),
        );
        expect(storage.session, session);
        expect(logs.single, isNot(contains(token)));
      },
    );
  });
}
