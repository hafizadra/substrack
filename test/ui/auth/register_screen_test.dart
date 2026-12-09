import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/app.dart';
import 'package:subscription_tracker/domain/models/auth_failure.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';
import 'package:subscription_tracker/routing/app_router.dart';
import 'package:subscription_tracker/ui/auth/view_models/auth_session_view_model.dart';
import 'package:subscription_tracker/ui/auth/widgets/auth_prefill.dart';
import 'package:subscription_tracker/ui/auth/widgets/login_screen.dart';
import 'package:subscription_tracker/ui/auth/widgets/register_screen.dart';
import 'package:subscription_tracker/ui/dashboard/widgets/dashboard_screen.dart';

import '../../fakes/fake_auth_repository.dart';
import '../../helpers/test_providers.dart';

// US-01 (daftar), tugas B.2.6.
const _session = AuthSession(
  accessToken: 'token-rahasia',
  userId: 7,
  email: 'budi@mail.com',
);

Future<void> _pump(
  WidgetTester tester,
  FakeAuthRepository repository, {
  AuthPrefill? prefill,
}) async {
  await tester.pumpWidget(
    testProviderScope(
      authRepository: repository,
      child: MaterialApp(home: RegisterScreen(prefill: prefill)),
    ),
  );
}

Finder get _emailField => find.widgetWithText(TextFormField, 'Email');
Finder get _passwordField => find.widgetWithText(TextFormField, 'Password');
Finder get _registerButton => find.widgetWithText(FilledButton, 'Daftar');

String _textOf(WidgetTester tester, Finder field) =>
    tester.widget<TextFormField>(field).controller!.text;

Future<void> _fill(
  WidgetTester tester, {
  String email = 'budi@mail.com',
  String password = 'rahasia123',
}) async {
  await tester.enterText(_emailField, email);
  await tester.enterText(_passwordField, password);
}

