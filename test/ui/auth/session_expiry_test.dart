import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/app.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/repositories/remote_auth_repository.dart';
import 'package:subscription_tracker/domain/models/auth_failure.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';
import 'package:subscription_tracker/routing/app_router.dart';
import 'package:subscription_tracker/ui/auth/view_models/auth_session_view_model.dart';
import 'package:subscription_tracker/ui/auth/widgets/login_screen.dart';
import 'package:subscription_tracker/ui/core/today_provider.dart';
import 'package:subscription_tracker/ui/dashboard/widgets/dashboard_screen.dart';

import '../../fakes/fake_auth_repository.dart';
import '../../fakes/fake_http_adapter.dart';
import '../../fakes/fake_subscription_repository.dart';
import '../../fakes/fake_token_storage.dart';
import '../../fakes/offline_http_adapter.dart';
import '../../helpers/test_providers.dart';

// US-01, K3, K4, tugas B.2.8: sesi berakhir lewat 401 UNAUTHORIZED dan
// `GET /auth/me` saat aplikasi dibuka (architecture.md 7.3). Repository dan
// interceptor asli di atas adapter palsu dan FakeTokenStorage; tidak ada
// server sungguhan.
void main() {
  final expiredNotice = const SessionExpired().message;

  Map<String, Object> userJson(AuthSession session) => {
    'id': session.userId,
    'email': session.email,
    'role': 'USER',
    'createdAt': '2026-12-09T01:02:03.456Z',
  };

  const unauthorized = FakeHttpResponse(401, {
    'status': 401,
    'title': 'Unauthorized',
    'detail': 'Sesi tidak valid atau sudah berakhir. Silakan masuk kembali.',
    'code': 'UNAUTHORIZED',
  });

  /// Jawaban per path; path lain dijawab 404.
  FakeHttpAdapter server(Map<String, FakeHttpResponse> byPath) =>
      FakeHttpAdapter(
        (options) =>
            byPath[options.uri.path.replaceFirst('/api/v1', '')] ??
            const FakeHttpResponse(404),
      );

  /// Menunggu semua pekerjaan latar belakang (request, sinyal) selesai.
  Future<void> settle() => pumpEventQueue();

  group('GET /auth/me saat start', () {
    test(
      'memakai token sesi tersimpan; 200 → email terbaru disimpan',
      () async {
        final storage = FakeTokenStorage(testSession);
        final adapter = server({
          '/auth/me': FakeHttpResponse(
            200,
            userJson(testSession.copyWith(email: 'baru@test.com')),
          ),
        });
        final container = createTestContainer(
          tokenStorage: storage,
          httpAdapter: adapter,
        );
        addTearDown(container.dispose);

        expect(await container.read(authSessionProvider.future), testSession);
        await settle();

        expect(
          adapter.requests.single.headers['Authorization'],
          'Bearer ${testSession.accessToken}',
        );
        expect(
          container.read(authSessionProvider).value?.email,
          'baru@test.com',
        );
        expect(storage.session?.email, 'baru@test.com');
      },
    );

    test('layar tidak menunggu /auth/me', () async {
      final repository = FakeAuthRepository(storedSession: testSession)
        ..profileGate = Completer<void>();
      final container = createTestContainer(authRepository: repository);
      addTearDown(container.dispose);

      expect(await container.read(authSessionProvider.future), testSession);
      await settle();
      expect(repository.profileCalls, [testSession]);

      repository.profileGate!.complete();
    });

    test('401 UNAUTHORIZED → keluar, sesi di HP dihapus, pemberitahuan '
        'diisi', () async {
      final storage = FakeTokenStorage(testSession);
      final container = createTestContainer(
        tokenStorage: storage,
        httpAdapter: server({'/auth/me': unauthorized}),
      );
      addTearDown(container.dispose);

      await container.read(authSessionProvider.future);
      await settle();

      expect(
        container.read(authSessionProvider),
        const AsyncData<AuthSession?>(null),
      );
      expect(storage.session, isNull);
      expect(storage.clearCount, 1);
      expect(container.read(sessionNoticeProvider), expiredNotice);
    });

    test('server mati → tetap masuk, tanpa pemberitahuan (K4)', () async {
      final storage = FakeTokenStorage(testSession);
      final adapter = OfflineHttpAdapter();
      final container = createTestContainer(
        tokenStorage: storage,
        httpAdapter: adapter,
      );
      addTearDown(container.dispose);

      await container.read(authSessionProvider.future);
      await settle();

      expect(adapter.requests, hasLength(1));
      expect(container.read(authSessionProvider).value, testSession);
      expect(storage.clearCount, 0);
      expect(container.read(sessionNoticeProvider), isNull);
    });

    test('5xx → tetap masuk', () async {
      final container = createTestContainer(
        httpAdapter: server({
          '/auth/me': const FakeHttpResponse(500, {'code': 'INTERNAL_ERROR'}),
        }),
      );
      addTearDown(container.dispose);

      await container.read(authSessionProvider.future);
      await settle();

      expect(container.read(authSessionProvider).value, testSession);
      expect(container.read(sessionNoticeProvider), isNull);
    });

    test('belum masuk → tidak ada request', () async {
      final adapter = OfflineHttpAdapter();
      final container = createTestContainer(
        tokenStorage: FakeTokenStorage(),
        httpAdapter: adapter,
      );
      addTearDown(container.dispose);

      await container.read(authSessionProvider.future);
      await settle();

      expect(adapter.requests, isEmpty);
    });

    test('keluar selama /auth/me berjalan → jawaban 200 tidak memulihkan '
        'sesi', () async {
      final repository = FakeAuthRepository(storedSession: testSession)
        ..profileGate = Completer<void>()
        ..profileResult = testSession.copyWith(email: 'baru@test.com');
      final container = createTestContainer(authRepository: repository);
      addTearDown(container.dispose);
      await container.read(authSessionProvider.future);
      await settle();

      await container.read(authSessionProvider.notifier).signOut();
      repository.profileGate!.complete();
      await settle();

      expect(container.read(authSessionProvider).value, isNull);
    });

    test('container dibuang selama /auth/me berjalan → tidak error', () async {
      final repository = FakeAuthRepository(storedSession: testSession)
        ..profileGate = Completer<void>();
      final container = createTestContainer(authRepository: repository);
      await container.read(authSessionProvider.future);
      await settle();

      container.dispose();
      repository.profileGate!.complete();
      await settle();
    });
  });

  group('401 UNAUTHORIZED dari endpoint berlogin', () {
    test('tiga 401 hampir bersamaan → sesi dihapus sekali, satu '
        'pemberitahuan', () async {
      final storage = FakeTokenStorage(testSession);
      final container = createTestContainer(
        tokenStorage: storage,
        httpAdapter: server({'/subscriptions': unauthorized}),
      );
      addTearDown(container.dispose);
      await container.read(authSessionProvider.future);
      await settle();
      final notices = <String?>[];
      final subscription = container.listen(
        sessionNoticeProvider,
        (_, next) => notices.add(next),
      );
      addTearDown(subscription.close);

      final dio = container.read(apiClientProvider).dio;
      final results = await Future.wait([
        for (var i = 0; i < 3; i++)
          dio
              .get<Object?>('/subscriptions')
              .then<Object?>((r) => r, onError: (Object e) => e),
      ]);
      await settle();

      expect(results, everyElement(isA<DioException>()));
      expect(storage.clearCount, 1);
      expect(notices, [expiredNotice]);
      expect(container.read(authSessionProvider).value, isNull);
    });

    test('data langganan di HP tidak dihapus (K3)', () async {
      final container = createTestContainer(
        httpAdapter: server({'/subscriptions': unauthorized}),
      );
      addTearDown(container.dispose);
      await container.read(authSessionProvider.future);
      final repository = container.read(subscriptionRepositoryProvider);
      await repository.add(
        testSubscription(name: 'Netflix').copyWith(id: () => null),
      );

      await container
          .read(apiClientProvider)
          .dio
          .get<Object?>('/subscriptions')
          .then<Object?>((r) => r, onError: (Object e) => e);
      await settle();

      expect(container.read(authSessionProvider).value, isNull);
      final remaining = await repository.watchAll().first;
      expect(remaining.map((s) => s.name), ['Netflix']);
    });

    test('sesi gagal dihapus → tetap keluar; log tanpa token', () async {
      final storage = FakeTokenStorage(testSession)
        ..clearError = PlatformException(code: 'Keychain terkunci');
      final logs = <String>[];
      final container = createTestContainer(
        tokenStorage: storage,
        httpAdapter: server({'/auth/me': unauthorized}),
        overrides: [
          authRepositoryProvider.overrideWith(
            (ref) => RemoteAuthRepository(
              ref.watch(apiClientProvider),
              ref.watch(tokenStorageProvider),
              log: (message, error, stackTrace) =>
                  logs.add('$message | $error | $stackTrace'),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container.read(authSessionProvider.future);
      await settle();

      expect(container.read(authSessionProvider).value, isNull);
      expect(container.read(sessionNoticeProvider), expiredNotice);
      expect(storage.session, testSession);
      expect(logs, hasLength(1));
      expect(logs.single, isNot(contains(testSession.accessToken)));
    });

    test('INVALID_CREDENTIALS saat login tidak memicu sesi berakhir', () async {
      final container = createTestContainer(
        tokenStorage: FakeTokenStorage(),
        httpAdapter: server({
          '/auth/login': const FakeHttpResponse(401, {
            'status': 401,
            'code': 'INVALID_CREDENTIALS',
          }),
        }),
      );
      addTearDown(container.dispose);
      await container.read(authSessionProvider.future);

      await expectLater(
        container
            .read(authRepositoryProvider)
            .login(email: 'budi@mail.com', password: 'salah12345'),
        throwsA(const InvalidCredentials()),
      );
      await settle();

      expect(container.read(sessionNoticeProvider), isNull);
    });
  });

  group('AuthSessionNotifier menerima token ditolak', () {
    const newSession = AuthSession(
      accessToken: 'token-baru',
      userId: 1,
      email: 'pengguna@test.com',
    );

    test('token lama setelah masuk lagi → diabaikan', () async {
      final repository = FakeAuthRepository(storedSession: testSession);
      final container = createTestContainer(authRepository: repository);
      addTearDown(container.dispose);
      await container.read(authSessionProvider.future);
      container.read(authSessionProvider.notifier).signedIn(newSession);

      container
          .read(sessionRejectionSignalProvider)
          .reject(testSession.accessToken);
      await settle();

      expect(container.read(authSessionProvider).value, newSession);
      expect(repository.logoutCount, 0);
      expect(container.read(sessionNoticeProvider), isNull);
    });

    test('tiga sinyal sekaligus selama penghapusan berjalan → logout sekali, '
        'satu pemberitahuan', () async {
      final repository = FakeAuthRepository(storedSession: testSession)
        ..logoutGate = Completer<void>();
      final container = createTestContainer(authRepository: repository);
      addTearDown(container.dispose);
      await container.read(authSessionProvider.future);
      final notices = <String?>[];
      final subscription = container.listen(
        sessionNoticeProvider,
        (_, next) => notices.add(next),
      );
      addTearDown(subscription.close);

      final signal = container.read(sessionRejectionSignalProvider);
      for (var i = 0; i < 3; i++) {
        signal.reject(testSession.accessToken);
      }
      await settle();
      repository.logoutGate!.complete();
      await settle();
      signal.reject(testSession.accessToken);
      await settle();

      expect(repository.logoutCount, 1);
      expect(notices, [expiredNotice]);
      expect(container.read(authSessionProvider).value, isNull);
    });

    test('masuk lagi selama penghapusan berjalan → sesi baru tidak '
        'dibatalkan', () async {
      final repository = FakeAuthRepository(storedSession: testSession)
        ..logoutGate = Completer<void>();
      final container = createTestContainer(authRepository: repository);
      addTearDown(container.dispose);
      await container.read(authSessionProvider.future);

      container
          .read(sessionRejectionSignalProvider)
          .reject(testSession.accessToken);
      await settle();
      container.read(authSessionProvider.notifier).signedIn(newSession);
      repository.logoutGate!.complete();
      await settle();

      expect(container.read(authSessionProvider).value, newSession);
    });

    test('berhasil masuk → pemberitahuan dikosongkan', () async {
      final repository = FakeAuthRepository(storedSession: testSession);
      final container = createTestContainer(authRepository: repository);
      addTearDown(container.dispose);
      await container.read(authSessionProvider.future);
      container
          .read(sessionRejectionSignalProvider)
          .reject(testSession.accessToken);
      await settle();
      expect(container.read(sessionNoticeProvider), expiredNotice);

      container.read(authSessionProvider.notifier).signedIn(newSession);

      expect(container.read(sessionNoticeProvider), isNull);
    });
  });

  group('layar', () {
    Future<ProviderContainer> pumpApp(
      WidgetTester tester,
      FakeHttpAdapter adapter,
    ) async {
      await tester.pumpWidget(
        testProviderScope(
          httpAdapter: adapter,
          overrides: [
            todayProvider.overrideWithValue(DateTime.utc(2026, 11, 17)),
          ],
          child: const SubscriptionTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();
      return ProviderScope.containerOf(
        tester.element(find.byType(SubscriptionTrackerApp)),
      );
    }

    testWidgets('/auth/me 401 → layar Masuk dengan pemberitahuan; masuk lagi '
        '→ Dashboard tanpa pemberitahuan', (tester) async {
      final adapter = server({
        '/auth/me': unauthorized,
        '/auth/login': FakeHttpResponse(200, {
          'accessToken': 'token-baru',
          'tokenType': 'Bearer',
          'expiresIn': 604800,
          'user': userJson(testSession),
        }),
      });
      final container = await pumpApp(tester, adapter);

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text(expiredNotice), findsOneWidget);
      expect(
        container
            .read(appRouterProvider)
            .routerDelegate
            .currentConfiguration
            .uri
            .path,
        AppRoutes.login,
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        testSession.email,
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'rahasia123',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pumpAndSettle();

      expect(find.byType(DashboardScreen), findsOneWidget);
      expect(find.text(expiredNotice), findsNothing);
      expect(container.read(sessionNoticeProvider), isNull);
    });

    testWidgets('password salah setelah sesi berakhir → pesan error '
        'menggantikan pemberitahuan', (tester) async {
      await pumpApp(
        tester,
        server({
          '/auth/me': unauthorized,
          '/auth/login': const FakeHttpResponse(401, {
            'status': 401,
            'code': 'INVALID_CREDENTIALS',
          }),
        }),
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        testSession.email,
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'salah12345',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text('Email atau password salah'), findsOneWidget);
      expect(find.text(expiredNotice), findsNothing);
    });

    testWidgets('server mati saat dibuka → Dashboard (K4)', (tester) async {
      await tester.pumpWidget(
        testProviderScope(
          overrides: [
            todayProvider.overrideWithValue(DateTime.utc(2026, 11, 17)),
          ],
          child: const SubscriptionTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DashboardScreen), findsOneWidget);
      expect(find.text(expiredNotice), findsNothing);
    });
  });
}
