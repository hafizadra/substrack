import 'package:flutter_test/flutter_test.dart';

import '../../fakes/fake_subscription_server.dart';
import '../../fakes/sync_dtos.dart';

// Tugas B.3.4: helper "perangkat lain" di server palsu.

void main() {
  late FakeSubscriptionServer server;

  setUp(() => server = FakeSubscriptionServer());

  test('addOnServer: id berurutan, version 0, nama di-trim', () {
    final first = server.addOnServer(
      dataJson(serverDto(id: 0, clientRef: 'a', name: ' Netflix ')),
      clientRef: 'a',
    );
    final second = server.addOnServer(
      dataJson(serverDto(id: 0, clientRef: 'b')),
      clientRef: 'b',
    );

    expect([first, second], [1, 2]);
    expect(server.rows[1]!['version'], 0);
    expect(server.rows[1]!['clientRef'], 'a');
    expect(server.dtoOf(1).name, 'Netflix');
  });

  test('deleteOnServer: hilang; id yang tidak ada melempar', () {
    final id = server.addOnServer(
      dataJson(serverDto(id: 0, clientRef: 'a')),
      clientRef: 'a',
    );

    server.deleteOnServer(id);

    expect(server.rows, isEmpty);
    expect(() => server.deleteOnServer(id), throwsStateError);
  });

  test('recreateDatabase: kosong dan id mulai lagi dari 1', () {
    server
      ..addOnServer(dataJson(serverDto(id: 0, clientRef: 'a')), clientRef: 'a')
      ..addOnServer(dataJson(serverDto(id: 0, clientRef: 'b')), clientRef: 'b')
      ..recreateDatabase();

    expect(server.rows, isEmpty);
    expect(
      server.addOnServer(
        dataJson(serverDto(id: 0, clientRef: 'c')),
        clientRef: 'c',
      ),
      1,
    );
  });
}
