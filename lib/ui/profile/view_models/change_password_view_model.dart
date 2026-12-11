import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../data/providers.dart';
import '../../../domain/models/auth_failure.dart';
import '../../../utils/auth_validators.dart';
import '../../../utils/profile_validators.dart';
import '../../auth/view_models/auth_session_view_model.dart';
import 'profile_form_state.dart';

part 'change_password_view_model.g.dart';

/// Kalimat tambahan bila jawaban ganti password tidak diterima dengan utuh
/// (architecture.md 7.5.6, keputusan K2): server mungkin sudah mengganti
/// password dan mencabut token HP ini.
const passwordUncertainMessage =
    'Tidak dapat memastikan password sudah diganti. Bila diminta masuk '
    'lagi, gunakan password baru.';

/// ViewModel layar ganti password (US-17 PR-3, PR-6, PR-8, tugas P.1.4).
///
/// Dua kolom saja, tanpa "Ulangi password" (K6). Bentuknya sama dengan
/// `EditDisplayNameViewModel`, ditambah tahanan sinkronisasi (risiko R6).
@riverpod
class ChangePasswordViewModel extends _$ChangePasswordViewModel {
  String _currentPassword = '';
  String _newPassword = '';

  static const _fields = {
    ProfileField.currentPassword,
    ProfileField.newPassword,
  };

  @override
  ProfileFormState build() {
    _currentPassword = '';
    _newPassword = '';
    return const ProfileFormState();
  }

  void currentPasswordChanged(String password) {
    _currentPassword = password;
    _changed(ProfileField.currentPassword);
  }

  void newPasswordChanged(String password) {
    _newPassword = password;
    _changed(ProfileField.newPassword);
  }

  void _changed(String field) {
    state = state
        .withoutFieldError(field)
        .copyWith(canSubmit: !state.isSubmitting && _hasChanges);
  }

  /// Mengganti password. Password baru memakai aturan layar Daftar, sama
  /// persis dengan server (PR-6).
  ///
  /// Urutan (architecture.md 7.5.6, risiko R6):
  /// 1. Sinkronisasi ditahan; `pause` menunggu putaran yang sedang berjalan.
  ///    Tanpa ini, putaran yang mengirim token lama setelah server
  ///    mencabutnya mendapat 401 dan HP ini ikut keluar.
  /// 2. Request; repository menyimpan sesi dengan token baru.
  /// 3. `profileUpdated`: token baru menjadi token sesi, sehingga 401 atas
  ///    token lama yang datang belakangan diabaikan.
  /// 4. Tahanan dilepas, juga saat gagal (`finally`).
  Future<ProfileSubmitResult> submit() async {
    if (state.isSubmitting) return ProfileSubmitResult.ignored;
    final errors = {
      ProfileField.currentPassword: ?validateCurrentPassword(_currentPassword),
      ProfileField.newPassword: ?validateRegisterPassword(_newPassword),
    };
    if (errors.isNotEmpty) {
      state = state.copyWith(
        fieldErrors: Map.unmodifiable(errors),
        formError: () => null,
      );
      return ProfileSubmitResult.invalid;
    }

    final currentPassword = _currentPassword;
    final newPassword = _newPassword;
    state = const ProfileFormState(isSubmitting: true);
    // Diambil sebelum `await` pertama (pola RegisterViewModel dan
    // GuardedSignIn.read).
    final repository = ref.read(authRepositoryProvider);
    final sessionNotifier = ref.read(authSessionProvider.notifier);
    final sync = ref.read(subscriptionSyncServiceProvider);

    await sync.pause();
    try {
      final session = await repository.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      sessionNotifier.profileUpdated(session);
    } on AuthFailure catch (failure) {
      if (ref.mounted) {
        state = ProfileFormState.failed(
          failure,
          fields: _fields,
          canSubmit: _hasChanges,
          formErrorOf: _formErrorOf,
        );
      }
      return ProfileSubmitResult.failed;
    } finally {
      sync.resume();
    }
    if (ref.mounted) state = const ProfileFormState();
    return ProfileSubmitResult.saved;
  }

  /// Keputusan K2: [ServerUnreachable] tidak membedakan "server mati" dan
  /// "jawaban hilang setelah server menyimpan", dan [UnexpectedFailure]
  /// termasuk sesi baru yang gagal disimpan di HP. Keduanya diberi kalimat
  /// [passwordUncertainMessage].
  static String _formErrorOf(AuthFailure failure) => switch (failure) {
    ServerUnreachable() ||
    UnexpectedFailure() => '${failure.message} $passwordUncertainMessage',
    _ => failure.message,
  };

  /// Tombol Simpan aktif begitu kolom password baru terisi. Password saat
  /// ini yang kosong ditandai saat Simpan ditekan (PR-3).
  bool get _hasChanges => _newPassword.isNotEmpty;
}
