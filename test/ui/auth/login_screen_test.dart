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
import 'package:subscription_tracker/ui/dashboard/widgets/dashboard_screen.dart';

import '../../fakes/fake_auth_repository.dart';
import '../../helpers/test_providers.dart';

// US-01 (masuk), tugas B.2.5.
const _session = AuthSession(
  accessToken: 'token-rahasia',
  userId: 7,
  email: 'budi@mail.com',
);

Future<void> _pump(WidgetTester tester, FakeAuthRepository repository) async {
  await tester.pumpWidget(
    testProviderScope(
      authRepository: repository,
      child: const MaterialApp(home: LoginScreen()),
    ),
  );
}

Finder get _emailField => find.widgetWithText(TextFormField, 'Email');
Finder get _passwordField => find.widgetWithText(TextFormField, 'Password');
Finder get _loginButton => find.widgetWithText(FilledButton, 'Masuk');

String _textOf(WidgetTester tester, Finder field) =>
    tester.widget<TextFormField>(field).controller!.text;

bool _isObscured(WidgetTester tester) => tester
    .widget<EditableText>(
      find.descendant(of: _passwordField, matching: find.byType(EditableText)),
    )
    .obscureText;

Future<void> _fill(
  WidgetTester tester, {
  String email = 'budi@mail.com',
  String password = 'rahasia123',
}) async {
  await tester.enterText(_emailField, email);
  await tester.enterText(_passwordField, password);
}

