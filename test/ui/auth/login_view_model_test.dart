import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/domain/models/auth_failure.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';
import 'package:subscription_tracker/ui/auth/view_models/auth_session_view_model.dart';
import 'package:subscription_tracker/ui/auth/view_models/login_view_model.dart';

import '../../fakes/fake_auth_repository.dart';
import '../../helpers/test_providers.dart';

// US-01 (masuk), tugas B.2.5.
void main() {
  const session = AuthSession(
    accessToken: 'token-rahasia',
    userId: 7,
    email: 'budi@mail.com',
  );

  late FakeAuthRepository repository;
  late ProviderContainer container;

  setUp(() {
    repository = FakeAuthRepository(loginResult: session);
    container = createTestContainer(authRepository: repository);
    // Autodispose: ViewModel tetap hidup selama test mendengarkannya.
    final subscription = container.listen(loginViewModelProvider, (_, _) {});
    addTearDown(subscription.close);
  });

  tearDown(() => container.dispose());

  LoginState state() => container.read(loginViewModelProvider);
  LoginViewModel viewModel() => container.read(loginViewModelProvider.notifier);
  Future<bool> submit({String password = 'rahasia123'}) =>
      viewModel().submit(email: 'budi@mail.com', password: password);

  test('awal: tidak mengirim, tanpa pesan', () {
    expect(state().isSubmitting, isFalse);
    expect(state().failure, isNull);
    expect(state().bannerMessage, isNull);
    expect(state().fieldErrors, isEmpty);
  });

  test('berhasil → true, sesi tercatat di AuthSessionNotifier', () async {
    expect(await submit(), isTrue);

    expect(container.read(authSessionProvider).value, session);
    expect(state().isSubmitting, isFalse);
    expect(state().bannerMessage, isNull);
  });

  test('password diteruskan apa adanya, tidak di-trim', () async {
    await viewModel().submit(
      email: ' budi@mail.com ',
      password: '  rahasia 1 ',
    );

    // Email di-trim oleh repository (diuji di remote_auth_repository_test).
    expect(repository.loginCalls.single, (
      email: ' budi@mail.com ',
      password: '  rahasia 1 ',
    ));
  });

  test('password salah → pesan di atas tombol, sesi tetap kosong', () async {
    repository.loginError = const InvalidCredentials();

    expect(await submit(), isFalse);

    expect(state().failure, const InvalidCredentials());
    expect(state().bannerMessage, 'Email atau password salah');
    expect(state().fieldErrors, isEmpty);
    expect(container.read(authSessionProvider).value, isNull);
  });

  test('400 dengan pesan per kolom → di bawah kolomnya, tanpa pesan di atas '
      'tombol', () async {
    repository.loginError = ValidationFailed({
      'email': 'Email wajib diisi',
      'password': 'Password wajib diisi',
    });

    await submit();

    expect(state().errorFor(LoginField.email), 'Email wajib diisi');
    expect(state().errorFor(LoginField.password), 'Password wajib diisi');
    expect(state().bannerMessage, isNull);
  });

  test('400 tanpa kolom yang dikenal → pesan umum di atas tombol', () async {
    repository.loginError = ValidationFailed({'lain': 'Teks server'});

    await submit();

    expect(state().bannerMessage, 'Periksa kembali isian yang ditandai.');
  });

  final cases = <AuthFailure, String>{
    const ServerUnreachable():
        'Server tidak dapat dihubungi. Periksa koneksi lalu coba lagi.',
    const ServerFailure(): 'Terjadi kesalahan di server. Coba lagi nanti.',
    const UnexpectedFailure('debug'):
        'Terjadi kesalahan tak terduga. Coba lagi.',
    // Seharusnya tidak muncul saat login; tetap ditampilkan tanpa crash.
    const EmailTaken(): 'Email sudah digunakan',
  };
  for (final MapEntry(key: failure, value: message) in cases.entries) {
    test('${failure.runtimeType} → "$message" (teks aplikasi)', () async {
      repository.loginError = failure;

      await submit();

      expect(state().bannerMessage, message);
    });
  }

  test('SessionExpired saat login tidak mengubah sesi yang ada', () async {
    repository.storedSession = session;
    await container.read(authSessionProvider.future);
    repository.loginError = const SessionExpired();

    await submit();

    expect(
      state().bannerMessage,
      'Sesi tidak valid atau sudah berakhir. Silakan masuk kembali.',
    );
    expect(container.read(authSessionProvider).value, session);
  });

  test('isSubmitting true selama request berjalan', () async {
    repository.loginGate = Completer<void>();

    final pending = submit();
    expect(state().isSubmitting, isTrue);

    repository.loginGate!.complete();
    await pending;
    expect(state().isSubmitting, isFalse);
  });

  test('kirim kedua saat masih berjalan diabaikan (satu request)', () async {
    repository.loginGate = Completer<void>();

    final first = submit();
    final second = await submit();
    repository.loginGate!.complete();

    expect(second, isFalse);
    expect(await first, isTrue);
    expect(repository.loginCalls, hasLength(1));
  });

  test('kirim ulang menghapus pesan lama', () async {
    repository.loginError = const InvalidCredentials();
    await submit();
    repository
      ..loginError = null
      ..loginGate = Completer<void>();

    final pending = submit();
    expect(state().failure, isNull);
    expect(state().bannerMessage, isNull);

    repository.loginGate!.complete();
    await pending;
  });

  test('clearFieldError hanya menghapus kolom itu', () async {
    repository.loginError = ValidationFailed({
      'email': 'Format email tidak valid',
      'password': 'Password wajib diisi',
    });
    await submit();

    viewModel().clearFieldError(LoginField.email);

    expect(state().errorFor(LoginField.email), isNull);
    expect(state().errorFor(LoginField.password), 'Password wajib diisi');
  });

  test(
    'layar ditutup selama request: tidak crash, sesi tetap tercatat',
    () async {
      final local = FakeAuthRepository(loginResult: session)
        ..loginGate = Completer<void>();
      final other = createTestContainer(authRepository: local);
      addTearDown(other.dispose);
      // Sesi didengarkan seperti oleh layar lain (keepAlive).
      final sessionSub = other.listen(authSessionProvider, (_, _) {});
      addTearDown(sessionSub.close);
      final loginSub = other.listen(loginViewModelProvider, (_, _) {});

      final pending = other
          .read(loginViewModelProvider.notifier)
          .submit(email: 'budi@mail.com', password: 'rahasia123');
      loginSub.close();
      await pumpEventQueue();
      local.loginGate!.complete();

      expect(await pending, isTrue);
      expect(other.read(authSessionProvider).value, session);
    },
  );
}
