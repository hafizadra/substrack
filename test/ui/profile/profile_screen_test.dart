import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';

import '../../fakes/fake_auth_repository.dart';
import 'profile_test_app.dart';

// Tugas P.1.4: layar Profil (US-17 PR-1), Android dan iOS.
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

  testWidgets('PR-1: nama belum diisi → "Belum diisi", email, baris Ubah '
      'password', (tester) async {
    await pumpProfile(tester, FakeAuthRepository(storedSession: session));

    expect(find.text('Profil'), findsOneWidget);
    expect(find.text('Nama'), findsOneWidget);
    expect(find.text('Belum diisi'), findsOneWidget);
    expect(find.text('budi@mail.com'), findsOneWidget);
    expect(find.text('Ubah password'), findsOneWidget);
  }, variant: platforms);

  testWidgets('PR-1: nama terisi → nama tampil', (tester) async {
    await pumpProfile(
      tester,
      FakeAuthRepository(
        storedSession: session.copyWith(displayName: () => 'Budi Santoso'),
      ),
    );

    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('Belum diisi'), findsNothing);
  }, variant: platforms);

  testWidgets('tiap baris membuka layar ubahnya; kembali ke Profil tanpa '
      'SnackBar', (tester) async {
    await pumpProfile(tester, FakeAuthRepository(storedSession: session));

    for (final (row, title) in [
      ('Nama', 'Nama tampilan'),
      ('Email', 'Ganti email'),
      ('Ubah password', 'Ganti password'),
    ]) {
      await tester.tap(find.text(row));
      await tester.pumpAndSettle();
      expect(find.text(title), findsWidgets, reason: row);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Profil'), findsOneWidget, reason: row);
      expect(find.byType(SnackBar), findsNothing, reason: row);
    }
  }, variant: platforms);
}
