import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/services/subscription_sync_service.dart';
import 'package:subscription_tracker/domain/models/auth_failure.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/ui/auth/view_models/auth_session_view_model.dart';
import 'package:subscription_tracker/ui/profile/view_models/change_password_view_model.dart';
import 'package:subscription_tracker/ui/profile/view_models/profile_form_state.dart';

import '../../fakes/fake_subscription_server.dart';
import '../../helpers/test_providers.dart';

// Tugas P.1.4, risiko R6 (US-17 PR-8, architecture.md 7.5.6): HP yang
// mengganti password tidak ikut keluar walaupun sinkronisasi berjalan.
//
// Memakai RemoteAuthRepository, AuthInterceptor, AuthSessionNotifier, dan
// SubscriptionSyncService asli. Server palsu mencabut token lama begitu
// ganti password tersimpan; gate menahan jawabannya, yaitu jendela
// berbahaya antara "server sudah mencabut" dan "HP sudah menyimpan token
// baru".
void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  late _PasswordServer server;
  late ProviderContainer container;

  setUp(() async {
    server = _PasswordServer(FakeSubscriptionServer());
    container = createTestContainer(httpAdapter: server);
    addTearDown(container.dispose);
    // Sudah masuk dengan testSession ('token-test'); pendengar sinyal 401
    // terpasang.
    await container.read(authSessionProvider.future);
    container.listen(changePasswordViewModelProvider, (_, _) {});
  });

  SubscriptionSyncService sync() =>
      container.read(subscriptionSyncServiceProvider);
  ChangePasswordViewModel viewModel() =>
      container.read(changePasswordViewModelProvider.notifier);
  String? token() => container.read(authSessionProvider).value?.accessToken;

  Future<void> add(String name) => container
      .read(subscriptionRepositoryProvider)
      .add(
        Subscription(
          name: name,
          priceIdr: 54990,
          billingPeriod: BillingPeriod.monthly,
          billingDay: 15,
          nextPaymentDate: DateTime.utc(2030, 1, 15),
          status: SubscriptionStatus.active,
          statusChangedAt: DateTime.utc(2026, 12, 1),
          createdAt: DateTime(2000),
          updatedAt: DateTime(2000),
        ),
      );

  Future<ProfileSubmitResult> submit() {
    viewModel()
      ..currentPasswordChanged('lama1234')
      ..newPasswordChanged('baru12345');
    return viewModel().submit();
  }

  test('kontrol tanpa tahanan: sinkron di jendela berbahaya → 401 dan HP '
      'ikut keluar (bahaya yang dicegah R6)', () async {
    final gate = server.holdPasswordResponse();
    final change = container
        .read(authRepositoryProvider)
        .changePassword(currentPassword: 'lama1234', newPassword: 'baru12345');
    await gate.reached;

    await add('Netflix');
    await sync().syncAndPull();
    await pumpEventQueue();

    expect(server.rejected, isNotEmpty);
    expect(container.read(authSessionProvider).value, isNull);
    expect(
      container.read(sessionNoticeProvider),
      const SessionExpired().message,
    );
    gate.release();
    await change.then<void>((_) {}, onError: (Object _) {});
  });

  test('PR-8: pemicu sinkron di jendela berbahaya ditahan; setelah selesai '
      'tetap masuk dengan token baru, tanpa "Sesi berakhir"', () async {
    final gate = server.holdPasswordResponse();
    final pending = submit();
    await gate.reached;

    await add('Netflix');
    final report = await sync().syncAndPull();
    expect(report.stoppedBy, SyncStop.paused);
    expect(server.subscriptions.requests, isEmpty);

    gate.release();
    expect(await pending, ProfileSubmitResult.saved);
    expect(token(), 'token-baru');
    expect(sync().isPaused, isFalse);

    // Putaran berikutnya memakai token baru dan diterima.
    final next = await sync().syncAndPull();
    expect(next.stoppedBy, isNull);
    expect(server.subscriptions.requests, [
      'POST /subscriptions',
      'GET /subscriptions',
    ]);
    await pumpEventQueue();
    expect(server.rejected, isEmpty);
    expect(container.read(sessionNoticeProvider), isNull);
    expect(token(), 'token-baru');
  });

  test('PR-8: putaran yang sedang berjalan saat Simpan ditekan ditunggu '
      'selesai dulu, baru password dikirim', () async {
    await add('Netflix');
    await add('Spotify');
    final hold = server.subscriptions.hold('POST');
    final round = sync().syncAndPull();
    await hold.reached;

    final pending = submit();
    await pumpEventQueue();
    expect(server.passwordRequests, 0, reason: 'putaran masih berjalan');

    hold.release();
    expect(await pending, ProfileSubmitResult.saved);
    expect((await round).stoppedBy, SyncStop.paused);
    expect(server.passwordRequests, 1);
    // Request dengan token lama selesai sebelum token dicabut.
    expect(server.subscriptions.requests, ['POST /subscriptions']);
    await pumpEventQueue();
    expect(server.rejected, isEmpty);
    expect(token(), 'token-baru');
    expect(container.read(sessionNoticeProvider), isNull);
  });

  test('jawaban hilang setelah server menyimpan (batasan yang diterima): '
      'pesan "Tidak dapat memastikan…", lalu request berikutnya 401 → keluar '
      'dengan pemberitahuan, data tetap', () async {
    server.swallowPasswordResponse = true;
    await add('Netflix');

    expect(await submit(), ProfileSubmitResult.failed);
    expect(
      container.read(changePasswordViewModelProvider).formError,
      endsWith(passwordUncertainMessage),
    );
    expect(sync().isPaused, isFalse);

    await sync().syncAndPull();
    await pumpEventQueue();

    expect(server.rejected, isNotEmpty);
    expect(container.read(authSessionProvider).value, isNull);
    expect(
      container.read(sessionNoticeProvider),
      const SessionExpired().message,
    );
    final rows = await container
        .read(subscriptionRepositoryProvider)
        .watchAll()
        .first;
    expect(rows.map((s) => s.name), ['Netflix']);
  });
}

