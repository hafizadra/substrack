import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../data/providers.dart';
import '../../../domain/models/auth_failure.dart';
import '../../../utils/profile_validators.dart';
import '../../auth/view_models/auth_session_view_model.dart';
import 'profile_form_state.dart';

part 'edit_display_name_view_model.g.dart';

/// ViewModel layar ubah nama tampilan (US-17 PR-2, tugas P.1.4).
///
/// `Notifier` biasa (form tanpa data yang dimuat saat dibuka, AGENTS.md),
/// `autoDispose` bawaan `@riverpod`. Isian disimpan di sini lewat
/// [nameChanged], dan [submit] memvalidasinya sendiri, supaya tombol Simpan
/// cukup memanggil [submit] (T1, keputusan K3).
@riverpod
class EditDisplayNameViewModel extends _$EditDisplayNameViewModel {
  /// Isian kolom nama saat ini, belum di-trim.
  String _name = '';

  @override
  ProfileFormState build() {
    _name = initialName;
    return const ProfileFormState();
  }

  /// Isi awal kolom: nama yang sedang dipakai, atau kosong.
  String get initialName =>
      ref.read(authSessionProvider).value?.displayName ?? '';

  /// Dipanggil setiap kali pengguna mengetik.
  void nameChanged(String name) {
    _name = name;
    state = state
        .withoutFieldError(ProfileField.displayName)
        .copyWith(canSubmit: !state.isSubmitting && _hasChanges);
  }

  /// Menyimpan nama ke server. Kosong setelah di-trim = nama dihapus.
  Future<ProfileSubmitResult> submit() async {
    if (state.isSubmitting) return ProfileSubmitResult.ignored;
    final error = validateDisplayName(_name);
    if (error != null) {
      state = state.copyWith(
        fieldErrors: {ProfileField.displayName: error},
        formError: () => null,
      );
      return ProfileSubmitResult.invalid;
    }
    // Tombol nonaktif bila tidak berubah; ini menjaga tombol Enter di
    // keyboard.
    if (!_hasChanges) return ProfileSubmitResult.ignored;

    final name = normalizeDisplayName(_name);
    state = const ProfileFormState(isSubmitting: true);
    // Diambil sebelum `await` pertama: bila layar ditutup selama request,
    // `ref` tidak bisa dipakai lagi, padahal sesi baru tetap harus dicatat
    // (AuthSessionNotifier keepAlive). Pola RegisterViewModel.
    final repository = ref.read(authRepositoryProvider);
    final sessionNotifier = ref.read(authSessionProvider.notifier);

    try {
      final session = await repository.updateDisplayName(name);
      sessionNotifier.profileUpdated(session);
    } on AuthFailure catch (failure) {
      if (ref.mounted) {
        state = ProfileFormState.failed(
          failure,
          fields: const {ProfileField.displayName},
          canSubmit: _hasChanges,
        );
      }
      return ProfileSubmitResult.failed;
    }
    if (ref.mounted) state = const ProfileFormState();
    return ProfileSubmitResult.saved;
  }

  /// Nama setelah di-trim berbeda dengan nama yang sedang dipakai.
  bool get _hasChanges =>
      normalizeDisplayName(_name) !=
      ref.read(authSessionProvider).value?.displayName;
}