void main() {
  testWidgets('menampilkan kolom Email, Password, dan tombol Masuk', (
    tester,
  ) async {
    await _pump(tester, FakeAuthRepository());

    expect(_emailField, findsOneWidget);
    expect(_passwordField, findsOneWidget);
    expect(_loginButton, findsOneWidget);
    expect(_isObscured(tester), isTrue);
  });

  testWidgets('kolom kosong ditandai tanpa request ke server', (tester) async {
    final repository = FakeAuthRepository(loginResult: _session);
    await _pump(tester, repository);

    await tester.tap(_loginButton);
    await tester.pump();

    expect(find.text('Email wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);
    expect(repository.loginCalls, isEmpty);
  });

  testWidgets('email tanpa @ ditandai', (tester) async {
    final repository = FakeAuthRepository(loginResult: _session);
    await _pump(tester, repository);

    await _fill(tester, email: 'budi.mail.com');
    await tester.tap(_loginButton);
    await tester.pump();

    expect(find.text('Format email tidak valid'), findsOneWidget);
    expect(repository.loginCalls, isEmpty);
  });

  testWidgets('tombol mata menampilkan dan menyembunyikan password (K6)', (
    tester,
  ) async {
    await _pump(tester, FakeAuthRepository());

    await tester.tap(find.byTooltip('Tampilkan password'));
    await tester.pump();
    expect(_isObscured(tester), isFalse);
    expect(find.byTooltip('Sembunyikan password'), findsOneWidget);

    await tester.tap(find.byTooltip('Sembunyikan password'));
    await tester.pump();
    expect(_isObscured(tester), isTrue);
  });

  testWidgets('password dikirim apa adanya, tidak di-trim', (tester) async {
    final repository = FakeAuthRepository(loginError: const ServerFailure());
    await _pump(tester, repository);

    await _fill(tester, email: ' budi@mail.com ', password: '  rahasia 1 ');
    await tester.tap(_loginButton);
    await tester.pump();

    expect(repository.loginCalls.single.password, '  rahasia 1 ');
  });

  testWidgets('selama mengirim: tombol nonaktif dengan indikator, tap kedua '
      'tidak mengirim lagi', (tester) async {
    final repository = FakeAuthRepository(loginError: const ServerFailure())
      ..loginGate = Completer<void>();
    await _pump(tester, repository);

    await _fill(tester);
    await tester.tap(_loginButton);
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
    await tester.tap(button);
    await tester.pump();
    expect(repository.loginCalls, hasLength(1));

    repository.loginGate!.complete();
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(_loginButton).onPressed, isNotNull);
  });

  testWidgets('password salah → pesan, password dikosongkan, email tetap', (
    tester,
  ) async {
    await _pump(
      tester,
      FakeAuthRepository(loginError: const InvalidCredentials()),
    );

    await _fill(tester);
    await tester.tap(_loginButton);
    await tester.pumpAndSettle();

    expect(find.text('Email atau password salah'), findsOneWidget);
    expect(_textOf(tester, _passwordField), isEmpty);
    expect(_textOf(tester, _emailField), 'budi@mail.com');
  });

  testWidgets('pesan server per kolom tampil di bawah kolomnya dan hilang '
      'saat kolom itu diketik', (tester) async {
    await _pump(
      tester,
      FakeAuthRepository(
        loginError: ValidationFailed({
          'email': 'Pesan email dari server',
          'password': 'Pesan password dari server',
        }),
      ),
    );

    await _fill(tester);
    await tester.tap(_loginButton);
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: _emailField,
        matching: find.text('Pesan email dari server'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: _passwordField,
        matching: find.text('Pesan password dari server'),
      ),
      findsOneWidget,
    );

    await tester.enterText(_emailField, 'budi@mail.co');
    await tester.pump();
    expect(find.text('Pesan email dari server'), findsNothing);
    expect(find.text('Pesan password dari server'), findsOneWidget);
  });

  testWidgets('server mati → pesan, isian tidak hilang', (tester) async {
    await _pump(
      tester,
      FakeAuthRepository(loginError: const ServerUnreachable()),
    );

    await _fill(tester);
    await tester.tap(_loginButton);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Server tidak dapat dihubungi. Periksa koneksi lalu coba lagi.',
      ),
      findsOneWidget,
    );
    expect(_textOf(tester, _passwordField), 'rahasia123');
  });

  testWidgets('tombol Selesai di keyboard pada kolom password mengirim form', (
    tester,
  ) async {
    final repository = FakeAuthRepository(loginError: const ServerFailure());
    await _pump(tester, repository);

    await _fill(tester);
    await tester.showKeyboard(_passwordField);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(repository.loginCalls, hasLength(1));
  });

  testWidgets('tautan "Belum punya akun? Daftar" tampil (tugas B.2.6)', (
    tester,
  ) async {
    await _pump(tester, FakeAuthRepository());

    expect(find.text('Belum punya akun? Daftar'), findsOneWidget);
  });

  testWidgets('prefill dari layar Daftar: email terisi, pemberitahuan tampil '
      'dan hilang setelah percobaan masuk (tugas B.2.6)', (tester) async {
    await tester.pumpWidget(
      testProviderScope(
        authRepository: FakeAuthRepository(
          loginError: const InvalidCredentials(),
        ),
        child: const MaterialApp(
          home: LoginScreen(
            prefill: AuthPrefill(
              email: 'budi@mail.com',
              notice: 'Akun berhasil dibuat. Silakan masuk.',
            ),
          ),
        ),
      ),
    );

    expect(_textOf(tester, _emailField), 'budi@mail.com');
    expect(_textOf(tester, _passwordField), isEmpty);
    expect(find.text('Akun berhasil dibuat. Silakan masuk.'), findsOneWidget);

    await tester.enterText(_passwordField, 'salah1234');
    await tester.tap(_loginButton);
    await tester.pumpAndSettle();

    expect(find.text('Akun berhasil dibuat. Silakan masuk.'), findsNothing);
    expect(find.text('Email atau password salah'), findsOneWidget);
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

    testWidgets('/login membuka layar Masuk tanpa NavigationBar', (
      tester,
    ) async {
      final container = await pumpApp(tester, FakeAuthRepository());

      container.read(appRouterProvider).go(AppRoutes.login);
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    });

    testWidgets('dari alat debug Pengaturan: masuk berhasil → Dashboard, '
        'sesi tercatat', (tester) async {
      final container = await pumpApp(
        tester,
        FakeAuthRepository(loginResult: _session),
      );

      await tester.tap(find.text('Pengaturan'));
      await tester.pumpAndSettle();
      final tile = find.text('Layar Masuk (sementara)');
      await tester.scrollUntilVisible(tile, 200);
      expect(find.text('Belum masuk'), findsOneWidget);
      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);

      await _fill(tester);
      await tester.tap(_loginButton);
      await tester.pumpAndSettle();

      expect(find.byType(DashboardScreen), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
      expect(container.read(authSessionProvider).value, _session);
    });
  });
}
