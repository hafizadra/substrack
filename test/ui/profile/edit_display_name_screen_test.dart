import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/domain/models/auth_failure.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';
import 'package:subscription_tracker/routing/app_router.dart';

import '../../fakes/fake_auth_repository.dart';
import 'profile_test_app.dart';

// Tugas P.1.4: layar ubah nama tampilan (US-17 PR-2, PR-9), Android dan iOS.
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

  testWidgets('Simpan nonaktif sebelum ada perubahan', (tester) async {
    await pumpProfile(tester, repository, route: AppRoutes.profileName);

    await tapSave(tester);

    expect(repository.updateDisplayNameCalls, isEmpty);
    expect(find.text('Nama tampilan'), findsWidgets);
  }, variant: platforms);

  testWidgets('PR-2: simpan → kembali ke Profil, SnackBar "Nama disimpan.", '
      'baris Nama berisi nama baru', (tester) async {
    await pumpProfile(tester, repository, route: AppRoutes.profileName);

    await enterField(tester, 'displayNameField', '  Budi Santoso ');
    await tapSave(tester);
    await tester.pumpAndSettle();

    expect(repository.updateDisplayNameCalls, ['Budi Santoso']);
    expect(find.text('Profil'), findsOneWidget);
    expect(find.text('Nama disimpan.'), findsOneWidget);
    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('Belum diisi'), findsNothing);
  }, variant: platforms);

  testWidgets('PR-2: 51 karakter → pesan di bawah kolom, tetap di layar', (
    tester,
  ) async {
    await pumpProfile(tester, repository, route: AppRoutes.profileName);

    await enterField(tester, 'displayNameField', 'a' * 51);
    await tapSave(tester);

    expect(find.text('Nama maksimal 50 karakter'), findsOneWidget);
    expect(repository.updateDisplayNameCalls, isEmpty);

    await enterField(tester, 'displayNameField', 'a' * 50);
    // Pesan error memudar lewat animasi InputDecorator.
    await tester.pumpAndSettle();
    expect(find.text('Nama maksimal 50 karakter'), findsNothing);
  }, variant: platforms);

  testWidgets('PR-9: server mati → pesan di atas tombol, isian tetap', (
    tester,
  ) async {
    repository.updateDisplayNameError = const ServerUnreachable();
    await pumpProfile(tester, repository, route: AppRoutes.profileName);

    await enterField(tester, 'displayNameField', 'Budi');
    await tapSave(tester);

    expect(
      find.text(
        'Server tidak dapat dihubungi. Periksa koneksi lalu coba lagi.',
      ),
      findsOneWidget,
    );
    expect(find.text('Budi'), findsOneWidget);
    expect(find.text('Profil'), findsNothing);
  }, variant: platforms);

  testWidgets('selama mengirim: indikator tampil, ketukan kedua tidak '
      'mengirim lagi', (tester) async {
    repository.updateDisplayNameGate = Completer<void>();
    await pumpProfile(tester, repository, route: AppRoutes.profileName);

    await enterField(tester, 'displayNameField', 'Budi');
    await tester.tap(find.text('Simpan'));
    await tester.pump();

    expect(find.text('Simpan'), findsNothing);
    expect(
      // `.adaptive` = CircularProgressIndicator yang di iOS menggambar
      // indikator Cupertino.
      find.byWidgetPredicate((w) => w is CircularProgressIndicator),
      findsOneWidget,
    );
    expect(repository.updateDisplayNameCalls, hasLength(1));

    repository.updateDisplayNameGate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Nama disimpan.'), findsOneWidget);
  }, variant: platforms);

  testWidgets('MTS-06: SnackBar yang sedang tampil tidak ditimpa; pesan '
      'berhasil antre di belakangnya', (tester) async {
    await pumpProfile(tester, repository, route: AppRoutes.profileName);
    ScaffoldMessenger.of(tester.element(find.text('Simpan'))).showSnackBar(
      const SnackBar(content: Text('Netflix diperbarui dari perangkat lain.')),
    );
    await tester.pump();

    await enterField(tester, 'displayNameField', 'Budi');
    await tapSave(tester);
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      find.text('Netflix diperbarui dari perangkat lain.'),
      findsOneWidget,
    );
    expect(find.text('Nama disimpan.'), findsNothing);

    // Setelah SnackBar pertama selesai (4 detik), pesan berhasil tampil.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Nama disimpan.'), findsOneWidget);
  }, variant: platforms);
}
