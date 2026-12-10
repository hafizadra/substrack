import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../data/providers.dart';
import '../../../domain/models/auth_failure.dart';
import 'auth_session_view_model.dart';
import 'guarded_sign_in.dart';

part 'login_view_model.g.dart';

/// Nama kolom form, sama dengan kunci `errors` dari server.
abstract final class LoginField {
  static const String email = 'email';
  static const String password = 'password';

  static const Set<String> all = {email, password};
}

/// Keadaan layar Masuk (tugas B.2.5).
///
/// Teks isian dipegang `TextEditingController` di layar dan baru diserahkan
/// ke [LoginViewModel.submit] saat tombol Masuk ditekan.
class LoginState {
  const LoginState({
    this.isSubmitting = false,
    this.failure,
    this.fieldErrors = const {},
  });

  /// `true` selama request login berjalan; tombol Masuk nonaktif.
  final bool isSubmitting;

  /// Kegagalan percobaan terakhir; `null` bila belum ada atau sudah dihapus.
  final AuthFailure? failure;

  /// Pesan server per kolom dari [ValidationFailed] yang masih tampil.
  /// Kolom dihapus dari sini saat pengguna mengetik di kolom itu.
  final Map<String, String> fieldErrors;

  /// Pesan di atas tombol Masuk. Teksnya milik aplikasi (`message`), bukan
  /// `detail` dari server. `null` bila tidak ada, atau bila semua pesan sudah
  /// tampil di bawah kolomnya.
  String? get bannerMessage => switch (failure) {
    null => null,
    // Pesan server ditampilkan di bawah kolomnya. Pesan umum hanya bila
    // server tidak menyebut kolom yang dikenal layar ini.
    ValidationFailed(:final fieldErrors)
        when fieldErrors.keys.any(LoginField.all.contains) =>
      null,
    // SessionExpired dan EmailTaken seharusnya tidak muncul saat login;
    // bila muncul, cukup ditampilkan tanpa mengubah sesi.
    final failure => failure.message,
  };

  /// Pesan server untuk [field], ditampilkan sebagai `errorText`.
  String? errorFor(String field) => fieldErrors[field];

  LoginState copyWith({
    bool? isSubmitting,
    AuthFailure? Function()? failure,
    Map<String, String>? fieldErrors,
  }) => LoginState(
    isSubmitting: isSubmitting ?? this.isSubmitting,
    failure: failure != null ? failure() : this.failure,
    fieldErrors: fieldErrors ?? this.fieldErrors,
  );
}

/// ViewModel layar Masuk (US-01, tugas B.2.5).
///
/// `Notifier` biasa, bukan `AsyncNotifier`: layar ini tidak memuat data apa
/// pun saat dibuka. Proses mengirim dicatat di [LoginState.isSubmitting].
@riverpod
class LoginViewModel extends _$LoginViewModel {
  @override
  LoginState build() => const LoginState();

  /// Masuk dengan [email] dan [password]. Mengembalikan `true` bila berhasil;
  /// sesi tersimpan di HP dan tercatat di `AuthSessionNotifier`.
  ///
  /// Password diteruskan apa adanya (tidak di-trim); email di-trim oleh
  /// repository. Panggilan saat masih mengirim diabaikan (`false`), supaya
  /// tombol atau Enter yang ditekan dua kali tidak mengirim dua request.
  ///
  /// Tugas B.3.6: login berjalan di balik penjaga ganti akun
  /// ([GuardedSignIn], SY-14). Bila HP masih menyimpan perubahan akun lain
  /// yang belum terkirim, [confirmDiscard] (dialog di layar) ditanya dulu.
  /// Batal → `false`, tetap belum masuk, dan pemberitahuan
  /// [switchCancelledMessage] tampil di layar ini.
  Future<bool> submit({
    required String email,
    required String password,
    ConfirmDiscard? confirmDiscard,
  }) async {
    if (state.isSubmitting) return false;
    state = const LoginState(isSubmitting: true);
    // Diambil sebelum `await`: bila layar ditutup selama request berjalan,
    // `ref` tidak bisa dipakai lagi, padahal sesi sudah tersimpan di HP dan
    // tetap harus tercatat (AuthSessionNotifier keepAlive).
    final sessionNotifier = ref.read(authSessionProvider.notifier);
    final notice = ref.read(sessionNoticeProvider.notifier);
    final repository = ref.read(authRepositoryProvider);
    final guard = GuardedSignIn.read(ref);
    try {
      final session = await guard.signIn(
        () => repository.login(email: email, password: password),
        confirmDiscard: confirmDiscard,
      );
      if (session == null) {
        notice.show(switchCancelledMessage);
        if (ref.mounted) state = const LoginState();
        return false;
      }
      sessionNotifier.signedIn(session);
      if (!ref.mounted) return true;
      state = const LoginState();
      return true;
    } on AuthFailure catch (failure) {
      if (!ref.mounted) return false;
      state = LoginState(
        failure: failure,
        fieldErrors: switch (failure) {
          ValidationFailed(:final fieldErrors) => fieldErrors,
          _ => const {},
        },
      );
      return false;
    }
  }

  /// Menghapus pesan server di bawah [field], dipanggil saat pengguna
  /// mengetik di kolom itu.
  void clearFieldError(String field) {
    if (!state.fieldErrors.containsKey(field)) return;
    state = state.copyWith(
      fieldErrors: Map.unmodifiable({...state.fieldErrors}..remove(field)),
    );
  }
}
