import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/domain/models/auth_failure.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';
import 'package:subscription_tracker/ui/auth/view_models/auth_session_view_model.dart';
import 'package:subscription_tracker/ui/profile/view_models/change_email_view_model.dart';
import 'package:subscription_tracker/ui/profile/view_models/profile_form_state.dart';

import '../../fakes/fake_auth_repository.dart';
import '../../helpers/test_providers.dart';

// Tugas P.1.4: ChangeEmailViewModel (US-17 PR-3, PR-4, PR-9).
void main() {
  const session = AuthSession(
    accessToken: 'token-a',
    userId: 7,
    email: 'budi@mail.com',
  );

  late FakeAuthRepository repository;
  late ProviderContainer container;
  late ProviderSubscription<ProfileFormState> keepAlive;

  setUp(() async {
    repository = FakeAuthRepository(storedSession: session);
    container = createTestContainer(authRepository: repository);
    addTearDown(container.dispose);
    await container.read(authSessionProvider.future);
    keepAlive = container.listen(changeEmailViewModelProvider, (_, _) {});
  });

  ChangeEmailViewModel viewModel() =>
      container.read(changeEmailViewModelProvider.notifier);
  ProfileFormState state() => container.read(changeEmailViewModelProvider);
  AuthSession? current() => container.read(authSessionProvider).value;

  void fill({String email = 'baru@mail.com', String password = 'rahasia1'}) =>
      viewModel()
        ..emailChanged(email)
        ..currentPasswordChanged(password);

  test(
    'isi awal = email sekarang; Simpan nonaktif sampai email berubah',
    () async {
      expect(viewModel().initialEmail, 'budi@mail.com');
      expect(state().canSubmit, isFalse);

      viewModel().emailChanged('  BUDI@mail.com ');
      expect(state().canSubmit, isFalse, reason: 'sama setelah normalisasi');

      viewModel().emailChanged('baru@mail.com');
      expect(
        state().canSubmit,
        isTrue,
        reason: 'password saat ini kosong tidak menonaktifkan tombol (PR-3)',
      );
    },
  );

  test('berhasil → sesi berisi email baru, token sama, tanpa menahan '
      'sinkronisasi', () async {
    fill(email: ' Baru@Mail.com ');

    expect(await viewModel().submit(), ProfileSubmitResult.saved);

    expect(repository.changeEmailCalls.single, (
      email: ' Baru@Mail.com ',
      currentPassword: 'rahasia1',
    ));
    expect(current()?.email, 'baru@mail.com');
    expect(current()?.accessToken, 'token-a');
    expect(container.read(subscriptionSyncServiceProvider).isPaused, isFalse);
  });

  test('PR-3: password saat ini kosong → "wajib diisi" di bawah kolomnya, '
      'tanpa request', () async {
    fill(password: '');

    expect(await viewModel().submit(), ProfileSubmitResult.invalid);
    expect(
      state().errorFor(ProfileField.currentPassword),
      'Password saat ini wajib diisi',
    );
    expect(state().errorFor(ProfileField.email), isNull);
    expect(repository.changeEmailCalls, isEmpty);
  });

  test('validator email sama dengan layar Daftar', () async {
    fill(email: 'tanpa-at');
    expect(await viewModel().submit(), ProfileSubmitResult.invalid);
    expect(state().errorFor(ProfileField.email), 'Format email tidak valid');

    fill(email: '${'a' * 250}@b.co');
    expect(await viewModel().submit(), ProfileSubmitResult.invalid);
    expect(state().errorFor(ProfileField.email), 'Email maksimal 254 karakter');
    expect(repository.changeEmailCalls, isEmpty);
  });

  test('PR-3: password saat ini salah (400 errors.currentPassword) → di '
      'bawah kolomnya, email tidak berubah', () async {
    repository.changeEmailError = ValidationFailed({
      'currentPassword': 'Password saat ini salah',
    });
    fill();

    expect(await viewModel().submit(), ProfileSubmitResult.failed);
    expect(
      state().errorFor(ProfileField.currentPassword),
      'Password saat ini salah',
    );
    expect(state().formError, isNull);
    expect(current(), session);
  });

  test(
    'PR-4: EmailTaken → "Email sudah digunakan" di bawah kolom email',
    () async {
      repository.changeEmailError = const EmailTaken();
      fill();

      expect(await viewModel().submit(), ProfileSubmitResult.failed);
      expect(state().errorFor(ProfileField.email), 'Email sudah digunakan');
      expect(state().formError, isNull);
      expect(current(), session);

      viewModel().emailChanged('lain@mail.com');
      expect(state().errorFor(ProfileField.email), isNull);
    },
  );

  test(
    'ValidationFailed tanpa kolom yang dikenal → pesan di atas tombol',
    () async {
      repository.changeEmailError = ValidationFailed();
      fill();

      expect(await viewModel().submit(), ProfileSubmitResult.failed);
      expect(state().formError, 'Periksa kembali isian yang ditandai.');
    },
  );

  test('PR-9: server mati → pesan di atas tombol, isian tetap bisa dikirim '
      'ulang', () async {
    repository.changeEmailError = const ServerUnreachable();
    fill();

    expect(await viewModel().submit(), ProfileSubmitResult.failed);
    expect(
      state().formError,
      'Server tidak dapat dihubungi. Periksa koneksi lalu coba lagi.',
    );

    repository.changeEmailError = null;
    expect(await viewModel().submit(), ProfileSubmitResult.saved);
    expect(repository.changeEmailCalls, hasLength(2));
  });

  test('kirim kedua selama mengirim diabaikan; layar ditutup → email tetap '
      'tercatat', () async {
    repository.changeEmailGate = Completer<void>();
    fill();
    final first = viewModel().submit();
    expect(await viewModel().submit(), ProfileSubmitResult.ignored);

    keepAlive.close();
    await pumpEventQueue();
    repository.changeEmailGate!.complete();

    expect(await first, ProfileSubmitResult.saved);
    expect(repository.changeEmailCalls, hasLength(1));
    expect(current()?.email, 'baru@mail.com');
  });
}
