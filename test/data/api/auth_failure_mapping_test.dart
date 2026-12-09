import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/api/api_error.dart';
import 'package:subscription_tracker/data/api/auth_failure_mapping.dart';
import 'package:subscription_tracker/domain/models/auth_failure.dart';

// Tugas B.2.2: ApiError → AuthFailure (US-01, architecture.md 7.2).
// Pasangan status + code yang dicocokkan, bukan status saja.
void main() {
  AuthFailure fromProblem(
    int status, [
    String? code,
    Map<String, String> fieldErrors = const {},
  ]) => authFailureFrom(
    ApiProblem(statusCode: status, code: code, fieldErrors: fieldErrors),
  );

  group('code yang dikenal', () {
    test('409 EMAIL_TAKEN → EmailTaken', () {
      expect(fromProblem(409, 'EMAIL_TAKEN'), const EmailTaken());
    });

    test('401 INVALID_CREDENTIALS → InvalidCredentials', () {
      expect(
        fromProblem(401, 'INVALID_CREDENTIALS'),
        const InvalidCredentials(),
      );
    });

    test('401 UNAUTHORIZED → SessionExpired', () {
      expect(fromProblem(401, 'UNAUTHORIZED'), const SessionExpired());
    });

    test('400 VALIDATION + errors → ValidationFailed per kolom', () {
      expect(
        fromProblem(400, 'VALIDATION', {
          'email': 'Format email tidak valid',
          'password': 'Password maksimal 72 byte',
        }),
        ValidationFailed({
          'email': 'Format email tidak valid',
          'password': 'Password maksimal 72 byte',
        }),
      );
    });

    test('400 VALIDATION tanpa errors → ValidationFailed kosong', () {
      final failure = fromProblem(400, 'VALIDATION');
      expect(failure, ValidationFailed());
      expect((failure as ValidationFailed).fieldErrors, isEmpty);
    });
  });

  group('401 hanya mengeluarkan bila code UNAUTHORIZED', () {
    test('401 tanpa code → UnexpectedFailure, bukan SessionExpired', () {
      expect(fromProblem(401), isA<UnexpectedFailure>());
    });

    test('401 dengan code milik status lain → UnexpectedFailure', () {
      expect(fromProblem(401, 'EMAIL_TAKEN'), isA<UnexpectedFailure>());
    });
  });

  group('pasangan tidak cocok jatuh ke aturan status', () {
    test('400 MALFORMED_REQUEST → UnexpectedFailure', () {
      expect(fromProblem(400, 'MALFORMED_REQUEST'), isA<UnexpectedFailure>());
    });

    test('409 dengan code tidak dikenal → UnexpectedFailure', () {
      expect(
        fromProblem(409, 'SUBSCRIPTION_CONFLICT'),
        isA<UnexpectedFailure>(),
      );
    });

    test('404 tanpa code (port dipakai aplikasi lain) → UnexpectedFailure', () {
      expect(fromProblem(404), isA<UnexpectedFailure>());
    });

    test('418 dengan code tidak dikenal → UnexpectedFailure', () {
      expect(fromProblem(418, 'TEAPOT'), isA<UnexpectedFailure>());
    });

    test('debugInfo memuat status dan code', () {
      expect(
        fromProblem(418, 'TEAPOT'),
        const UnexpectedFailure('HTTP 418, code: TEAPOT'),
      );
    });
  });

  group('5xx → ServerFailure', () {
    test('500 INTERNAL_ERROR', () {
      expect(fromProblem(500, 'INTERNAL_ERROR'), const ServerFailure());
    });

    test('502 HTML dari proxy (tanpa code)', () {
      expect(fromProblem(502), const ServerFailure());
    });

    test('500 dengan code yang dikenal tetap ServerFailure', () {
      expect(fromProblem(500, 'EMAIL_TAKEN'), const ServerFailure());
    });
  });

  group('kegagalan tanpa jawaban server', () {
    test('ApiUnreachable → ServerUnreachable', () {
      expect(
        authFailureFrom(const ApiUnreachable('connectionError')),
        const ServerUnreachable(),
      );
    });

    test('ApiInvalidResponse → UnexpectedFailure', () {
      expect(
        authFailureFrom(const ApiInvalidResponse(FormatException('rusak'))),
        isA<UnexpectedFailure>(),
      );
    });

    test('ApiCancelled → UnexpectedFailure', () {
      expect(authFailureFrom(const ApiCancelled()), isA<UnexpectedFailure>());
    });

    test('ApiBadCertificate → UnexpectedFailure, bukan ServerUnreachable', () {
      expect(
        authFailureFrom(const ApiBadCertificate()),
        isA<UnexpectedFailure>(),
      );
    });
  });
}
