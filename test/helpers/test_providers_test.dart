import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/api/api_client.dart';
import 'package:subscription_tracker/data/api/api_error.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/repositories/remote_auth_repository.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';

import '../fakes/fake_auth_repository.dart';
import '../fakes/fake_http_adapter.dart';
import '../fakes/fake_token_storage.dart';
import '../fakes/offline_http_adapter.dart';
import 'test_providers.dart';

// Tugas B.2.3: bawaan helper test tidak menyentuh Keychain asli maupun
// jaringan (architecture.md 7.3).
void main() {
  group('tokenStorageProvider', () {
    // Tugas B.2.7: bawaan sudah masuk, supaya test lama yang membuka
    // aplikasi tidak tertahan di layar Masuk.
    test('bawaan: FakeTokenStorage berisi testSession (sudah masuk)', () async {
      final container = createTestContainer();
      addTearDown(container.dispose);

      final storage = container.read(tokenStorageProvider);
      expect(storage, isA<FakeTokenStorage>());
      expect(await storage.read(), testSession);
    });

    test('parameter tokenStorage dipakai', () async {
      const session = AuthSession(accessToken: 't', userId: 1, email: 'a@b.c');
      final fake = FakeTokenStorage(session);
      final container = createTestContainer(tokenStorage: fake);
      addTearDown(container.dispose);

      expect(container.read(tokenStorageProvider), same(fake));
      expect(await container.read(tokenStorageProvider).read(), session);
    });
  });

  group('apiClientProvider', () {
    test('bawaan: setiap request gagal seperti server mati', () async {
      final container = createTestContainer();
      addTearDown(container.dispose);
      final adapter = container.read(apiHttpAdapterProvider);
      if (adapter is! OfflineHttpAdapter) {
        fail('Bawaan seharusnya OfflineHttpAdapter, bukan $adapter');
      }

      try {
        await container.read(apiClientProvider).dio.get<Object?>('/auth/me');
        fail('Request seharusnya gagal');
      } on DioException catch (e) {
        expect(e.type, DioExceptionType.connectionError);
        expect(ApiError.fromDioException(e), isA<ApiUnreachable>());
      }
      expect(adapter.requests, hasLength(1));
    });

    test('parameter httpAdapter menerima request', () async {
      final fake = FakeHttpAdapter(
        (_) => const FakeHttpResponse(200, {'status': 'UP'}),
      );
      final container = createTestContainer(httpAdapter: fake);
      addTearDown(container.dispose);

      final response = await container
          .read(apiClientProvider)
          .dio
          .get<Object?>('/auth/me');

      expect(response.data, {'status': 'UP'});
      expect(fake.requests.single.path, '/auth/me');
    });

    test('override apiClientProvider lewat overrides tetap berlaku', () {
      final client = ApiClient('http://server.test:8080');
      addTearDown(client.close);
      final container = createTestContainer(
        overrides: [apiClientProvider.overrideWithValue(client)],
      );
      addTearDown(container.dispose);

      expect(container.read(apiClientProvider), same(client));
    });
  });

  // Tugas B.2.5.
  group('authRepositoryProvider', () {
    test('bawaan: RemoteAuthRepository asli (tidak di-override)', () {
      final container = createTestContainer();
      addTearDown(container.dispose);

      expect(
        container.read(authRepositoryProvider),
        isA<RemoteAuthRepository>(),
      );
    });

    test('parameter authRepository dipakai', () {
      final fake = FakeAuthRepository();
      final container = createTestContainer(authRepository: fake);
      addTearDown(container.dispose);

      expect(container.read(authRepositoryProvider), same(fake));
    });
  });
}
