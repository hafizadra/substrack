import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../data/providers.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../domain/models/auth_failure.dart';
import 'auth_session_view_model.dart';
import 'guarded_sign_in.dart';

part 'register_view_model.g.dart';

/// Nama kolom form, sama dengan kunci `errors` dari server.
abstract final class RegisterField {
  static const String email = 'email';
  static const String password = 'password';

  static const Set<String> all = {email, password};
}

/// Hasil [RegisterViewModel.submit]; layar memilih tindakan lewat `switch`.
enum RegisterResult {
  /// Masih mengirim; panggilan kedua tidak melakukan apa pun.
  ignored,

  /// Daftar gagal; pesan ada di state.
  failed,

  /// Daftar dan login otomatis berhasil; sesi sudah tercatat.
  signedIn,

  /// Akun sudah dibuat, tetapi login otomatis gagal. Pengguna diarahkan ke
  /// layar Masuk dengan email terisi; daftar tidak diulang.
  accountCreated,

  /// Akun sudah dibuat, tetapi pengguna memilih Batal di dialog penjaga
  /// ganti akun (tugas B.3.6, SY-14). Pengguna diarahkan ke layar Masuk;
  /// pemberitahuannya ada di `sessionNoticeProvider`.
  switchCancelled,
}

/// Keadaan layar Daftar (tugas B.2.6). Bentuknya sama dengan `LoginState`.
class RegisterState {
  const RegisterState({
    this.isSubmitting = false,
    this.failure,
    this.fieldErrors = const {},
  });

  /// `true` selama daftar atau login otomatis berjalan; tombol nonaktif.
  final bool isSubmitting;

  /// Kegagalan percobaan terakhir; `null` bila belum ada.
  final AuthFailure? failure;

  /// Pesan per kolom: dari server ([ValidationFailed]) atau "Email sudah
  /// digunakan" ([EmailTaken]). Kolom dihapus saat pengguna mengetik di sana.
  final Map<String, String> fieldErrors;

  /// Pesan di atas tombol Daftar, atau `null` bila pesannya sudah tampil di
  /// bawah kolom.
  String? get bannerMessage => switch (failure) {
    null || EmailTaken() => null,
    ValidationFailed(:final fieldErrors)
        when fieldErrors.keys.any(RegisterField.all.contains) =>
      null,
    final failure => failure.message,
  };

  /// Pesan untuk [field], ditampilkan sebagai `errorText`.
  String? errorFor(String field) => fieldErrors[field];

  RegisterState copyWith({Map<String, String>? fieldErrors}) => RegisterState(
    isSubmitting: isSubmitting,
    failure: failure,
    fieldErrors: fieldErrors ?? this.fieldErrors,
  );
}

/// ViewModel layar Daftar (US-01, tugas B.2.6): daftar lalu login otomatis.
///
/// `Notifier` biasa, sama seperti layar Masuk: tidak ada data yang dimuat
/// saat layar dibuka.
@riverpod
class RegisterViewModel extends _$RegisterViewModel {
  @override
  RegisterState build() => const RegisterState();

  /// Mendaftarkan [email] dan [password], lalu langsung masuk dengan data
  /// yang sama (server tidak memberi token saat daftar).
  ///
  /// Password diteruskan apa adanya; email di-trim oleh repository.
  ///
  /// Tugas B.3.6: login otomatis berjalan di balik penjaga ganti akun
  /// ([GuardedSignIn], SY-14); akun baru selalu "akun lain" bila HP masih
  /// menyimpan data akun sebelumnya. [confirmDiscard] sama dengan di layar
  /// Masuk.
  Future<RegisterResult> submit({
    required String email,
    required String password,
    ConfirmDiscard? confirmDiscard,
  }) async {
    if (state.isSubmitting) return RegisterResult.ignored;
    state = const RegisterState(isSubmitting: true);
    // Semuanya diambil sebelum `await` pertama: bila layar ditutup selama
    // request, `ref` tidak bisa dipakai lagi, padahal login otomatis tetap
    // harus berjalan dan sesinya tercatat (AuthSessionNotifier keepAlive).
    final repository = ref.read(authRepositoryProvider);
    final sessionNotifier = ref.read(authSessionProvider.notifier);
    final notice = ref.read(sessionNoticeProvider.notifier);
    final guard = GuardedSignIn.read(ref);

    try {
      await repository.register(email: email, password: password);
    } on AuthFailure catch (failure) {
      if (ref.mounted) {
        state = RegisterState(
          failure: failure,
          fieldErrors: switch (failure) {
            EmailTaken() => {RegisterField.email: failure.message},
            ValidationFailed(:final fieldErrors) => fieldErrors,
            _ => const {},
          },
        );
      }
      return RegisterResult.failed;
    }

    final result = await _autoLogin(
      repository,
      sessionNotifier,
      guard,
      email: email,
      password: password,
      confirmDiscard: confirmDiscard,
    );
    if (result == RegisterResult.switchCancelled) {
      notice.show(switchCancelledMessage);
    }
    if (ref.mounted) state = const RegisterState();
    return result;
  }

  static Future<RegisterResult> _autoLogin(
    AuthRepository repository,
    AuthSessionNotifier sessionNotifier,
    GuardedSignIn guard, {
    required String email,
    required String password,
    required ConfirmDiscard? confirmDiscard,
  }) async {
    try {
      final session = await guard.signIn(
        () => repository.login(email: email, password: password),
        confirmDiscard: confirmDiscard,
      );
      if (session == null) return RegisterResult.switchCancelled;
      sessionNotifier.signedIn(session);
      return RegisterResult.signedIn;
    } on AuthFailure {
      // Akun sudah ada di server. Mengulang daftar akan dijawab EmailTaken,
      // jadi pengguna diarahkan ke layar Masuk.
      return RegisterResult.accountCreated;
    }
  }

  /// Menghapus pesan di bawah [field], dipanggil saat pengguna mengetik di
  /// kolom itu.
  void clearFieldError(String field) {
    if (!state.fieldErrors.containsKey(field)) return;
    state = state.copyWith(
      fieldErrors: Map.unmodifiable({...state.fieldErrors}..remove(field)),
    );
  }
}
