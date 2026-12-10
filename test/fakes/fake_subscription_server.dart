import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:subscription_tracker/data/api/subscription_dto.dart';

import 'subscription_server_rules.dart';

/// Server `substrack-api` palsu untuk endpoint langganan (tugas B.3.3),
/// dipasang sebagai pengganti jaringan Dio. Menerapkan aturan server yang
/// dipakai petugas sinkronisasi:
///
/// - POST: aturan dulu (400), lalu `clientRef` yang sudah ada → 200 dengan
///   isi yang tersimpan (isi request diabaikan), selain itu 201, version 0.
/// - PUT: 404 bila tidak ada, aturan (400), version lama → 409, selain itu
///   version + 1.
/// - DELETE: 204 / 404. GET satu: 200 / 404.
/// - Nama disimpan setelah `String.trim()` Java.
/// - 401 `UNAUTHORIZED` bila token bukan [acceptedToken] atau [unauthorized].
///
/// Berbeda dengan `FakeHttpAdapter`, jawabannya async, sehingga request bisa
/// ditahan di tengah jalan lewat [hold] (untuk test perubahan bersamaan, R7).
class FakeSubscriptionServer implements HttpClientAdapter {
  FakeSubscriptionServer({this.acceptedToken = 'token-test'});

  /// Token yang diterima; sama dengan `testSession` di helper test.
  final String acceptedToken;

  /// Langganan tersimpan, per `id` server, dalam bentuk JSON jawaban.
  final rows = <int, Map<String, Object?>>{};
  var _nextId = 1;

  /// Setiap request yang masuk, misalnya `POST /subscriptions`.
  final requests = <String>[];

  /// Body setiap request yang membawa body, berurutan.
  final bodies = <Map<String, Object?>>[];

  /// Semua request gagal seperti koneksi ditolak (belum terkirim).
  bool offline = false;

  /// Semua request dijawab 401 `UNAUTHORIZED`.
  bool unauthorized = false;

  /// Semua request dijawab 500.
  bool serverError = false;

  /// Request berikutnya dengan method ini diproses server, lalu jawabannya
  /// hilang (timeout menunggu jawaban), misalnya `'POST'` untuk SY-3.
  final swallowResponseOf = <String>{};

  final _holds = <String, RequestHold>{};

  /// Menahan request berikutnya dengan [method] (`'POST'`, `'PUT'`, `'GET'`,
  /// `'DELETE'`) sebelum diproses server, sampai [RequestHold.release].
  RequestHold hold(String method) => _holds[method] = RequestHold();

  /// "Perangkat lain" mengubah langganan [id] di server: version naik.
  void editOnServer(int id, Map<String, Object?> changes) {
    final row = rows[id];
    if (row == null) throw StateError('Tidak ada langganan $id di server');
    row
      ..addAll(changes)
      ..['version'] = (row['version'] as int) + 1;
  }

  /// "Perangkat lain" menyimpan ulang tanpa perubahan: version naik saja.
  void touchOnServer(int id) => editOnServer(id, const {});

  /// "Perangkat lain" menambah langganan (B.3.4): [data] berisi kolom
  /// [SubscriptionDto.dataKeys] dalam bentuk JSON. Mengembalikan `id`
  /// server; version 0.
  int addOnServer(Map<String, Object?> data, {required String clientRef}) {
    final id = _nextId++;
    rows[id] = _stored(data)
      ..['id'] = id
      ..['clientRef'] = clientRef
      ..['version'] = 0;
    return id;
  }

  /// "Perangkat lain" menghapus langganan [id] (B.3.4).
  void deleteOnServer(int id) {
    if (rows.remove(id) == null) {
      throw StateError('Tidak ada langganan $id di server');
    }
  }

  /// Database server dibuat ulang (B.3.4): semua langganan hilang dan `id`
  /// mulai lagi dari 1, seperti `TRUNCATE` di MySQL.
  void recreateDatabase() {
    rows.clear();
    _nextId = 1;
  }

  /// Bila diisi, `GET /subscriptions` (daftar) dijawab apa adanya dengan
  /// [listResponse] (B.3.4), misalnya JSON terpotong atau halaman HTML.
  ({int status, String body, String contentType})? listResponse;

  /// Langganan [id] di server sebagai DTO.
  SubscriptionDto dtoOf(int id) => SubscriptionDto.fromJson(rows[id]);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final method = options.method;
    final path = options.uri.path.replaceFirst('/api/v1', '');
    requests.add('$method $path');
    final body = switch (options.data) {
      final Map<String, Object?> map => map,
      _ => null,
    };
    if (body != null) bodies.add(Map.of(body));

