import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/domain/models/auth_failure.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';
import 'package:subscription_tracker/ui/auth/view_models/auth_session_view_model.dart';
import 'package:subscription_tracker/ui/auth/view_models/register_view_model.dart';

import '../../fakes/fake_auth_repository.dart';
import '../../helpers/test_providers.dart';

// US-01 (daftar), tugas B.2.6.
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
    final subscription = container.listen(registerViewModelProvider, (_, _) {});
    addTearDown(subscription.close);
  });

  tearDown(() => container.dispose());

  RegisterState state() => container.read(registerViewModelProvider);
  RegisterViewModel viewModel() =>
      container.read(registerViewModelProvider.notifier);
  Future<RegisterResult> submit() =>
      viewModel().submit(email: 'budi@mail.com', password: 'rahasia123');

  test('awal: tidak mengirim, tanpa pesan', () {
    expect(state().isSubmitting, isFalse);
    expect(state().failure, isNull);
    expect(state().bannerMessage, isNull);
    expect(state().fieldErrors, isEmpty);
  });

  test('berhasil → daftar lalu login otomatis dengan data yang sama, '
      'sesi tercatat', () async {
    expect(await submit(), RegisterResult.signedIn);

    const call = (email: 'budi@mail.com', password: 'rahasia123');
    expect(repository.registerCalls, [call]);
    expect(repository.loginCalls, [call]);
    expect(container.read(authSessionProvider).value, session);
    expect(state().isSubmitting, isFalse);
    expect(state().bannerMessage, isNull);
  });

  test('password diteruskan apa adanya, tidak di-trim', () async {
    await viewModel().submit(email: ' budi@mail.com ', password: ' rahasia 1 ');

    // Email di-trim oleh repository (diuji di remote_auth_repository_test).
    const call = (email: ' budi@mail.com ', password: ' rahasia 1 ');
    expect(repository.registerCalls.single, call);
    expect(repository.loginCalls.single, call);
  });

  test('email sudah dipakai → "Email sudah digunakan" di kolom email, '
      'tanpa pesan di atas tombol, tidak login', () async {
    repository.registerError = const EmailTaken();

    expect(await submit(), RegisterResult.failed);

    expect(state().errorFor(RegisterField.email), 'Email sudah digunakan');
    expect(state().errorFor(RegisterField.password), isNull);
    expect(state().bannerMessage, isNull);
    expect(repository.loginCalls, isEmpty);
    expect(container.read(authSessionProvider).value, isNull);
  });

  test('mengetik di kolom email menghapus "Email sudah digunakan"', () async {
    repository.registerError = const EmailTaken();
    await submit();

    viewModel().clearFieldError(RegisterField.email);

    expect(state().errorFor(RegisterField.email), isNull);
  });

  test('400 dengan pesan per kolom → di bawah kolomnya', () async {
    repository.registerError = ValidationFailed({
      'email': 'Format email tidak valid',
      'password': 'Password terlalu panjang. Kurangi huruf khusus atau emoji.',
    });

    await submit();

    expect(state().errorFor(RegisterField.email), 'Format email tidak valid');
    expect(
      state().errorFor(RegisterField.password),
      'Password terlalu panjang. Kurangi huruf khusus atau emoji.',
    );
    expect(state().bannerMessage, isNull);
    expect(repository.loginCalls, isEmpty);
  });

  test('400 tanpa kolom yang dikenal → pesan umum di atas tombol', () async {
    repository.registerError = ValidationFailed({'lain': 'Teks server'});

    await submit();

    expect(state().bannerMessage, 'Periksa kembali isian yang ditandai.');
  });

  final cases = <AuthFailure, String>{
    const ServerUnreachable():
        'Server tidak dapat dihubungi. Periksa koneksi lalu coba lagi.',
    const ServerFailure(): 'Terjadi kesalahan di server. Coba lagi nanti.',
    const UnexpectedFailure('debug'):
        'Terjadi kesalahan tak terduga. Coba lagi.',
  };
  for (final MapEntry(key: failure, value: message) in cases.entries) {
    test('daftar gagal ${failure.runtimeType} → "$message" di atas tombol, '
        'tidak login', () async {
      repository.registerError = failure;

      expect(await submit(), RegisterResult.failed);

      expect(state().bannerMessage, message);
      expect(state().fieldErrors, isEmpty);
      expect(repository.loginCalls, isEmpty);
    });
  }

  for (final failure in [
    const ServerUnreachable(),
    const InvalidCredentials(),
    const UnexpectedFailure('simpan gagal'),
  ]) {
    test('daftar berhasil, login otomatis gagal (${failure.runtimeType}) → '
        'accountCreated, tanpa pesan, daftar tidak diulang', () async {
      repository.loginError = failure;

      expect(await submit(), RegisterResult.accountCreated);

      expect(repository.registerCalls, hasLength(1));
      expect(state().isSubmitting, isFalse);
      expect(state().failure, isNull);
      expect(container.read(authSessionProvider).value, isNull);
    });
  }

  test('isSubmitting true selama daftar dan login otomatis', () async {
    repository
      ..registerGate = Completer<void>()
      ..loginGate = Completer<void>();

    final pending = submit();
    expect(state().isSubmitting, isTrue);

    repository.registerGate!.complete();
    await pumpEventQueue();
    expect(repository.loginCalls, hasLength(1));
    expect(state().isSubmitting, isTrue);

    repository.loginGate!.complete();
    await pending;
    expect(state().isSubmitting, isFalse);
  });

  test('kirim kedua saat masih berjalan diabaikan (satu request)', () async {
    repository.registerGate = Completer<void>();

    final first = submit();
    final second = await submit();
    repository.registerGate!.complete();

    expect(second, RegisterResult.ignored);
    expect(await first, RegisterResult.signedIn);
    expect(repository.registerCalls, hasLength(1));
  });

  test('kirim ulang menghapus pesan lama', () async {
    repository.registerError = const EmailTaken();
    await submit();
    repository
      ..registerError = null
      ..registerGate = Completer<void>();

    final pending = submit();
    expect(state().failure, isNull);
    expect(state().fieldErrors, isEmpty);

    repository.registerGate!.complete();
    await pending;
  });

  test('layar ditutup selama daftar: login otomatis tetap berjalan, '
      'sesi tercatat', () async {
    final local = FakeAuthRepository(loginResult: session)
      ..registerGate = Completer<void>();
    final other = createTestContainer(authRepository: local);
    addTearDown(other.dispose);
    // Sesi didengarkan seperti oleh layar lain (keepAlive).
    final sessionSub = other.listen(authSessionProvider, (_, _) {});
    addTearDown(sessionSub.close);
    final registerSub = other.listen(registerViewModelProvider, (_, _) {});

    final pending = other
        .read(registerViewModelProvider.notifier)
        .submit(email: 'budi@mail.com', password: 'rahasia123');
    registerSub.close();
    await pumpEventQueue();
    local.registerGate!.complete();

    expect(await pending, RegisterResult.signedIn);
    expect(other.read(authSessionProvider).value, session);
  });
}
