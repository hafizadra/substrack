import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';

// Tugas B.2.3: model sesi masuk (US-01, architecture.md 7.3).
void main() {
  const session = AuthSession(
    accessToken: 'rahasia-123',
    userId: 7,
    email: 'hafiz@example.com',
  );

  test('copyWith mengganti kolom yang diberi saja', () {
    final changed = session.copyWith(email: 'baru@example.com');
    expect(changed.email, 'baru@example.com');
    expect(changed.accessToken, 'rahasia-123');
    expect(changed.userId, 7);
    expect(session.copyWith(), session);
  });

  test('sama bila semua kolom sama', () {
    const other = AuthSession(
      accessToken: 'rahasia-123',
      userId: 7,
      email: 'hafiz@example.com',
    );
    expect(session, other);
    expect(session.hashCode, other.hashCode);
    expect(session, isNot(session.copyWith(accessToken: 'lain')));
    expect(session, isNot(session.copyWith(userId: 8)));
  });

  test('toString tidak mencetak token', () {
    expect(session.toString(), isNot(contains('rahasia-123')));
    expect(session.toString(), contains('hafiz@example.com'));
  });
}
