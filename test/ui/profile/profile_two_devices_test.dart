import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/services/subscription_sync_service.dart';
import 'package:subscription_tracker/data/services/sync_prefs.dart';
import 'package:subscription_tracker/domain/models/auth_failure.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/ui/auth/view_models/auth_session_view_model.dart';
import 'package:subscription_tracker/ui/auth/view_models/login_view_model.dart';
import 'package:subscription_tracker/ui/profile/view_models/change_email_view_model.dart';
import 'package:subscription_tracker/ui/profile/view_models/change_password_view_model.dart';
import 'package:subscription_tracker/ui/profile/view_models/profile_form_state.dart';
import 'package:subscription_tracker/ui/settings/view_models/sign_out_view_model.dart';

import '../../fakes/fake_subscription_server.dart';
import '../../fakes/fake_token_storage.dart';
import '../../helpers/test_providers.dart';

// Tugas P.1.6 (celah C1): US-17 PR-5 dan PR-7 dengan dua "perangkat" (dua
// container dengan database dan penyimpanan token masing-masing) yang masuk
// ke akun yang sama, dan satu server palsu yang menerapkan aturan profil
// `substrack-api` (architecture.md 7.5.2–7.5.4): ganti password mencabut
// semua token yang terbit sebelumnya; ganti email tidak mencabut token (P6).
//
// Semua lapisan aplikasi asli: ViewModel Profil, LoginViewModel +
// GuardedSignIn (penjaga ganti akun), SignOutViewModel, AuthSessionNotifier,
// RemoteAuthRepository, AuthInterceptor, dan SubscriptionSyncService.

const _oldEmail = 'pengguna@test.com';
const _newEmail = 'baru@test.com';
const _oldPassword = 'lama1234';
const _newPassword = 'baru12345';

class _Device {
  _Device(_AccountServer server, String token)
    : tokens = FakeTokenStorage(
        AuthSession(accessToken: token, userId: 1, email: _oldEmail),
      ) {
    container = createTestContainer(
      httpAdapter: server,
      tokenStorage: tokens,
      sharedPreferences: const {SyncPrefs.lastUserIdKey: 1},
    );
    // Layar yang memakai ViewModel `autoDispose` sedang terbuka.
    container
      ..listen(changeEmailViewModelProvider, (_, _) {})
      ..listen(changePasswordViewModelProvider, (_, _) {})
      ..listen(loginViewModelProvider, (_, _) {});
  }

  final FakeTokenStorage tokens;
  late final ProviderContainer container;

  /// Jumlah pemanggilan dialog penjaga ganti akun dan dialog Keluar.
  final discardAsked = <int>[];

  AuthSession? get session => container.read(authSessionProvider).value;
  String? get notice => container.read(sessionNoticeProvider);
  SubscriptionSyncService get sync =>
      container.read(subscriptionSyncServiceProvider);

  Future<List<Subscription>> visible() =>
      container.read(subscriptionRepositoryProvider).watchAll().first;

  Future<int> unsent() =>
      container.read(localAccountDataProvider).unsentCount();

  Future<int?> owner() => container.read(syncPrefsProvider).lastUserId();

  Future<bool> _confirm(int unsent) async {
    discardAsked.add(unsent);
    return false;
  }

  Future<bool> login(String email, String password) => container
      .read(loginViewModelProvider.notifier)
      .submit(email: email, password: password, confirmDiscard: _confirm);

  Future<SignOutResult> signOut() => container
      .read(signOutViewModelProvider.notifier)
      .signOut(confirmDiscard: _confirm);
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  late _AccountServer server;
  late _Device a;
  late _Device b;

  setUp(() async {
    server = _AccountServer();
    // Keduanya dibuat sebelum dipakai: shared_preferences palsu bersifat
    // global dan diisi ulang setiap kali container dibuat.
    a = _Device(server, server.issue());
    b = _Device(server, server.issue());
    addTearDown(a.container.dispose);
    addTearDown(b.container.dispose);
    await a.container.read(authSessionProvider.future);
    await b.container.read(authSessionProvider.future);
  });

