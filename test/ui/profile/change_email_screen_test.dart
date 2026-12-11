import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/domain/models/auth_failure.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';
import 'package:subscription_tracker/routing/app_router.dart';

import '../../fakes/fake_auth_repository.dart';
import 'profile_test_app.dart';

// Tugas P.1.4: layar ganti email (US-17 PR-3, PR-4, PR-9), Android dan iOS.
void main() {
  const platforms = TargetPlatformVariant({
    TargetPlatform.android,
    TargetPlatform.iOS,
  });
  const session = AuthSession(
    accessToken: 'token-a',
    userId: 7,
    email: 'budi@mail.com',
  );

  late FakeAuthRepository repository;

  setUp(() => repository = FakeAuthRepository(storedSession: session));

  Future<void> fill(WidgetTester tester, {String password = 'rahasia1'}) async {
    await enterField(tester, 'emailField', 'baru@mail.com');
    await enterField(tester, 'currentPasswordField', password);
  }

  testWidgets('dua kolom: email baru berisi email sekarang, password saat '
      'ini dengan tombol mata', (tester) async {
    await pumpProfile(tester, repository, route: AppRoutes.profileEmail);

    expect(find.text('Email baru'), findsOneWidget);
    expect(find.text('budi@mail.com'), findsOneWidget);
    expect(find.text('Password saat ini'), findsOneWidget);
    expect(find.byTooltip('Tampilkan password'), findsOneWidget);
  }, variant: platforms);

  testWidgets('berhasil → Profil, SnackBar "Email diganti.", email baru '
      'tampil', (tester) async {
    await pumpProfile(tester, repository, route: AppRoutes.profileEmail);

    await fill(tester);
    await tapSave(tester);
    await tester.pumpAndSettle();

    expect(find.text('Email diganti.'), findsOneWidget);
    expect(find.text('baru@mail.com'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
  }, variant: platforms);

  testWidgets('PR-3: password saat ini kosong → "wajib diisi" di bawah '
      'kolomnya', (tester) async {
    await pumpProfile(tester, repository, route: AppRoutes.profileEmail);

    await fill(tester, password: '');
    await tapSave(tester);

    expect(find.text('Password saat ini wajib diisi'), findsOneWidget);
    expect(repository.changeEmailCalls, isEmpty);
  }, variant: platforms);

  testWidgets('PR-3: password saat ini salah → di bawah kolomnya', (
    tester,
  ) async {
    repository.changeEmailError = ValidationFailed({
      'currentPassword': 'Password saat ini salah',
    });
    await pumpProfile(tester, repository, route: AppRoutes.profileEmail);

    await fill(tester);
    await tapSave(tester);

    expect(find.text('Password saat ini salah'), findsOneWidget);
    expect(find.text('Profil'), findsNothing);
  }, variant: platforms);

  testWidgets('PR-4: email sudah dipakai → "Email sudah digunakan", isian '
      'tetap', (tester) async {
    repository.changeEmailError = const EmailTaken();
    await pumpProfile(tester, repository, route: AppRoutes.profileEmail);

    await fill(tester);
    await tapSave(tester);

    expect(find.text('Email sudah digunakan'), findsOneWidget);
    expect(find.text('baru@mail.com'), findsOneWidget);
  }, variant: platforms);

  // Tugas P.1.6 (celah C6): padanan widget untuk test PR-9 di ViewModel.
  testWidgets('PR-9: server mati → pesan di atas tombol, kedua isian tetap, '
      'bisa dikirim lagi', (tester) async {
    repository.changeEmailError = const ServerUnreachable();
    await pumpProfile(tester, repository, route: AppRoutes.profileEmail);

    await fill(tester);
    await tapSave(tester);

    final message = find.text(
      'Server tidak dapat dihubungi. Periksa koneksi lalu coba lagi.',
    );
    expect(message, findsOneWidget);
    expect(
      tester.getBottomLeft(message).dy,
      lessThan(tester.getTopLeft(find.text('Simpan')).dy),
    );
    expect(find.text('baru@mail.com'), findsOneWidget);
    expect(find.text('rahasia1'), findsOneWidget);
    expect(find.text('Profil'), findsNothing);
    expect(repository.changeEmailCalls, hasLength(1));

    // Server menyala lagi: isian yang sama terkirim tanpa diketik ulang.
    repository.changeEmailError = null;
    await tapSave(tester);
    await tester.pumpAndSettle();

    expect(repository.changeEmailCalls, hasLength(2));
    expect(find.text('Email diganti.'), findsOneWidget);
  }, variant: platforms);
}