Future<void> _submit(WidgetTester tester) async {
  await tester.tap(_registerButton);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('menampilkan Email, Password (tanpa "Ulangi password", K6), '
      'tombol Daftar, dan tautan ke Masuk', (tester) async {
    await _pump(tester, FakeAuthRepository());

    expect(_emailField, findsOneWidget);
    expect(_passwordField, findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(_registerButton, findsOneWidget);
    expect(find.text('Sudah punya akun? Masuk'), findsOneWidget);
  });

  testWidgets('prefill mengisi email', (tester) async {
    await _pump(
      tester,
      FakeAuthRepository(),
      prefill: const AuthPrefill(email: 'budi@mail.com'),
    );

    expect(_textOf(tester, _emailField), 'budi@mail.com');
  });

  testWidgets('kolom kosong ditandai tanpa request ke server', (tester) async {
    final repository = FakeAuthRepository(loginResult: _session);
    await _pump(tester, repository);

    await _submit(tester);

    expect(find.text('Email wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);
    expect(repository.registerCalls, isEmpty);
  });

  testWidgets('password 7 karakter ditolak di HP', (tester) async {
    final repository = FakeAuthRepository(loginResult: _session);
    await _pump(tester, repository);

    await _fill(tester, password: 'rahasia');
    await _submit(tester);

    expect(
      find.text('Password minimal 8 dan maksimal 64 karakter'),
      findsOneWidget,
    );
    expect(repository.registerCalls, isEmpty);
  });

  testWidgets('email yang sah di server (a@b) tidak ditolak aplikasi', (
    tester,
  ) async {
    // Server dibuat gagal supaya layar (tanpa router) tidak berpindah;
    // yang diuji hanya bahwa request terkirim.
    final repository = FakeAuthRepository(registerError: const ServerFailure());
    await _pump(tester, repository);

    await _fill(tester, email: 'a@b');
    await _submit(tester);

    expect(repository.registerCalls.single.email, 'a@b');
  });

  testWidgets('email yang lolos di HP tetapi ditolak server (a@b.) → '
      'errors.email tampil di bawah kolom email', (tester) async {
    final repository = FakeAuthRepository(
      registerError: ValidationFailed({'email': 'Format email tidak valid'}),
    );
    await _pump(tester, repository);

    await _fill(tester, email: 'a@b.');
    await _submit(tester);

    expect(repository.registerCalls.single.email, 'a@b.');
    expect(
      find.descendant(
        of: _emailField,
        matching: find.text('Format email tidak valid'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('email sudah dipakai → pesan di bawah kolom email, isian tetap, '
      'hilang saat email diketik', (tester) async {
    await _pump(tester, FakeAuthRepository(registerError: const EmailTaken()));

    await _fill(tester);
    await _submit(tester);

    expect(
      find.descendant(
        of: _emailField,
        matching: find.text('Email sudah digunakan'),
      ),
      findsOneWidget,
    );
    expect(_textOf(tester, _emailField), 'budi@mail.com');
    expect(_textOf(tester, _passwordField), 'rahasia123');

    await tester.enterText(_emailField, 'budi2@mail.com');
    await tester.pump();
    expect(find.text('Email sudah digunakan'), findsNothing);
  });

  testWidgets('selama mengirim: tombol dan tautan nonaktif, tombol dengan '
      'indikator', (tester) async {
    final repository = FakeAuthRepository(loginResult: _session)
      ..registerGate = Completer<void>();
    await _pump(tester, repository);

    await _fill(tester);
    await tester.tap(_registerButton);
    await tester.pump();

    final button = find.byType(FilledButton);
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    expect(
      find.descendant(
        of: button,
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );
    final link = find.widgetWithText(TextButton, 'Sudah punya akun? Masuk');
    expect(tester.widget<TextButton>(link).onPressed, isNull);

    await tester.tap(button);
    await tester.pump();
    expect(repository.registerCalls, hasLength(1));

    // Selesai di layar tanpa router: daftar gagal supaya tidak berpindah.
    repository.registerError = const ServerFailure();
    repository.registerGate!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('server mati → pesan di atas tombol, isian tidak hilang', (
    tester,
  ) async {
    await _pump(
      tester,
      FakeAuthRepository(registerError: const ServerUnreachable()),
    );

    await _fill(tester);
    await _submit(tester);

    expect(
      find.text(
        'Server tidak dapat dihubungi. Periksa koneksi lalu coba lagi.',
      ),
      findsOneWidget,
    );
    expect(_textOf(tester, _passwordField), 'rahasia123');
  });

  group('lewat router aplikasi', () {
    Future<ProviderContainer> pumpApp(
      WidgetTester tester,
      FakeAuthRepository repository,
    ) async {
      await tester.pumpWidget(
        testProviderScope(
          authRepository: repository,
          child: const SubscriptionTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();
      return ProviderScope.containerOf(
        tester.element(find.byType(SubscriptionTrackerApp)),
      );
    }

    Future<void> go(ProviderContainer container, String location) async {
      container.read(appRouterProvider).go(location);
    }

    testWidgets('/register membuka layar Daftar tanpa NavigationBar', (
      tester,
    ) async {
      final container = await pumpApp(tester, FakeAuthRepository());

      await go(container, AppRoutes.register);
      await tester.pumpAndSettle();

      expect(find.byType(RegisterScreen), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    });

    testWidgets('Masuk → "Belum punya akun? Daftar" → Daftar dengan email '
        'terbawa, lalu kembali ke Masuk tanpa menumpuk', (tester) async {
      final container = await pumpApp(tester, FakeAuthRepository());
      await go(container, AppRoutes.login);
      await tester.pumpAndSettle();

      await tester.enterText(_emailField, 'budi@mail.com');
      await tester.tap(find.text('Belum punya akun? Daftar'));
      await tester.pumpAndSettle();

      expect(find.byType(RegisterScreen), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
      expect(_textOf(tester, _emailField), 'budi@mail.com');

      await tester.enterText(_emailField, 'budi2@mail.com');
      await tester.tap(find.text('Sudah punya akun? Masuk'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(RegisterScreen), findsNothing);
      expect(_textOf(tester, _emailField), 'budi2@mail.com');
      // Tautan biasa: tanpa pemberitahuan akun dibuat.
      expect(find.text('Akun berhasil dibuat. Silakan masuk.'), findsNothing);
    });

    testWidgets('daftar berhasil → Dashboard, sesi tercatat', (tester) async {
      final container = await pumpApp(
        tester,
        FakeAuthRepository(loginResult: _session),
      );
      await go(container, AppRoutes.register);
      await tester.pumpAndSettle();

      await _fill(tester);
      await _submit(tester);

      expect(find.byType(DashboardScreen), findsOneWidget);
      expect(find.byType(RegisterScreen), findsNothing);
      expect(container.read(authSessionProvider).value, _session);
      // Instal bersih: Dashboard kosong dengan petunjuk 7.5b (tugas B.2.9).
      expect(
        find.text('Mulai dari sini: catat langganan pertamamu.'),
        findsOneWidget,
      );
    });

    testWidgets('daftar berhasil, login otomatis gagal → layar Masuk dengan '
        'email terisi, pemberitahuan, password kosong', (tester) async {
      final repository = FakeAuthRepository(
        loginError: const ServerUnreachable(),
      );
      final container = await pumpApp(tester, repository);
      await go(container, AppRoutes.register);
      await tester.pumpAndSettle();

      await _fill(tester);
      await _submit(tester);

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(RegisterScreen), findsNothing);
      expect(find.text('Akun berhasil dibuat. Silakan masuk.'), findsOneWidget);
      expect(_textOf(tester, _emailField), 'budi@mail.com');
      expect(_textOf(tester, _passwordField), isEmpty);
      expect(repository.registerCalls, hasLength(1));
      expect(container.read(authSessionProvider).value, isNull);
    });
  });
}