  Subscription netflix() => Subscription(
    name: 'Netflix',
    priceIdr: 54990,
    billingPeriod: BillingPeriod.monthly,
    billingDay: 15,
    nextPaymentDate: DateTime.utc(2030, 1, 15),
    status: SubscriptionStatus.active,
    statusChangedAt: DateTime.utc(2026, 12, 1),
    createdAt: DateTime(2000),
    updatedAt: DateTime(2000),
  );

  Future<void> syncNow(_Device device) async {
    final report = await device.sync.syncAndPull();
    expect(report.stoppedBy, isNull);
  }

  /// A menambah Netflix dan mengirimnya; B menariknya.
  Future<void> shareNetflix() async {
    await a.container.read(subscriptionRepositoryProvider).add(netflix());
    await syncNow(a);
    await syncNow(b);
    expect(await b.visible(), hasLength(1));
  }

  test('PR-5: A mengganti email → B tetap masuk dan melihat email baru saat '
      'dibuka ulang; A keluar lalu hanya email baru yang diterima, tanpa '
      'dialog ganti akun, langganan kembali', () async {
    await shareNetflix();

    final email = a.container.read(changeEmailViewModelProvider.notifier)
      ..emailChanged(' Baru@Test.com ')
      ..currentPasswordChanged(_oldPassword);
    expect(await email.submit(), ProfileSubmitResult.saved);
    expect(a.session?.email, _newEmail);
    expect(server.email, _newEmail);

    // B dibuka ulang: token lama tetap sah (P6), email ikut diperbarui
    // lewat GET /auth/me (B.2.8).
    final bToken = b.session?.accessToken;
    b.container.invalidate(authSessionProvider);
    final restored = await b.container.read(authSessionProvider.future);
    await pumpEventQueue();
    expect(b.container.read(authSessionProvider).value?.email, _newEmail);
    expect(restored?.accessToken, bToken);
    expect(b.notice, isNull);

    // A keluar (S7: data di HP dihapus, tetap di server).
    expect(await a.signOut(), SignOutResult.signedOut);
    expect(a.session, isNull);
    expect(await a.visible(), isEmpty);

    expect(await a.login(_oldEmail, _oldPassword), isFalse);
    expect(
      a.container.read(loginViewModelProvider).failure,
      isA<InvalidCredentials>(),
    );
    expect(a.session, isNull);

    expect(await a.login(_newEmail, _oldPassword), isTrue);
    expect(a.session?.userId, 1);
    expect(a.session?.email, _newEmail);
    expect(a.discardAsked, isEmpty);
    expect(await a.owner(), 1);

    await syncNow(a);
    expect((await a.visible()).map((s) => s.name), ['Netflix']);
    expect(a.notice, isNull);
  });

  test('PR-7: A mengganti password → B keluar dengan pemberitahuan pada '
      'request berikutnya, perubahannya tetap, lalu terkirim setelah masuk '
      'dengan password baru; A tetap masuk (PR-8)', () async {
    await shareNetflix();

    // B mengubah harga, belum terkirim.
    final inB = (await b.visible()).single;
    await b.container
        .read(subscriptionRepositoryProvider)
        .update(inB.copyWith(priceIdr: 65000));
    expect(await b.unsent(), 1);

    final password = a.container.read(changePasswordViewModelProvider.notifier)
      ..currentPasswordChanged(_oldPassword)
      ..newPasswordChanged(_newPassword);
    expect(await password.submit(), ProfileSubmitResult.saved);
    final aToken = a.session?.accessToken;
    expect(server.isValid(aToken), isTrue);
    expect(a.notice, isNull);

    // Request berikutnya dari B memakai token yang sudah dicabut.
    final report = await b.sync.syncAndPull();
    await pumpEventQueue();
    expect(report.stoppedBy, SyncStop.sessionExpired);
    expect(b.session, isNull);
    expect(b.tokens.session, isNull);
    expect(b.notice, const SessionExpired().message);
    expect(await b.unsent(), 1, reason: 'SY-13: data dan antrean tetap');
    expect(server.subscriptions.dtoOf(1).priceIdr, 54990);

    // Password lama tidak diterima lagi.
    expect(await b.login(_oldEmail, _oldPassword), isFalse);
    expect(
      b.container.read(loginViewModelProvider).failure,
      isA<InvalidCredentials>(),
    );
    expect(await b.unsent(), 1);

    // Akun yang sama: penjaga ganti akun tidak bertanya dan tidak menghapus.
    expect(await b.login(_oldEmail, _newPassword), isTrue);
    expect(b.discardAsked, isEmpty);
    expect(b.notice, isNull);
    expect(await b.owner(), 1);
    expect(await b.unsent(), 1);

    await syncNow(b);
    expect(await b.unsent(), 0);
    expect(server.subscriptions.dtoOf(1).priceIdr, 65000);

    // A tidak pernah ikut keluar dan menerima perubahan B.
    await syncNow(a);
    expect(a.session?.accessToken, aToken);
    expect(a.notice, isNull);
    expect((await a.visible()).single.priceIdr, 65000);
    expect(server.rejected, isNotEmpty);
    expect(server.rejected.every((token) => token != aToken), isTrue);
  });
}

