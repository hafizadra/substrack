import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/services/subscription_sync_service.dart';
import 'package:subscription_tracker/domain/models/auth_failure.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';
import 'package:subscription_tracker/ui/auth/view_models/auth_session_view_model.dart';
import 'package:subscription_tracker/ui/profile/view_models/change_password_view_model.dart';
import 'package:subscription_tracker/ui/profile/view_models/profile_form_state.dart';

import '../../fakes/fake_auth_repository.dart';
import '../../helpers/test_providers.dart';

// Tugas P.1.4: ChangePasswordViewModel (US-17 PR-3, PR-6, PR-8, PR-9,
// keputusan K2, K6). Balapan dengan sinkronisasi sungguhan (R6) ada di
// change_password_sync_pause_test.dart.
void main() {
  const session = AuthSession(
    accessToken: 'token-lama',
    userId: 7,
    email: 'budi@mail.com',
  );
  const renewed = AuthSession(
    accessToken: 'token-baru',
    userId: 7,
    email: 'budi@mail.com',
  );

  late FakeAuthRepository repository;
  late ProviderContainer container;
  late ProviderSubscription<ProfileFormState> keepAlive;

  setUp(() async {
    repository = FakeAuthRepository(storedSession: session)
      ..changePasswordResult = renewed;
    container = createTestContainer(authRepository: repository);
    addTearDown(container.dispose);
    await container.read(authSessionProvider.future);
    keepAlive = container.listen(changePasswordViewModelProvider, (_, _) {});
  });

  ChangePasswordViewModel viewModel() =>
      container.read(changePasswordViewModelProvider.notifier);
  ProfileFormState state() => container.read(changePasswordViewModelProvider);
  AuthSession? current() => container.read(authSessionProvider).value;
  SubscriptionSyncService sync() =>
      container.read(subscriptionSyncServiceProvider);

  void fill({String current = 'lama1234', String next = 'baru12345'}) =>
      viewModel()
        ..currentPasswordChanged(current)
        ..newPasswordChanged(next);

  test('Simpan aktif begitu password baru terisi', () {
    expect(state().canSubmit, isFalse);
    viewModel().currentPasswordChanged('lama1234');
    expect(state().canSubmit, isFalse);
    viewModel().newPasswordChanged('b');
    expect(state().canSubmit, isTrue);
  });

  test('PR-8: berhasil → token baru jadi sesi, tanpa pemberitahuan sesi '
      'berakhir, tahanan sinkronisasi dilepas', () async {
    fill();

    expect(await viewModel().submit(), ProfileSubmitResult.saved);

    expect(repository.changePasswordCalls.single, (
      currentPassword: 'lama1234',
      newPassword: 'baru12345',
    ));
    expect(current(), renewed);
    expect(container.read(sessionNoticeProvider), isNull);
    expect(sync().isPaused, isFalse);
  });

  test('sinkronisasi ditahan selama request berjalan', () async {
    repository.changePasswordGate = Completer<void>();
    fill();
    final pending = viewModel().submit();
    await pumpEventQueue();

    expect(sync().isPaused, isTrue);
    expect(state().isSubmitting, isTrue);
    expect(await viewModel().submit(), ProfileSubmitResult.ignored);

    repository.changePasswordGate!.complete();
    expect(await pending, ProfileSubmitResult.saved);
    expect(sync().isPaused, isFalse);
    expect(repository.changePasswordCalls, hasLength(1));
  });

  test('PR-3: password saat ini kosong → di bawah kolomnya, tanpa request '
      'dan tanpa menahan sinkronisasi', () async {
    fill(current: '');

    expect(await viewModel().submit(), ProfileSubmitResult.invalid);
    expect(
      state().errorFor(ProfileField.currentPassword),
      'Password saat ini wajib diisi',
    );
    expect(repository.changePasswordCalls, isEmpty);
    expect(sync().isPaused, isFalse);
  });

  test(
    'PR-6: validator password baru sama persis dengan layar Daftar',
    () async {
      const sizeMessage = 'Password minimal 8 dan maksimal 64 karakter';
      for (final (input, message) in [
        ('1234567', sizeMessage),
        ('a' * 65, sizeMessage),
        (
          '😀' * 19,
          'Password terlalu panjang. Kurangi huruf khusus atau emoji.',
        ),
        ('        ', 'Password wajib diisi'),
      ]) {
        fill(next: input);
        expect(
          await viewModel().submit(),
          ProfileSubmitResult.invalid,
          reason: input,
        );
        expect(
          state().errorFor(ProfileField.newPassword),
          message,
          reason: input,
        );
      }
      // Batas yang diterima: 8 dan 64 karakter.
      fill(next: '12345678');
      expect(await viewModel().submit(), ProfileSubmitResult.saved);
      expect(repository.changePasswordCalls, hasLength(1));
    },
  );

  test('PR-3: password saat ini salah → di bawah kolomnya, sesi tetap, '
      'tahanan dilepas', () async {
    repository.changePasswordError = ValidationFailed({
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
    expect(sync().isPaused, isFalse);
  });

  test('PR-6: sama dengan password lama (errors.newPassword dari server) → '
      'di bawah kolom password baru', () async {
    repository.changePasswordError = ValidationFailed({
      'newPassword': 'Password baru harus berbeda dari password saat ini',
    });
    fill(next: 'lama1234');

    expect(await viewModel().submit(), ProfileSubmitResult.failed);
    expect(
      state().errorFor(ProfileField.newPassword),
      'Password baru harus berbeda dari password saat ini',
    );
  });

  test('PR-9 + K2: server tidak dapat dihubungi → pesan server mati dan '
      '"Tidak dapat memastikan…"', () async {
    repository.changePasswordError = const ServerUnreachable();
    fill();

    expect(await viewModel().submit(), ProfileSubmitResult.failed);
    expect(
      state().formError,
      'Server tidak dapat dihubungi. Periksa koneksi lalu coba lagi. '
      'Tidak dapat memastikan password sudah diganti. Bila diminta masuk '
      'lagi, gunakan password baru.',
    );
    expect(state().canSubmit, isTrue);
    expect(current(), session);
    expect(sync().isPaused, isFalse);
  });

  test('K2: sesi baru gagal disimpan (UnexpectedFailure) → juga diberi '
      '"Tidak dapat memastikan…"', () async {
    repository.changePasswordError = const UnexpectedFailure('simpan gagal');
    fill();

    expect(await viewModel().submit(), ProfileSubmitResult.failed);
    expect(state().formError, endsWith(passwordUncertainMessage));
    expect(state().formError, startsWith('Terjadi kesalahan tak terduga.'));
  });

  test('5xx → pesan server biasa, tanpa kalimat ragu', () async {
    repository.changePasswordError = const ServerFailure();
    fill();

    expect(await viewModel().submit(), ProfileSubmitResult.failed);
    expect(state().formError, 'Terjadi kesalahan di server. Coba lagi nanti.');
  });

  test('401 → tanpa pesan di form, tahanan dilepas', () async {
    repository.changePasswordError = const SessionExpired();
    fill();

    expect(await viewModel().submit(), ProfileSubmitResult.failed);
    expect(state().formError, isNull);
    expect(state().fieldErrors, isEmpty);
    expect(sync().isPaused, isFalse);
  });

  test('layar ditutup selama request → token baru tetap tercatat dan '
      'tahanan dilepas', () async {
    repository.changePasswordGate = Completer<void>();
    fill();
    final pending = viewModel().submit();
    await pumpEventQueue();

    keepAlive.close();
    await pumpEventQueue();
    repository.changePasswordGate!.complete();

    expect(await pending, ProfileSubmitResult.saved);
    expect(current(), renewed);
    expect(sync().isPaused, isFalse);
  });
}
