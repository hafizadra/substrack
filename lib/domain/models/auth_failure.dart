/// Alasan register, login, atau pemeriksaan sesi gagal (US-01, tugas B.2.2).
///
/// `sealed` berarti semua turunannya ada di file ini, sehingga `switch` atas
/// [AuthFailure] wajib menangani setiap varian; varian baru yang lupa diberi
/// teks langsung ditolak compiler.
///
/// Teks [message] milik aplikasi, bukan `detail` dari server (alasan:
/// architecture.md 7.3). Satu-satunya teks dari server adalah pesan per kolom
/// di [ValidationFailed.fieldErrors].
sealed class AuthFailure implements Exception {
  const AuthFailure();

  /// Teks yang ditampilkan ke pengguna.
  String get message => switch (this) {
    EmailTaken() => 'Email sudah digunakan',
    InvalidCredentials() => 'Email atau password salah',
    ValidationFailed() => 'Periksa kembali isian yang ditandai.',
    SessionExpired() =>
      'Sesi tidak valid atau sudah berakhir. Silakan masuk kembali.',
    ServerUnreachable() =>
      'Server tidak dapat dihubungi. Periksa koneksi lalu coba lagi.',
    ServerFailure() => 'Terjadi kesalahan di server. Coba lagi nanti.',
    UnexpectedFailure() => 'Terjadi kesalahan tak terduga. Coba lagi.',
  };

  @override
  String toString() => '$runtimeType: $message';
}

/// 409 `EMAIL_TAKEN` saat register.
final class EmailTaken extends AuthFailure {
  const EmailTaken();

  @override
  bool operator ==(Object other) => other is EmailTaken;

  @override
  int get hashCode => (EmailTaken).hashCode;
}

/// 401 `INVALID_CREDENTIALS` saat login: pengguna tetap di layar login.
final class InvalidCredentials extends AuthFailure {
  const InvalidCredentials();

  @override
  bool operator ==(Object other) => other is InvalidCredentials;

  @override
  int get hashCode => (InvalidCredentials).hashCode;
}

/// 400 `VALIDATION`. [fieldErrors] berisi pesan server per kolom, misalnya
/// `{'password': '...'}`; boleh kosong bila server tidak mengirim `errors`.
final class ValidationFailed extends AuthFailure {
  ValidationFailed([Map<String, String> fieldErrors = const {}])
    : fieldErrors = Map.unmodifiable(fieldErrors);

  final Map<String, String> fieldErrors;

  @override
  bool operator ==(Object other) =>
      other is ValidationFailed &&
      other.fieldErrors.length == fieldErrors.length &&
      fieldErrors.entries.every((e) => other.fieldErrors[e.key] == e.value);

  @override
  int get hashCode => Object.hashAllUnordered(
    fieldErrors.entries.map((e) => Object.hash(e.key, e.value)),
  );

  @override
  String toString() => 'ValidationFailed($fieldErrors)';
}

/// 401 `UNAUTHORIZED`: token tidak sah lagi, pengguna dikeluarkan (B.2.8).
final class SessionExpired extends AuthFailure {
  const SessionExpired();

  @override
  bool operator ==(Object other) => other is SessionExpired;

  @override
  int get hashCode => (SessionExpired).hashCode;
}

/// Server tidak tersambung: koneksi ditolak, batas waktu habis, atau koneksi
/// putus di tengah jalan.
final class ServerUnreachable extends AuthFailure {
  const ServerUnreachable();

  @override
  bool operator ==(Object other) => other is ServerUnreachable;

  @override
  int get hashCode => (ServerUnreachable).hashCode;
}

/// Server (atau proxy di depannya) menjawab 5xx.
final class ServerFailure extends AuthFailure {
  const ServerFailure();

  @override
  bool operator ==(Object other) => other is ServerFailure;

  @override
  int get hashCode => (ServerFailure).hashCode;
}

/// Semua kegagalan lain: code tidak dikenal, jawaban tidak terbaca,
/// permintaan dibatalkan, atau sertifikat ditolak.
///
/// [debugInfo] hanya untuk log dan alat debug, tidak ditampilkan ke pengguna.
final class UnexpectedFailure extends AuthFailure {
  const UnexpectedFailure([this.debugInfo]);

  final String? debugInfo;

  @override
  bool operator ==(Object other) =>
      other is UnexpectedFailure && other.debugInfo == debugInfo;

  @override
  int get hashCode => Object.hash(UnexpectedFailure, debugInfo);

  @override
  String toString() => 'UnexpectedFailure($debugInfo)';
}
