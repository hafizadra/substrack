import 'package:dio/dio.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/api/api_client.dart';
import 'package:subscription_tracker/data/api/auth_interceptor.dart';
import 'package:subscription_tracker/data/repositories/remote_auth_repository.dart';
import 'package:subscription_tracker/domain/models/auth_failure.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';

import '../../fakes/fake_http_adapter.dart';
import '../../fakes/fake_token_storage.dart';
import '../../fakes/offline_http_adapter.dart';

// Tugas P.1.3: nama tampilan dari server dan tiga method profil (US-17 PR-2,
// PR-8; architecture.md 7.5.2–7.5.5). Kontrak dari P.1.2: UserResponse selalu
// membawa displayName (bisa null); ganti password menjawab LoginResponse.
// AuthInterceptor dipasang seperti di aplikasi, supaya kabar 401 ikut diuji.
void main() {
  const baseUrl = 'http://server.test:8080';
  const token = 'eyJ.rahasia-sekali.sig';
  const newToken = 'eyJ.token-baru.sig';
  const session = AuthSession(
    accessToken: token,
    userId: 7,
    email: 'budi@mail.com',
  );
  const userJson = {
    'id': 7,
    'email': 'budi@mail.com',
    'displayName': null,
    'role': 'USER',
    'createdAt': '2026-12-09T01:02:03.456Z',
  };
  Map<String, Object?> loginJson(Map<String, Object?> user) => {
    'accessToken': newToken,
    'tokenType': 'Bearer',
    'expiresIn': 604800,
    'user': user,
  };

  late FakeTokenStorage storage;
  late List<String> logs;
  late List<String> rejected;

  setUp(() {
    storage = FakeTokenStorage();
    logs = [];
    rejected = [];
  });

  RemoteAuthRepository repoWith(HttpClientAdapter adapter) {
    final client = ApiClient(baseUrl, adapter: adapter);
    client.dio.interceptors.add(AuthInterceptor(storage, rejected.add));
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

  final storageError = PlatformException(
    code: 'KeychainLocked',
    message: 'Keychain terkunci',
  );

  group('nama dari login dan GET /auth/me', () {
    test('login: displayName berisi → sesi bernama, tersimpan', () async {
      final result = await repoWith(
        answer(200, loginJson({...userJson, 'displayName': 'Budi'})),
      ).login(email: 'budi@mail.com', password: 'rahasia123');

      expect(result.displayName, 'Budi');
      expect(storage.session, result);
    });

    final noName = <String, Map<String, Object?>>{
      'displayName null': userJson,
      'kunci displayName tidak ada': {...userJson}..remove('displayName'),
    };
    for (final MapEntry(key: name, value: user) in noName.entries) {
      test('login: $name → nama null', () async {
        final result = await repoWith(answer(200, loginJson(user)))
            .login(email: 'budi@mail.com', password: 'rahasia123');

        expect(result.displayName, isNull);
        expect(storage.session, result);
      });
    }

    // Keputusan K-d.
    test('login: displayName bukan teks → UnexpectedFailure, tidak '
        'disimpan', () async {
      await expectLater(
        repoWith(answer(200, loginJson({...userJson, 'displayName': 123})))
            .login(email: 'budi@mail.com', password: 'rahasia123'),
        throwsA(isA<UnexpectedFailure>()),
      );
      expect(storage.writeCount, 0);
    });

    test('register: displayName bukan teks → UnexpectedFailure', () {
      expect(
        repoWith(answer(201, {...userJson, 'displayName': 123}))
            .register(email: 'budi@mail.com', password: 'rahasia123'),
        throwsA(isA<UnexpectedFailure>()),
      );
    });

    test('fetchProfile: nama baru → sesi tersimpan diperbarui', () async {
      storage.session = session;

      final result = await repoWith(
        answer(200, {...userJson, 'displayName': 'Budi'}),
      ).fetchProfile(session);

      expect(result, session.copyWith(displayName: () => 'Budi'));
      expect(storage.session, result);
    });

    test('fetchProfile: nama dihapus di perangkat lain → nama null '
        'tersimpan', () async {
      final named = session.copyWith(displayName: () => 'Budi');
      storage.session = named;

      final result = await repoWith(answer(200, userJson)).fetchProfile(named);

      expect(result, session);
      expect(storage.session, session);
    });

    test('fetchProfile: nama sama → tidak ada penulisan', () async {
      final named = session.copyWith(displayName: () => 'Budi');
      storage.session = named;

      await repoWith(answer(200, {...userJson, 'displayName': 'Budi'}))
          .fetchProfile(named);

      expect(storage.writeCount, 0);
    });

    test('fetchProfile: nama berubah tetapi token tersimpan lain → '
        'tidak ditimpa', () async {
      final other = session.copyWith(accessToken: 'token-lain');
      storage.session = other;

      await repoWith(answer(200, {...userJson, 'displayName': 'Budi'}))
          .fetchProfile(session);

      expect(storage.session, other);
      expect(storage.writeCount, 0);
    });
  });

  group('updateDisplayName', () {
    setUp(() => storage.session = session);

    test('PATCH /api/v1/auth/me, body selalu berisi kunci displayName, '
        'header Bearer', () async {
      final adapter = answer(200, {...userJson, 'displayName': 'Budi'});

      await repoWith(adapter).updateDisplayName('Budi');
      await repoWith(adapter).updateDisplayName(null);

      final [first, second] = adapter.requests;
      expect(first.method, 'PATCH');
      expect(first.uri.toString(), '$baseUrl/api/v1/auth/me');
      expect(first.headers['Authorization'], 'Bearer $token');
      expect(first.data, {'displayName': 'Budi'});
      expect(second.data, {'displayName': null});
    });

    test('200 → nama dari jawaban, token tetap, tersimpan', () async {
      final result = await repoWith(
        answer(200, {...userJson, 'displayName': 'Budi Santoso'}),
      ).updateDisplayName(' Budi Santoso ');

      expect(result, session.copyWith(displayName: () => 'Budi Santoso'));
      expect(storage.session, result);
    });

    test('hapus nama → sesi tersimpan tanpa nama', () async {
      storage.session = session.copyWith(displayName: () => 'Budi');

      final result = await repoWith(answer(200, userJson))
          .updateDisplayName(null);

      expect(result, session);
      expect(storage.session, session);
    });

    test(
      '400 VALIDATION → ValidationFailed per kolom, tidak ditulis',
      () async {
        await expectLater(
          repoWith(
            problem(400, 'VALIDATION', {
              'displayName': 'Nama maksimal 50 karakter',
            }),
          ).updateDisplayName('x' * 51),
          throwsA(
            ValidationFailed({'displayName': 'Nama maksimal 50 karakter'}),
          ),
        );
        expect(storage.writeCount, 0);
      },
    );

    test(
      '401 UNAUTHORIZED → SessionExpired dan token dikabarkan ditolak',
      () async {
        await expectLater(
          repoWith(problem(401, 'UNAUTHORIZED')).updateDisplayName('Budi'),
          throwsA(const SessionExpired()),
        );
        expect(rejected, [token]);
        expect(storage.writeCount, 0);
      },
    );

    test('500 → ServerFailure', () {
      expect(
        repoWith(problem(500, 'INTERNAL')).updateDisplayName('Budi'),
        throwsA(isA<ServerFailure>()),
      );
    });

    test('server mati → ServerUnreachable, sesi tidak berubah', () async {
      await expectLater(
        repoWith(OfflineHttpAdapter()).updateDisplayName('Budi'),
        throwsA(const ServerUnreachable()),
      );
      expect(storage.session, session);
    });

    test('belum masuk → SessionExpired tanpa request', () async {
      storage.session = null;
      final adapter = answer(200, userJson);

      await expectLater(
        repoWith(adapter).updateDisplayName('Budi'),
        throwsA(const SessionExpired()),
      );
      expect(adapter.requests, isEmpty);
    });

    test('body tidak sesuai kontrak → UnexpectedFailure', () async {
      await expectLater(
        repoWith(answer(200, {'id': 7})).updateDisplayName('Budi'),
        throwsA(isA<UnexpectedFailure>()),
      );
      expect(storage.writeCount, 0);
    });

    test('id jawaban berbeda → UnexpectedFailure, tidak ditulis', () async {
      await expectLater(
        repoWith(answer(200, {...userJson, 'id': 8, 'email': 'lain@mail.com'}))
            .updateDisplayName('Budi'),
        throwsA(isA<UnexpectedFailure>()),
      );
      expect(storage.writeCount, 0);
    });

    test('keluar selama request → tidak dipulihkan', () async {
      final adapter = FakeHttpAdapter((_) {
        storage.session = null;
        return FakeHttpResponse(200, {...userJson, 'displayName': 'B'});
      });

      final result = await repoWith(adapter).updateDisplayName('B');

      expect(result.displayName, 'B');
      expect(storage.session, isNull);
      expect(storage.writeCount, 0);
    });

    test('berganti akun selama request → sesi akun lain tidak '
        'disentuh', () async {
      const other = AuthSession(
        accessToken: 'token-akun-lain',
        userId: 8,
        email: 'lain@mail.com',
      );
      final adapter = FakeHttpAdapter((_) {
        storage.session = other;
        return FakeHttpResponse(200, {...userJson, 'displayName': 'B'});
      });

      await repoWith(adapter).updateDisplayName('B');

      expect(storage.session, other);
      expect(storage.writeCount, 0);
    });

    test('masuk lagi ke akun yang sama selama request → nama digabung ke '
        'token terbaru, token lama tidak kembali', () async {
      final relogged = session.copyWith(accessToken: 'token-masuk-lagi');
      final adapter = FakeHttpAdapter((_) {
        storage.session = relogged;
        return FakeHttpResponse(200, {...userJson, 'displayName': 'B'});
      });

      final result = await repoWith(adapter).updateDisplayName('B');

      expect(result, relogged.copyWith(displayName: () => 'B'));
      expect(storage.session, result);
    });

    test('gagal menyimpan → UnexpectedFailure, dicatat tanpa token', () async {
      storage.writeError = storageError;

      await expectLater(
        repoWith(answer(200, {...userJson, 'displayName': 'Budi'}))
            .updateDisplayName('Budi'),
        throwsA(isA<UnexpectedFailure>()),
      );
      expect(storage.session, session);
      expect(logs.single, contains('Menyimpan sesi gagal'));
      expect(logs.single, isNot(contains(token)));
    });
  });

  group('changeEmail', () {
    setUp(() => storage.session = session);

    test(
      'PUT /api/v1/auth/me/email, email di-trim, password apa adanya',
      () async {
        final adapter = answer(200, {...userJson, 'email': 'baru@mail.com'});

        await repoWith(adapter).changeEmail(
          email: '  Baru@Mail.com ',
          currentPassword: ' rahasia123 ',
        );

        final request = adapter.requests.single;
        expect(request.method, 'PUT');
        expect(request.uri.toString(), '$baseUrl/api/v1/auth/me/email');
        expect(request.headers['Authorization'], 'Bearer $token');
        expect(request.data, {
          'email': 'Baru@Mail.com',
          'currentPassword': ' rahasia123 ',
        });
      },
    );

    test('200 → email baru, token tetap, tersimpan', () async {
      final result = await repoWith(
        answer(200, {...userJson, 'email': 'baru@mail.com'}),
      ).changeEmail(email: 'baru@mail.com', currentPassword: 'rahasia123');

      expect(result, session.copyWith(email: 'baru@mail.com'));
      expect(storage.session, result);
    });

    test('400 password saat ini salah → ValidationFailed di kolom '
        'currentPassword (PR-3), tidak ditulis', () async {
      await expectLater(
        repoWith(
          problem(400, 'VALIDATION', {
            'currentPassword': 'Password saat ini salah',
          }),
        ).changeEmail(email: 'baru@mail.com', currentPassword: 'salah'),
        throwsA(
          ValidationFailed({'currentPassword': 'Password saat ini salah'}),
        ),
      );
      expect(storage.writeCount, 0);
      expect(rejected, isEmpty);
    });

    test('409 EMAIL_TAKEN → EmailTaken (PR-4), tidak ditulis', () async {
      await expectLater(
        repoWith(problem(409, 'EMAIL_TAKEN'))
            .changeEmail(email: 'lain@mail.com', currentPassword: 'rahasia123'),
        throwsA(const EmailTaken()),
      );
      expect(storage.session, session);
    });

    test(
      '401 UNAUTHORIZED → SessionExpired dan token dikabarkan ditolak',
      () async {
        await expectLater(
          repoWith(
            problem(401, 'UNAUTHORIZED'),
          ).changeEmail(email: 'baru@mail.com', currentPassword: 'rahasia123'),
          throwsA(const SessionExpired()),
        );
        expect(rejected, [token]);
      },
    );

    test('server mati → ServerUnreachable', () {
      expect(
        repoWith(OfflineHttpAdapter())
            .changeEmail(email: 'baru@mail.com', currentPassword: 'rahasia123'),
        throwsA(const ServerUnreachable()),
      );
    });

    test('keluar selama request → tidak dipulihkan', () async {
      final adapter = FakeHttpAdapter((_) {
        storage.session = null;
        return FakeHttpResponse(200, {...userJson, 'email': 'baru@mail.com'});
      });

      await repoWith(adapter)
          .changeEmail(email: 'baru@mail.com', currentPassword: 'rahasia123');

      expect(storage.session, isNull);
      expect(storage.writeCount, 0);
    });
  });

  group('changePassword', () {
    setUp(() => storage.session = session);

    test('PUT /api/v1/auth/me/password dengan token lama, password apa '
        'adanya', () async {
      final adapter = answer(200, loginJson(userJson));

      await repoWith(
        adapter,
      ).changePassword(currentPassword: ' lama123 ', newPassword: ' baru1234 ');

      final request = adapter.requests.single;
      expect(request.method, 'PUT');
      expect(request.uri.toString(), '$baseUrl/api/v1/auth/me/password');
      expect(request.headers['Authorization'], 'Bearer $token');
      expect(request.data, {
        'currentPassword': ' lama123 ',
        'newPassword': ' baru1234 ',
      });
    });

    test(
      '200 → token baru tersimpan, nama dan email dari jawaban (PR-8)',
      () async {
        final result = await repoWith(
          answer(200, loginJson({...userJson, 'displayName': 'Budi'})),
        ).changePassword(currentPassword: 'lama1234', newPassword: 'baru1234');

        const expected = AuthSession(
          accessToken: newToken,
          userId: 7,
          email: 'budi@mail.com',
          displayName: 'Budi',
        );
        expect(result, expected);
        expect(storage.session, expected);
        expect(rejected, isEmpty);
      },
    );

    test('400 password baru tidak sah → ValidationFailed di kolom '
        'newPassword (PR-6), token lama tetap', () async {
      await expectLater(
        repoWith(
          problem(400, 'VALIDATION', {
            'newPassword': 'Password baru harus berbeda dari password saat ini',
          }),
        ).changePassword(currentPassword: 'lama1234', newPassword: 'lama1234'),
        throwsA(
          ValidationFailed({
            'newPassword': 'Password baru harus berbeda dari password saat ini',
          }),
        ),
      );
      expect(storage.session, session);
    });

    test(
      '401 UNAUTHORIZED → SessionExpired dan token dikabarkan ditolak',
      () async {
        await expectLater(
          repoWith(problem(401, 'UNAUTHORIZED')).changePassword(
            currentPassword: 'lama1234',
            newPassword: 'baru1234',
          ),
          throwsA(const SessionExpired()),
        );
        expect(rejected, [token]);
      },
    );

    test('jawaban hilang (timeout) → ServerUnreachable, token lama tetap '
        'tersimpan', () async {
      final adapter = FakeHttpAdapter(
        (o) => throw DioException.receiveTimeout(
          timeout: const Duration(seconds: 15),
          requestOptions: o,
        ),
      );

      await expectLater(
        repoWith(
          adapter,
        ).changePassword(currentPassword: 'lama1234', newPassword: 'baru1234'),
        throwsA(const ServerUnreachable()),
      );
      expect(storage.session, session);
      expect(storage.writeCount, 0);
    });

    final invalid = <String, Object?>{
      'tanpa accessToken': {...loginJson(userJson)}..remove('accessToken'),
      'UserResponse saja (bukan LoginResponse)': userJson,
      'id berbeda': loginJson({...userJson, 'id': 8}),
    };
    for (final MapEntry(key: name, value: body) in invalid.entries) {
      test('200 $name → UnexpectedFailure, tidak ditulis', () async {
        await expectLater(
          repoWith(answer(200, body)).changePassword(
            currentPassword: 'lama1234',
            newPassword: 'baru1234',
          ),
          throwsA(isA<UnexpectedFailure>()),
        );
        expect(storage.writeCount, 0);
      });
    }

    test('keluar selama request → token baru tidak disimpan', () async {
      final adapter = FakeHttpAdapter((_) {
        storage.session = null;
        return FakeHttpResponse(200, loginJson(userJson));
      });

      final result = await repoWith(adapter)
          .changePassword(currentPassword: 'lama1234', newPassword: 'baru1234');

      expect(result.accessToken, newToken);
      expect(storage.session, isNull);
      expect(storage.writeCount, 0);
    });

    test('gagal menyimpan token baru → UnexpectedFailure, dicatat tanpa '
        'token lama maupun baru', () async {
      storage.writeError = storageError;

      await expectLater(
        repoWith(
          answer(200, loginJson(userJson)),
        ).changePassword(currentPassword: 'lama1234', newPassword: 'baru1234'),
        throwsA(isA<UnexpectedFailure>()),
      );
      expect(storage.session, session);
      expect(logs.single, isNot(contains(token)));
      expect(logs.single, isNot(contains(newToken)));
    });
  });
}