/// Server `substrack-api` palsu untuk satu akun (id 1): login, `GET
/// /auth/me`, ganti email, ganti password, dan endpoint langganan.
///
/// Setiap token mencatat "detik terbit" ([_clock]). Ganti password mengisi
/// `password_changed_at` dengan detik baru dan menerbitkan token di detik
/// itu; token yang terbit lebih awal dijawab 401 `UNAUTHORIZED` (aturan
/// `CurrentUser`, P3). Request langganan dengan token sah diteruskan ke
/// [subscriptions] sebagai `token-test`, karena server langganan palsu
/// hanya mengenal satu token.
class _AccountServer implements HttpClientAdapter {
  final subscriptions = FakeSubscriptionServer();

  String email = _oldEmail;
  String _password = _oldPassword;
  int? _passwordChangedAt;
  var _clock = 0;
  final _issuedAt = <String, int>{};

  /// Token yang ditolak karena sudah dicabut.
  final rejected = <String>[];

  /// Menerbitkan token baru di detik sekarang.
  String issue() {
    final token = 'token-${_issuedAt.length + 1}';
    _issuedAt[token] = _clock;
    return token;
  }

  bool isValid(String? token) => switch (_issuedAt[token]) {
    null => false,
    final iat => _passwordChangedAt == null || iat >= _passwordChangedAt!,
  };

  Map<String, Object?> get _user => {
    'id': 1,
    'email': email,
    'displayName': null,
  };

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final method = options.method;
    final path = options.uri.path.replaceFirst('/api/v1', '');
    final body = switch (options.data) {
      final Map<String, Object?> map => map,
      _ => const <String, Object?>{},
    };

    if ((method, path) == ('POST', '/auth/login')) {
      final loginEmail = (body['email'] as String?)?.trim().toLowerCase();
      if (loginEmail != email || body['password'] != _password) {
        return _problem(401, 'INVALID_CREDENTIALS');
      }
      return _json(200, _loginResponse(issue()));
    }

    final header = options.headers['Authorization'] as String?;
    final token = header?.replaceFirst('Bearer ', '');
    if (!isValid(token)) {
      rejected.add('$token');
      return _problem(401, 'UNAUTHORIZED');
    }

    switch ((method, path)) {
      case ('GET', '/auth/me'):
        return _json(200, _user);
      case ('PUT', '/auth/me/email'):
        if (body['currentPassword'] != _password) return _wrongPassword();
        email = (body['email'] as String).trim().toLowerCase();
        return _json(200, _user);
      case ('PUT', '/auth/me/password'):
        if (body['currentPassword'] != _password) return _wrongPassword();
        _password = body['newPassword'] as String;
        _passwordChangedAt = ++_clock;
        return _json(200, _loginResponse(issue()));
    }
    options.headers['Authorization'] = 'Bearer token-test';
    return subscriptions.fetch(options, requestStream, cancelFuture);
  }

  Map<String, Object?> _loginResponse(String token) => {
    'accessToken': token,
    'tokenType': 'Bearer',
    'user': _user,
  };

  static ResponseBody _wrongPassword() => _json(400, {
    'status': 400,
    'code': 'VALIDATION',
    'detail': 'Data tidak valid',
    'errors': {'currentPassword': 'Password saat ini salah'},
  });

  static ResponseBody _problem(int status, String code) =>
      _json(status, {'status': status, 'code': code, 'detail': code});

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