    if (_holds.remove(method) case final hold?) {
      hold._reached.complete();
      await hold._released.future;
    }
    if (offline) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'Connection refused',
        error: const SocketException('Connection refused'),
      );
    }
    if ((method, path, listResponse) case (
      'GET',
      '/subscriptions',
      final override?,
    )) {
      return ResponseBody.fromString(
        override.body,
        override.status,
        headers: {
          Headers.contentTypeHeader: [override.contentType],
        },
      );
    }
    final (status, json) = _handle(method, path, options, body);
    if (swallowResponseOf.remove(method)) {
      throw DioException.receiveTimeout(
        timeout: const Duration(seconds: 10),
        requestOptions: options,
      );
    }
    return ResponseBody.fromString(
      json == null ? '' : jsonEncode(json),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  (int, Object?) _handle(
    String method,
    String path,
    RequestOptions options,
    Map<String, Object?>? body,
  ) {
    if (unauthorized ||
        options.headers['Authorization'] != 'Bearer $acceptedToken') {
      return (401, _problem(401, 'UNAUTHORIZED'));
    }
    if (serverError) return (500, _problem(500, 'INTERNAL'));
    final segments = path.split('/').where((s) => s.isNotEmpty).toList();
    final id = segments.length == 2 ? int.tryParse(segments[1]) : null;
    return switch ((method, id)) {
      ('GET', null) => (200, [for (final row in rows.values) row]),
      ('GET', final int id) => _get(id),
      ('POST', null) => _create(body ?? const {}),
      ('PUT', final int id) => _update(id, body ?? const {}),
      ('DELETE', final int id) =>
        rows.remove(id) == null ? _notFound() : (204, null),
      _ => (405, _problem(405, 'METHOD_NOT_ALLOWED')),
    };
  }

  (int, Object?) _get(int id) => switch (rows[id]) {
    final row? => (200, row),
    null => _notFound(),
  };

  (int, Object?) _create(Map<String, Object?> body) {
    final errors = serverRuleViolations(body);
    if (errors.isNotEmpty) return _invalid(errors);
    final clientRef = body['clientRef'];
    for (final row in rows.values) {
      if (row['clientRef'] == clientRef) return (200, row);
    }
    final id = _nextId++;
    final row = _stored(body)
      ..['id'] = id
      ..['clientRef'] = clientRef
      ..['version'] = 0;
    rows[id] = row;
    return (201, row);
  }

  (int, Object?) _update(int id, Map<String, Object?> body) {
    final errors = serverRuleViolations(body, forUpdate: true);
    if (errors.isNotEmpty) return _invalid(errors);
    final existing = rows[id];
    if (existing == null) return _notFound();
    if (body['version'] != existing['version']) {
      return (409, _problem(409, 'SUBSCRIPTION_CONFLICT'));
    }
    final row = _stored(body)
      ..['id'] = id
      ..['clientRef'] = existing['clientRef']
      ..['version'] = (existing['version'] as int) + 1;
    rows[id] = row;
    return (200, row);
  }

  /// Kolom data seperti disimpan server, ditambah timestamp jawaban.
  Map<String, Object?> _stored(Map<String, Object?> body) => {
    for (final key in SubscriptionDto.dataKeys) key: body[key],
    'name': _javaTrim(body['name'] as String),
    'createdAt': '2026-12-10T09:00:00Z',
    'updatedAt': '2026-12-10T09:00:00Z',
  };

  (int, Object?) _notFound() => (404, _problem(404, 'SUBSCRIPTION_NOT_FOUND'));

  (int, Object?) _invalid(Map<String, String> errors) =>
      (400, _problem(400, 'VALIDATION', errors));

  Map<String, Object?> _problem(
    int status,
    String code, [
    Map<String, String>? errors,
  ]) => {
    'status': status,
    'title': 'Error',
    'detail': 'Detail dari server palsu',
    'code': code,
    'errors': ?errors,
  };

  static String _javaTrim(String value) {
    var start = 0;
    var end = value.length;
    while (start < end && value.codeUnitAt(start) <= 0x20) {
      start++;
    }
    while (end > start && value.codeUnitAt(end - 1) <= 0x20) {
      end--;
    }
    return value.substring(start, end);
  }

  @override
  void close({bool force = false}) {}
}

/// Request yang ditahan [FakeSubscriptionServer.hold].
class RequestHold {
  final _reached = Completer<void>();
  final _released = Completer<void>();

  /// Selesai saat request sampai di server (sebelum diproses).
  Future<void> get reached => _reached.future;

  /// Melanjutkan request yang ditahan.
  void release() => _released.complete();
}
