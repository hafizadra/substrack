import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/api/api_client.dart';
import 'package:subscription_tracker/data/api/auth_interceptor.dart';
import 'package:subscription_tracker/data/api/subscription_api.dart';
import 'package:subscription_tracker/data/api/subscription_api_failure.dart';
import 'package:subscription_tracker/data/api/subscription_dto.dart';

import '../../fakes/fake_subscription_server.dart';
import '../../fakes/fake_token_storage.dart';
import '../../fakes/subscription_examples.dart';
import '../../helpers/test_providers.dart';

// Tugas B.3.3: server palsu yang dipakai test sinkronisasi menjawab seperti
// kontrak `substrack-api` yang diuji live di B.3.2, lewat SubscriptionApi
// asli.

void main() {
  late FakeSubscriptionServer server;
  late SubscriptionApi api;

  setUp(() {
    server = FakeSubscriptionServer();
    final client = ApiClient('http://server.test', adapter: server);
    client.dio.interceptors.add(
      AuthInterceptor(FakeTokenStorage(testSession), (_) {}),
    );
    api = SubscriptionApi(client);
  });

  SubscriptionDto netflix({String clientRef = 'ref-netflix', int? price}) {
    final json = {
      // Diabaikan POST (`toCreateJson` tidak mengirim id dan version).
      'id': 0,
      'version': 0,
      for (final key in SubscriptionDto.dataKeys) key: null,
      'isConverted': false,
      ...jsonDecode(exampleBulanan) as Map<String, Object?>,
      'clientRef': clientRef,
      'priceIdr': ?price,
    };
    return SubscriptionDto.fromJson(json);
  }

  Future<SubscriptionApiFailure> failure(Future<Object?> request) async {
    try {
      await request;
    } on SubscriptionApiFailure catch (e) {
      return e;
    }
    fail('Request seharusnya gagal');
  }

  test(
    'POST 201 lalu POST clientRef sama 200 dengan isi tersimpan (SY-3)',
    () async {
      final first = await api.create(netflix());
      final again = await api.create(netflix(price: 99999));

      expect(first.created, isTrue);
      expect(first.subscription.version, 0);
      expect(again.created, isFalse);
      expect(again.subscription.remoteId, first.subscription.remoteId);
      expect(again.subscription.priceIdr, 54990);
      expect(server.rows, hasLength(1));
    },
  );

  test('PUT: version naik; version lama → 409; tidak ada → 404', () async {
    final created = (await api.create(netflix())).subscription;
    final updated = await api.update(created);

    expect(updated.version, 1);
    expect(await failure(api.update(created)), isA<RemoteConflict>());
    server.rows.clear();
    expect(await failure(api.update(updated)), isA<RemoteNotFound>());
  });

  test('GET satu, DELETE 204 lalu 404', () async {
    final created = (await api.create(netflix())).subscription;
    final id = created.remoteId!;

    expect(await api.fetchOne(id), created);
    await api.delete(id);
    expect(await failure(api.delete(id)), isA<RemoteNotFound>());
    expect(await failure(api.fetchOne(id)), isA<RemoteNotFound>());
  });

  test('400 VALIDATION memakai aturan server', () async {
    final bad = SubscriptionDto.fromJson({
      'id': 0,
      'version': 0,
      ...netflix().toCreateJson(),
      'billingPeriod': 'WEEKLY',
      'billingDay': 3,
      'reminderDaysBefore': 7,
    });

    final result = await failure(api.create(bad));

    expect(result, isA<RemoteRejected>());
    expect(
      (result as RemoteRejected).fieldErrors,
      contains('reminderDaysBefore'),
    );
  });

  test('nama disimpan setelah trim Java', () async {
    final padded = SubscriptionDto.fromJson({
      'id': 0,
      'version': 0,
      ...netflix().toCreateJson(),
      'name': ' Netflix\u0007',
    });

    expect((await api.create(padded)).subscription.name, 'Netflix');
  });

  test('401, 5xx, dan offline (belum terkirim)', () async {
    server.unauthorized = true;
    expect(await failure(api.fetchAll()), isA<RemoteSessionExpired>());
    server
      ..unauthorized = false
      ..serverError = true;
    expect(await failure(api.fetchAll()), isA<RemoteServerError>());
    server
      ..serverError = false
      ..offline = true;
    final offline = await failure(api.fetchAll());
    expect(offline, isA<RemoteUnreachable>());
    expect((offline as RemoteUnreachable).requestNotSent, isTrue);
  });

  test('jawaban hilang: diproses server, mungkin terkirim', () async {
    server.swallowResponseOf.add('POST');

    final lost = await failure(api.create(netflix()));

    expect(lost, isA<RemoteUnreachable>());
    expect((lost as RemoteUnreachable).requestNotSent, isFalse);
    expect(server.rows, hasLength(1));
  });
}
