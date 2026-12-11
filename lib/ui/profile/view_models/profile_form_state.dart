import '../../../domain/models/auth_failure.dart';

/// Nama kolom form Profil, sama dengan kunci `errors` dari server
/// (architecture.md 7.5.2).
abstract final class ProfileField {
  static const String displayName = 'displayName';
  static const String email = 'email';
  static const String currentPassword = 'currentPassword';
  static const String newPassword = 'newPassword';
}

/// Hasil `submit()` di ketiga ViewModel Profil; layar memilih tindakan
/// lewat `switch`.
enum ProfileSubmitResult {
  /// Masih mengirim, atau tidak ada perubahan; tidak melakukan apa pun.
  ignored,

  /// Isian tidak lolos validasi di HP; pesan ada di bawah kolom, tanpa
  /// request.
  invalid,

  /// Server menolak atau tidak dapat dihubungi; pesan ada di state.
  failed,

  /// Tersimpan di server dan sesi sudah diperbarui.
  saved,
}

/// Keadaan satu form Profil (tugas P.1.4), dipakai ketiga layar ubah.
///
/// Isinya hanya teks dan `bool`, tanpa widget, supaya versi iOS nanti cukup
/// mengganti lapisan widget (architecture.md 7.5.7).
class ProfileFormState {
  const ProfileFormState({
    this.isSubmitting = false,
    this.fieldErrors = const {},
    this.formError,
    this.canSubmit = false,
  });

  /// Keadaan setelah [failure]: pesan di bawah kolom bila kolomnya ada di
  /// [fields], selain itu di atas tombol ([formError]).
  ///
  /// [SessionExpired] (401) tidak diberi pesan di form: `AuthInterceptor`
  /// sudah mengeluarkan pengguna, dan layar Masuk menampilkan pemberitahuan
  /// sesi berakhir. [formErrorOf] mengganti teks pesan di atas tombol
  /// (dipakai ganti password, keputusan K2).
  factory ProfileFormState.failed(
    AuthFailure failure, {
    required Set<String> fields,
    required bool canSubmit,
    String Function(AuthFailure failure)? formErrorOf,
  }) {
    final fieldErrors = switch (failure) {
      EmailTaken() when fields.contains(ProfileField.email) => {
        ProfileField.email: failure.message,
      },
      ValidationFailed(:final fieldErrors) => {
        for (final MapEntry(:key, :value) in fieldErrors.entries)
          if (fields.contains(key)) key: value,
      },
      _ => const <String, String>{},
    };
    final formError = switch (failure) {
      SessionExpired() => null,
      _ when fieldErrors.isNotEmpty => null,
      _ => formErrorOf?.call(failure) ?? failure.message,
    };
    return ProfileFormState(
      fieldErrors: Map.unmodifiable(fieldErrors),
      formError: formError,
      canSubmit: canSubmit,
    );
  }

  /// `true` selama request berjalan: kolom dan tombol nonaktif.
  final bool isSubmitting;

  /// Pesan per kolom ([ProfileField]): dari validasi di HP atau dari server.
  /// Pesan kolom dihapus saat pengguna mengetik di sana.
  final Map<String, String> fieldErrors;

  /// Pesan di atas tombol Simpan, misalnya server tidak dapat dihubungi.
  final String? formError;

  /// `false` bila tidak ada perubahan atau sedang mengirim: tombol Simpan
  /// nonaktif.
  final bool canSubmit;

  /// Pesan untuk [field], ditampilkan sebagai `errorText`.
  String? errorFor(String field) => fieldErrors[field];

  /// [formError] memakai fungsi supaya bisa dikosongkan:
  /// `copyWith(formError: () => null)`.
  ProfileFormState copyWith({
    bool? isSubmitting,
    Map<String, String>? fieldErrors,
    String? Function()? formError,
    bool? canSubmit,
  }) => ProfileFormState(
    isSubmitting: isSubmitting ?? this.isSubmitting,
    fieldErrors: fieldErrors ?? this.fieldErrors,
    formError: formError != null ? formError() : this.formError,
    canSubmit: canSubmit ?? this.canSubmit,
  );

  /// Pesan [field] dihapus (pengguna mengetik di kolom itu).
  ProfileFormState withoutFieldError(String field) {
    if (!fieldErrors.containsKey(field)) return this;
    return copyWith(
      fieldErrors: Map.unmodifiable({...fieldErrors}..remove(field)),
    );
  }
}
