import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/domain/models/auth_failure.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';
import 'package:subscription_tracker/ui/auth/view_models/auth_session_view_model.dart';
import 'package:subscription_tracker/ui/profile/view_models/edit_display_name_view_model.dart';
import 'package:subscription_tracker/ui/profile/view_models/profile_form_state.dart';

import '../../fakes/fake_auth_repository.dart';
import '../../helpers/test_providers.dart';

// Tugas P.1.4: EditDisplayNameViewModel (US-17 PR-2, PR-9).
void main() {
  const session = AuthSession(
    accessToken: 'token-a',
    userId: 7,
    email: 'budi@mail.com',
  );
  final named = session.copyWith(displayName: () => 'Budi');

  late FakeAuthRepository repository;
  late ProviderContainer container;
  late ProviderSubscription<ProfileFormState> keepAlive;

  Future<void> open(AuthSession stored) async {
    repository = FakeAuthRepository(storedSession: stored);
    container = createTestContainer(authRepository: repository);
    addTearDown(container.dispose);
    await container.read(authSessionProvider.future);
    // autoDispose: tetap hidup selama "layar" terbuka.
    keepAlive = container.listen(editDisplayNameViewModelProvider, (_, _) {});
  }

  EditDisplayNameViewModel viewModel() =>
      container.read(editDisplayNameViewModelProvider.notifier);
  ProfileFormState state() => container.read(editDisplayNameViewModelProvider);
  AuthSession? current() => container.read(authSessionProvider).value;

  test('isi awal = nama sekarang', () async {
    await open(named);
    expect(viewModel().initialName, 'Budi');
  });

  test('isi awal tanpa nama = kosong', () async {
    await open(session);
    expect(viewModel().initialName, '');
  });

  test(
    'tidak berubah (setelah trim) → Simpan nonaktif; berubah → aktif',
    () async {
      await open(named);
      expect(state().canSubmit, isFalse);
      viewModel().nameChanged('  Budi ');
      expect(state().canSubmit, isFalse);
      viewModel().nameChanged('Budi S');
      expect(state().canSubmit, isTrue);
      expect(
        await (viewModel()..nameChanged('Budi')).submit(),
        ProfileSubmitResult.ignored,
      );
      expect(repository.updateDisplayNameCalls, isEmpty);
    },
  );

  test('PR-2: berhasil → nama di-trim, sesi diperbarui tanpa keluar', () async {
    await open(session);
    viewModel().nameChanged('  Budi Santoso  ');

    final result = await viewModel().submit();

    expect(result, ProfileSubmitResult.saved);
    expect(repository.updateDisplayNameCalls, ['Budi Santoso']);
    expect(current()?.displayName, 'Budi Santoso');
    expect(current()?.accessToken, 'token-a');
    expect(state().isSubmitting, isFalse);
    expect(container.read(sessionNoticeProvider), isNull);
  });

  test('PR-2: dikosongkan → dikirim null, nama terhapus', () async {
    await open(named);
    viewModel().nameChanged('   ');
    expect(state().canSubmit, isTrue);

    expect(await viewModel().submit(), ProfileSubmitResult.saved);
    expect(repository.updateDisplayNameCalls, [null]);
    expect(current()?.displayName, isNull);
  });

  test('PR-2: 51 karakter atau baris baru → pesan di bawah kolom, tanpa '
      'request', () async {
    await open(session);
    viewModel().nameChanged('a' * 51);
    expect(await viewModel().submit(), ProfileSubmitResult.invalid);
    expect(
      state().errorFor(ProfileField.displayName),
      'Nama maksimal 50 karakter',
    );

    viewModel().nameChanged('Budi\nS');
    expect(
      state().errorFor(ProfileField.displayName),
      isNull,
      reason: 'pesan dihapus saat mengetik',
    );
    expect(await viewModel().submit(), ProfileSubmitResult.invalid);
    expect(
      state().errorFor(ProfileField.displayName),
      'Nama tidak boleh berisi baris baru',
    );
    expect(repository.updateDisplayNameCalls, isEmpty);
  });

  test('pesan server errors.displayName → di bawah kolom, tanpa pesan di '
      'atas tombol', () async {
    await open(session);
    repository.updateDisplayNameError = ValidationFailed({
      'displayName': 'Nama tidak boleh berisi baris baru',
    });
    viewModel().nameChanged('Budi S');

    expect(await viewModel().submit(), ProfileSubmitResult.failed);
    expect(
      state().errorFor(ProfileField.displayName),
      'Nama tidak boleh berisi baris baru',
    );
    expect(state().formError, isNull);
    expect(state().canSubmit, isTrue);
  });

  test('PR-9: server mati → pesan di atas tombol, sesi tetap, bisa dicoba '
      'lagi', () async {
    await open(session);
    repository.updateDisplayNameError = const ServerUnreachable();
    viewModel().nameChanged('Budi');

    expect(await viewModel().submit(), ProfileSubmitResult.failed);
    expect(
      state().formError,
      'Server tidak dapat dihubungi. Periksa koneksi lalu coba lagi.',
    );
    expect(state().canSubmit, isTrue);
    expect(state().isSubmitting, isFalse);
    expect(current(), session);
  });

  test(
    '401 → tanpa pesan di form (pengguna dikeluarkan lewat sinyal sesi)',
    () async {
      await open(session);
      repository.updateDisplayNameError = const SessionExpired();
      viewModel().nameChanged('Budi');

      expect(await viewModel().submit(), ProfileSubmitResult.failed);
      expect(state().formError, isNull);
      expect(state().fieldErrors, isEmpty);
    },
  );

  test('kirim kedua selama mengirim diabaikan', () async {
    await open(session);
    repository.updateDisplayNameGate = Completer<void>();
    viewModel().nameChanged('Budi');

    final first = viewModel().submit();
    expect(state().isSubmitting, isTrue);
    expect(state().canSubmit, isFalse);
    expect(await viewModel().submit(), ProfileSubmitResult.ignored);

    repository.updateDisplayNameGate!.complete();
    expect(await first, ProfileSubmitResult.saved);
    expect(repository.updateDisplayNameCalls, ['Budi']);
  });

  test('layar ditutup selama request → nama tetap tercatat di sesi', () async {
    await open(session);
    repository.updateDisplayNameGate = Completer<void>();
    viewModel().nameChanged('Budi');
    final pending = viewModel().submit();

    keepAlive.close();
    await pumpEventQueue();
    repository.updateDisplayNameGate!.complete();

    expect(await pending, ProfileSubmitResult.saved);
    expect(current()?.displayName, 'Budi');
  });
}
