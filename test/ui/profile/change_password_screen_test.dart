import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/domain/models/auth_failure.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';
import 'package:subscription_tracker/routing/app_router.dart';

import '../../fakes/fake_auth_repository.dart';
import 'profile_test_app.dart';

// Tugas P.1.4: layar ganti password (US-17 PR-3, PR-6, PR-8, PR-9, K2, K6),
// Android dan iOS.
void main() {
  const platforms = TargetPlatformVariant({
    TargetPlatform.android,
    TargetPlatform.iOS,
  });
  const session = AuthSession(
    accessToken: 'token-lama',
    userId: 7,
    email: 'budi@mail.com',
  );

  late FakeAuthRepository repository;

  setUp(() {
    repository = FakeAuthRepository(storedSession: session)
      ..changePasswordResult = session.copyWith(accessToken: 'token-baru');
  });

  bool obscured(WidgetTester tester, String key) => tester
      .widget<EditableText>(
        find.descendant(
          of: find.byKey(Key(key)),
          matching: find.byType(EditableText),
        ),
      )
      .obscureText;

  Future<void> fill(WidgetTester tester, {String next = 'baru12345'}) async {
    await enterField(tester, 'currentPasswordField', 'lama1234');
    await enterField(tester, 'newPasswordField', next);
  }

  testWidgets('K6: dua kolom saja, tanpa "Ulangi password"; keduanya '
      'tersembunyi dengan tombol mata', (tester) async {
    await pumpProfile(tester, repository, route: AppRoutes.profilePassword);

    expect(find.text('Password saat ini'), findsOneWidget);
    expect(find.text('Password baru'), findsOneWidget);
    expect(find.textContaining('Ulangi'), findsNothing);
    expect(find.byTooltip('Tampilkan password'), findsNWidgets(2));
    expect(obscured(tester, 'currentPasswordField'), isTrue);
    expect(obscured(tester, 'newPasswordField'), isTrue);
  }, variant: platforms);

  testWidgets('K6: tombol mata di kolom password baru menampilkan isinya', (
    tester,
  ) async {
    await pumpProfile(tester, repository, route: AppRoutes.profilePassword);

    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('newPasswordField')),
        matching: find.byTooltip('Tampilkan password'),
      ),
    );
    await tester.pump();

    expect(obscured(tester, 'newPasswordField'), isFalse);
    expect(obscured(tester, 'currentPasswordField'), isTrue);
    expect(find.byTooltip('Sembunyikan password'), findsOneWidget);
  }, variant: platforms);

  testWidgets('PR-8: berhasil → Profil dengan SnackBar "Password diganti. '
      'Perangkat lain perlu masuk lagi."', (tester) async {
    await pumpProfile(tester, repository, route: AppRoutes.profilePassword);

    await fill(tester);
    await tapSave(tester);
    await tester.pumpAndSettle();

    expect(repository.changePasswordCalls.single, (
      currentPassword: 'lama1234',
      newPassword: 'baru12345',
    ));
    expect(
      find.text('Password diganti. Perangkat lain perlu masuk lagi.'),
      findsOneWidget,
    );
    expect(find.text('Profil'), findsOneWidget);
  }, variant: platforms);

  testWidgets('PR-6: password baru 7 karakter → pesan di bawah kolom '
      'password baru, tanpa request', (tester) async {
    await pumpProfile(tester, repository, route: AppRoutes.profilePassword);

    await fill(tester, next: '1234567');
    await tapSave(tester);

    expect(
      find.text('Password minimal 8 dan maksimal 64 karakter'),
      findsOneWidget,
    );
    expect(repository.changePasswordCalls, isEmpty);
  }, variant: platforms);

  testWidgets('PR-3: password saat ini salah → di bawah kolomnya', (
    tester,
  ) async {
    repository.changePasswordError = ValidationFailed({
      'currentPassword': 'Password saat ini salah',
    });
    await pumpProfile(tester, repository, route: AppRoutes.profilePassword);

    await fill(tester);
    await tapSave(tester);

    expect(find.text('Password saat ini salah'), findsOneWidget);
  }, variant: platforms);

  testWidgets('PR-9 + K2: server tidak dapat dihubungi → pesan lengkap di '
      'atas tombol, tetap di layar', (tester) async {
    repository.changePasswordError = const ServerUnreachable();
    await pumpProfile(tester, repository, route: AppRoutes.profilePassword);

    await fill(tester);
    await tapSave(tester);

    expect(
      find.text(
        'Server tidak dapat dihubungi. Periksa koneksi lalu coba lagi. '
        'Tidak dapat memastikan password sudah diganti. Bila diminta masuk '
        'lagi, gunakan password baru.',
      ),
      findsOneWidget,
    );
    expect(find.text('Password baru'), findsOneWidget);
  }, variant: platforms);
}