/// Server palsu: `PUT /auth/me/password` ditambah [subscriptions].
///
/// Begitu ganti password tersimpan, `token-test` dicabut (401
/// `UNAUTHORIZED`) dan `token-baru` berlaku. Request dengan `token-baru`
/// diteruskan ke [subscriptions] sebagai `token-test`, karena server
/// langganan palsu hanya mengenal satu token.
class _PasswordServer implements HttpClientAdapter {
  _PasswordServer(this.subscriptions);

  final FakeSubscriptionServer subscriptions;

  static const _oldToken = 'Bearer token-test';
  static const _newToken = 'Bearer token-baru';

  var passwordRequests = 0;
  var _revoked = false;

  /// Request yang dijawab 401 karena token lama sudah dicabut.
  final rejected = <String>[];

  /// Server menyimpan ganti password lalu jawabannya hilang (timeout).
  bool swallowPasswordResponse = false;

  _ResponseHold? _responseHold;

  /// Menahan jawaban ganti password **setelah** server menyimpannya.
  _ResponseHold holdPasswordResponse() => _responseHold = _ResponseHold();

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.uri.path.replaceFirst('/api/v1', '');
    final auth = options.headers['Authorization'];
    if (path == '/auth/me/password') {
      passwordRequests++;
      if (auth != _oldToken) return _json(401, _unauthorized);
      _revoked = true;
      if (_responseHold case final hold?) {
        _responseHold = null;
        hold._reached.complete();
        await hold._released.future;
      }
      if (swallowPasswordResponse) {
        throw DioException.receiveTimeout(
          timeout: const Duration(seconds: 10),
          requestOptions: options,
        );
      }
      return _json(200, {
        'accessToken': 'token-baru',
        'tokenType': 'Bearer',
        'user': _user,
      });
    }
    if (auth == _oldToken && _revoked) {
      rejected.add('${options.method} $path');
      return _json(401, _unauthorized);
    }
    // Pemeriksaan sesi saat aplikasi dibuka (B.2.8).
    if (path == '/auth/me') return _json(200, _user);
    if (auth == _newToken) options.headers['Authorization'] = _oldToken;
    return subscriptions.fetch(options, requestStream, cancelFuture);
  }

  static const _user = {
    'id': 1,
    'email': 'pengguna@test.com',
    'displayName': null,
  };

  static const _unauthorized = {
    'status': 401,
    'code': 'UNAUTHORIZED',
    'detail': 'Token tidak berlaku',
  };

  static ResponseBody _json(int status, Object body) => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  @override
  void close({bool force = false}) {}
}

/// Penahan jawaban ganti password: [reached] selesai saat server sudah
/// menyimpan (token lama sudah dicabut), jawaban dikirim setelah [release].
class _ResponseHold {
  final _reached = Completer<void>();
  final _released = Completer<void>();

  Future<void> get reached => _reached.future;

  void release() => _released.complete();
}
