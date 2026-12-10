import 'api_error.dart';

/// Kegagalan request langganan ke server (tugas B.3.2, architecture.md 7.4.3
/// dan 7.4.4). Dipakai petugas sinkronisasi (B.3.3); tidak pernah sampai ke
/// layar apa adanya.
///
/// Sama seperti `authFailureFrom` (B.2.2), yang dicocokkan adalah pasangan
/// status + `code`. Ini penting karena [RemoteNotFound] berarti "langganan
/// dihapus di perangkat lain" dan membuat baris lokal ikut dihapus. 404 tanpa
/// `code` (halaman HTML proxy, alamat salah) menjadi [RemoteUnexpected], bukan
/// [RemoteNotFound], supaya data tidak terhapus karena salah alamat.
sealed class SubscriptionApiFailure implements Exception {
  const SubscriptionApiFailure();

  /// Menerjemahkan [ApiError] (hasil `ApiError.fromDioException`).
  factory SubscriptionApiFailure.fromApiError(ApiError error) =>
      switch (error) {
        ApiUnreachable(:final reason, :final requestNotSent) =>
          RemoteUnreachable(reason, requestNotSent: requestNotSent),
        ApiProblem(statusCode: 404, code: 'SUBSCRIPTION_NOT_FOUND') =>
          const RemoteNotFound(),
        ApiProblem(statusCode: 409, code: 'SUBSCRIPTION_CONFLICT') =>
          const RemoteConflict(),
        ApiProblem(
          statusCode: 400,
          code: 'VALIDATION',
          :final fieldErrors,
          :final detail,
        ) =>
          RemoteRejected(fieldErrors, detail: detail),
        ApiProblem(statusCode: 401, code: 'UNAUTHORIZED') =>
          const RemoteSessionExpired(),
        ApiProblem(:final statusCode)
            when statusCode >= 500 && statusCode < 600 =>
          RemoteServerError(statusCode),
        ApiProblem(:final statusCode, :final code) => RemoteUnexpected(
          'HTTP $statusCode, code: ${code ?? '-'}',
        ),
        ApiInvalidResponse(:final cause) => RemoteUnexpected(
          'Jawaban tidak terbaca: $cause',
        ),
        ApiCancelled() => const RemoteUnexpected('Permintaan dibatalkan'),
        ApiBadCertificate() => const RemoteUnexpected('Sertifikat ditolak'),
      };
}

/// 404 `SUBSCRIPTION_NOT_FOUND`: langganan tidak ada (lagi) di server untuk
/// akun ini, misalnya sudah dihapus di perangkat lain (7.4.4 no. 5).
final class RemoteNotFound extends SubscriptionApiFailure {
  const RemoteNotFound();

  @override
  String toString() => 'RemoteNotFound()';
}

/// 409 `SUBSCRIPTION_CONFLICT`: `version` yang dikirim sudah lama; ada
/// perubahan lain yang lebih dulu tersimpan (7.4.4).
final class RemoteConflict extends SubscriptionApiFailure {
  const RemoteConflict();

  @override
  String toString() => 'RemoteConflict()';
}

/// 400 `VALIDATION`: data ditolak aturan server. Baris menjadi `failed`
/// dan tidak dicoba lagi sampai diubah pengguna (7.4.3).
final class RemoteRejected extends SubscriptionApiFailure {
  RemoteRejected(Map<String, String> fieldErrors, {this.detail})
    : fieldErrors = Map.unmodifiable(fieldErrors);

  /// Pesan server per kolom, misalnya `{'reminderDaysBefore': '...'}`.
  final Map<String, String> fieldErrors;

  /// `detail` ProblemDetail; untuk debug.
  final String? detail;

  @override
  String toString() => 'RemoteRejected($fieldErrors, detail: $detail)';
}

/// 401 `UNAUTHORIZED`: token ditolak. `AuthInterceptor` sudah melaporkannya
/// ke `SessionRejectionSignal`; putaran sinkronisasi cukup berhenti.
final class RemoteSessionExpired extends SubscriptionApiFailure {
  const RemoteSessionExpired();

  @override
  String toString() => 'RemoteSessionExpired()';
}

/// Server mati, tidak tersambung, atau timeout. [reason] untuk debug.
final class RemoteUnreachable extends SubscriptionApiFailure {
  const RemoteUnreachable(this.reason, {this.requestNotSent = false});

  final String reason;

  /// Lihat `ApiUnreachable.requestNotSent`: `true` hanya bila request pasti
  /// belum sampai ke server.
  final bool requestNotSent;

  @override
  String toString() =>
      'RemoteUnreachable($reason${requestNotSent ? ', belum terkirim' : ''})';
}

/// 5xx dari server.
final class RemoteServerError extends SubscriptionApiFailure {
  const RemoteServerError(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'RemoteServerError($statusCode)';
}

/// Selain di atas: status atau `code` yang tidak dikenal (termasuk 404 tanpa
/// `code` dan 400 `MALFORMED_REQUEST`), jawaban 2xx yang tidak sesuai
/// kontrak, request dibatalkan, atau sertifikat ditolak. Tidak mengubah data
/// lokal; dicoba lagi di putaran berikutnya. [reason] untuk debug.
final class RemoteUnexpected extends SubscriptionApiFailure {
  const RemoteUnexpected(this.reason);

  final String reason;

  @override
  String toString() => 'RemoteUnexpected($reason)';
}
