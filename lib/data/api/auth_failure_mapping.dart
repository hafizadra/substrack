import '../../domain/models/auth_failure.dart';
import 'api_error.dart';

/// Menerjemahkan [ApiError] menjadi [AuthFailure] (tugas B.2.2,
/// architecture.md 7.2).
///
/// Yang dicocokkan adalah pasangan status + `code`, bukan salah satunya,
/// sehingga 401 hanya berarti "keluar" bila `code`-nya `UNAUTHORIZED`.
/// Pasangan yang tidak cocok jatuh ke aturan status: 5xx → [ServerFailure],
/// selain itu [UnexpectedFailure].
AuthFailure authFailureFrom(ApiError error) => switch (error) {
  ApiUnreachable() => const ServerUnreachable(),
  ApiProblem(statusCode: 409, code: 'EMAIL_TAKEN') => const EmailTaken(),
  ApiProblem(statusCode: 401, code: 'INVALID_CREDENTIALS') =>
    const InvalidCredentials(),
  ApiProblem(statusCode: 401, code: 'UNAUTHORIZED') => const SessionExpired(),
  ApiProblem(statusCode: 400, code: 'VALIDATION', :final fieldErrors) =>
    ValidationFailed(fieldErrors),
  ApiProblem(:final statusCode) when statusCode >= 500 && statusCode < 600 =>
    const ServerFailure(),
  ApiProblem(:final statusCode, :final code) => UnexpectedFailure(
    'HTTP $statusCode, code: ${code ?? '-'}',
  ),
  ApiInvalidResponse(:final cause) => UnexpectedFailure(
    'Jawaban tidak terbaca: $cause',
  ),
  ApiCancelled() => const UnexpectedFailure('Permintaan dibatalkan'),
  ApiBadCertificate() => const UnexpectedFailure('Sertifikat ditolak'),
};
