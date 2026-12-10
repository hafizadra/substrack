import 'package:dio/dio.dart';

import 'api_client.dart';
import 'api_error.dart';
import 'subscription_api_failure.dart';
import 'subscription_dto.dart';

/// Endpoint langganan `substrack-api` (tugas B.3.2, architecture.md 7.4).
///
/// Memakai [ApiClient] yang sama dengan login, jadi token dan aturan 401
/// `AuthInterceptor` berlaku tanpa perubahan. Semua kegagalan dilempar
/// sebagai [SubscriptionApiFailure]; jawaban 2xx yang tidak sesuai kontrak
/// menjadi [RemoteUnexpected].
class SubscriptionApi {
  SubscriptionApi(this._client);

  final ApiClient _client;

  /// Path relatif terhadap `/api/v1`.
  static const path = '/subscriptions';

  /// `GET /subscriptions`: semua langganan akun ini.
  ///
  /// Bila **satu** item saja tidak terbaca, seluruh daftar ditolak. Daftar
  /// yang terbaca sebagian akan membuat pull (B.3.4) menganggap item yang
  /// hilang sudah dihapus di server, lalu menghapusnya dari HP (7.4.7).
  Future<List<SubscriptionDto>> fetchAll() async {
    final response = await _send(() => _client.dio.get<Object?>(path));
    _expectStatus(response, const {200});
    final body = response.data;
    if (body is! List) {
      throw const RemoteUnexpected('Daftar langganan bukan array JSON');
    }
    return _parse(
      () => [for (final item in body) SubscriptionDto.fromJson(item)],
    );
  }

  /// `GET /subscriptions/{remoteId}`: dipakai saat PUT dijawab 409, untuk
  /// membandingkan isi server dengan isi lokal (7.4.4 no. 1).
  Future<SubscriptionDto> fetchOne(int remoteId) async {
    final response = await _send(
      () => _client.dio.get<Object?>('$path/$remoteId'),
    );
    _expectStatus(response, const {200});
    return _expectRemoteId(
      _parse(() => SubscriptionDto.fromJson(response.data)),
      remoteId,
    );
  }

  /// `POST /subscriptions` dengan `clientRef` dari [subscription].
  ///
  /// `created` = `true` untuk 201 (langganan baru). `false` untuk 200:
  /// `clientRef` ini sudah pernah tersimpan (POST sebelumnya sampai tetapi
  /// jawabannya hilang, SY-3). Isi request diabaikan server, jadi yang
  /// dikembalikan adalah data yang tersimpan di server, bukan isi lokal.
  Future<({SubscriptionDto subscription, bool created})> create(
    SubscriptionDto subscription,
  ) async {
    final response = await _send(
      () => _client.dio.post<Object?>(path, data: subscription.toCreateJson()),
    );
    _expectStatus(response, const {200, 201});
    final saved = _parse(() => SubscriptionDto.fromJson(response.data));
    if (saved.clientRef != subscription.clientRef) {
      throw const RemoteUnexpected('clientRef jawaban POST tidak sama');
    }
    return (subscription: saved, created: response.statusCode == 201);
  }

  /// `PUT /subscriptions/{remoteId}` dengan isi lengkap dan `version` dari
  /// [subscription]. Melempar [ArgumentError] bila `remoteId` atau `version`
  /// belum ada (baris yang belum pernah terkirim tidak bisa di-PUT).
  Future<SubscriptionDto> update(SubscriptionDto subscription) async {
    final remoteId = subscription.remoteId;
    if (remoteId == null || subscription.version == null) {
      throw ArgumentError.value(
        subscription,
        'subscription',
        'PUT butuh remoteId dan version',
      );
    }
    final body = subscription.toUpdateJson();
    final response = await _send(
      () => _client.dio.put<Object?>('$path/$remoteId', data: body),
    );
    _expectStatus(response, const {200});
    return _expectRemoteId(
      _parse(() => SubscriptionDto.fromJson(response.data)),
      remoteId,
    );
  }

  /// `DELETE /subscriptions/{remoteId}`. Server menjawab 204 tanpa body.
  Future<void> delete(int remoteId) async {
    final response = await _send(
      () => _client.dio.delete<Object?>('$path/$remoteId'),
    );
    _expectStatus(response, const {204});
  }

  Future<Response<Object?>> _send(
    Future<Response<Object?>> Function() request,
  ) async {
    try {
      return await request();
    } on DioException catch (e) {
      throw SubscriptionApiFailure.fromApiError(ApiError.fromDioException(e));
    }
  }

  /// Status 2xx di luar [allowed] (misalnya 202) bukan bagian kontrak.
  static void _expectStatus(Response<Object?> response, Set<int> allowed) {
    if (!allowed.contains(response.statusCode)) {
      throw RemoteUnexpected('Status ${response.statusCode} tidak diharapkan');
    }
  }

  /// Body 2xx yang tidak sesuai kontrak, misalnya halaman login Wi-Fi publik
  /// yang menjawab 200 HTML.
  static T _parse<T>(T Function() parse) {
    try {
      return parse();
    } on FormatException catch (e) {
      throw RemoteUnexpected('Jawaban tidak sesuai kontrak: ${e.message}');
    }
  }

  static SubscriptionDto _expectRemoteId(SubscriptionDto dto, int remoteId) {
    if (dto.remoteId != remoteId) {
      throw const RemoteUnexpected('id jawaban tidak sama dengan yang diminta');
    }
    return dto;
  }
}
