import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';

// Tugas P.1.3: nama tampilan di AuthSession (US-17 PR-2, architecture.md
// 7.5.5). copyWith memakai `String? Function()?` supaya nama bisa dihapus.
void main() {
  const session = AuthSession(
    accessToken: 'rahasia-123',
    userId: 7,
    email: 'hafiz@example.com',
    displayName: 'Hafiz',
  );

  test('bawaan constructor: nama null', () {
    const noName = AuthSession(accessToken: 't', userId: 1, email: 'a@b.c');
    expect(noName.displayName, isNull);
  });

  test('copyWith: tanpa parameter nama → nama tetap', () {
    expect(session.copyWith().displayName, 'Hafiz');
    expect(session.copyWith(email: 'baru@example.com').displayName, 'Hafiz');
  });

  test('copyWith: () => null menghapus nama', () {
    expect(session.copyWith(displayName: () => null).displayName, isNull);
  });

  test('copyWith: () => teks mengganti nama', () {
    expect(session.copyWith(displayName: () => 'Budi').displayName, 'Budi');
  });

  test('== dan hashCode ikut membandingkan nama', () {
    const same = AuthSession(
      accessToken: 'rahasia-123',
      userId: 7,
      email: 'hafiz@example.com',
      displayName: 'Hafiz',
    );
    expect(session, same);
    expect(session.hashCode, same.hashCode);
    expect(session, isNot(session.copyWith(displayName: () => null)));
    expect(session, isNot(session.copyWith(displayName: () => 'Budi')));
  });

  test('toString tidak mencetak token maupun nama', () {
    expect(session.toString(), isNot(contains('rahasia-123')));
    expect(session.toString(), isNot(contains('Hafiz')));
  });
}
