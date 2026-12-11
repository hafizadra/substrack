import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../data/providers.dart';
import '../../../domain/models/auth_failure.dart';
import '../../../utils/auth_validators.dart';
import '../../../utils/profile_validators.dart';
import '../../auth/view_models/auth_session_view_model.dart';
import 'profile_form_state.dart';

part 'change_email_view_model.g.dart';

/// ViewModel layar ganti email (US-17 PR-3, PR-4, tugas P.1.4). Bentuknya
/// sama dengan `EditDisplayNameViewModel`.
///
/// Token tetap berlaku setelah ganti email (P6), jadi sinkronisasi tidak
/// perlu ditahan.
@riverpod
class ChangeEmailViewModel extends _$ChangeEmailViewModel {
  String _email = '';
  String _currentPassword = '';

  static const _fields = {ProfileField.email, ProfileField.currentPassword};

  @override
  ProfileFormState build() {
    _email = initialEmail;
    _currentPassword = '';
    return const ProfileFormState();
  }

  /// Isi awal kolom email: email yang sedang dipakai.
  String get initialEmail => ref.read(authSessionProvider).value?.email ?? '';

  void emailChanged(String email) {
    _email = email;
    _changed(ProfileField.email);
  }

  void currentPasswordChanged(String password) {
    _currentPassword = password;
    _changed(ProfileField.currentPassword);
  }

  void _changed(String field) {
    state = state
        .withoutFieldError(field)
        .copyWith(canSubmit: !state.isSubmitting && _hasChanges);
  }

  /// Mengganti email. Validasi di HP sama dengan layar Daftar; password
  /// saat ini wajib diisi (PR-3).
  Future<ProfileSubmitResult> submit() async {
    if (state.isSubmitting) return ProfileSubmitResult.ignored;
    final errors = {
      ProfileField.email: ?validateRegisterEmail(_email),
      ProfileField.currentPassword: ?validateCurrentPassword(_currentPassword),
    };
    if (errors.isNotEmpty) {
      state = state.copyWith(
        fieldErrors: Map.unmodifiable(errors),
        formError: () => null,
      );
      return ProfileSubmitResult.invalid;
    }
    if (!_hasChanges) return ProfileSubmitResult.ignored;

    final email = _email;
    final currentPassword = _currentPassword;
    state = const ProfileFormState(isSubmitting: true);
    // Diambil sebelum `await` pertama (pola RegisterViewModel).
    final repository = ref.read(authRepositoryProvider);
    final sessionNotifier = ref.read(authSessionProvider.notifier);

    try {
      final session = await repository.changeEmail(
        email: email,
        currentPassword: currentPassword,
      );
      sessionNotifier.profileUpdated(session);
    } on AuthFailure catch (failure) {
      if (ref.mounted) {
        state = ProfileFormState.failed(
          failure,
          fields: _fields,
          canSubmit: _hasChanges,
        );
      }
      return ProfileSubmitResult.failed;
    }
    if (ref.mounted) state = const ProfileFormState();
    return ProfileSubmitResult.saved;
  }

  /// Email dalam bentuk yang disimpan server (trim + huruf kecil) berbeda
  /// dengan email sekarang. Email yang sama tidak ditolak server (PR-4),
  /// tetapi tidak ada yang perlu disimpan.
  bool get _hasChanges =>
      _email.trim().toLowerCase() != ref.read(authSessionProvider).value?.email;
}
