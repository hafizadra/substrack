import 'package:dio/dio.dart' show HttpClientAdapter;
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:subscription_tracker/data/database/app_database.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/repositories/auth_repository.dart';
import 'package:subscription_tracker/data/services/notification_permission_service.dart';
import 'package:subscription_tracker/data/services/notification_service.dart';
import 'package:subscription_tracker/data/services/token_storage.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';

import '../fakes/fake_notification_permission_service.dart';
import '../fakes/fake_notification_service.dart';
import '../fakes/fake_token_storage.dart';
import '../fakes/offline_http_adapter.dart';

// Semua test yang memakai provider dibuat lewat helper ini, supaya layanan
// platform (plugin notifikasi, flutter_timezone, path_provider untuk Drift,
// shared_preferences, Keychain/Keystore) dan jaringan tidak pernah ikut dibuat
// versi aslinya.
//
// Ganti salah satu layanan lewat parameter bernamanya, bukan lewat
// `overrides`: Riverpod menolak satu provider di-override dua kali.

/// Sesi bawaan helper (tugas B.2.7): test yang membuka aplikasi sudah masuk,
/// sehingga redirect login wajib tidak mengubah test lama.
const testSession = AuthSession(
  accessToken: 'token-test',
  userId: 1,
  email: 'pengguna@test.com',
);

/// [ProviderContainer] untuk test ViewModel dan provider.
///
/// - [notifications]: bawaan [FakeNotificationService] baru.
/// - [permission]: bawaan [FakeNotificationPermissionService] baru. Test yang
///   menguji BR-07 lewat service asli memberi
///   `NotificationPermissionService(notifications)`.
/// - [database]: bawaan Drift in-memory yang baru dibuat saat pertama dibaca
///   dan ditutup saat container dibuang. Database yang diberi test ditutup
///   oleh test itu sendiri.
/// - [sharedPreferences]: isi awal shared_preferences, lewat
///   [setTestSharedPreferences].
/// - [tokenStorage]: bawaan [FakeTokenStorage] berisi [testSession] (sudah
///   masuk). Test yang butuh keadaan belum masuk memberi `FakeTokenStorage()`
///   (atau `authRepository: FakeAuthRepository()`).
/// - [httpAdapter]: pengganti jaringan untuk `apiClientProvider`; bawaan
///   [OfflineHttpAdapter] (setiap request gagal seperti server mati). Test
///   lama yang meng-override `apiClientProvider` lewat [overrides] tetap
///   berlaku.
/// - [authRepository]: bawaan tidak di-override, yaitu `RemoteAuthRepository`
///   asli di atas [tokenStorage] dan [httpAdapter] (sudah masuk, server mati).
///   Test layar Masuk memberi `FakeAuthRepository`.
/// - [overrides]: override lain, misalnya repository atau `todayProvider`.
/// - [retry]: diteruskan ke Riverpod, misalnya `(_, _) => null` untuk
///   mematikan retry otomatis.
ProviderContainer createTestContainer({
  NotificationService? notifications,
  NotificationPermissionService? permission,
  AppDatabase? database,
  Map<String, Object> sharedPreferences = const {},
  TokenStorage? tokenStorage,
  HttpClientAdapter? httpAdapter,
  AuthRepository? authRepository,
  List<Override> overrides = const [],
  Duration? Function(int retryCount, Object error)? retry,
}) => ProviderContainer(
  retry: retry,
  overrides: _testOverrides(
    notifications: notifications,
    permission: permission,
    database: database,
    sharedPreferences: sharedPreferences,
    tokenStorage: tokenStorage,
    httpAdapter: httpAdapter,
    authRepository: authRepository,
    overrides: overrides,
  ),
);

/// [ProviderScope] untuk test widget, dengan bawaan yang sama seperti
/// [createTestContainer].
ProviderScope testProviderScope({
  required Widget child,
  NotificationService? notifications,
  NotificationPermissionService? permission,
  AppDatabase? database,
  Map<String, Object> sharedPreferences = const {},
  TokenStorage? tokenStorage,
  HttpClientAdapter? httpAdapter,
  AuthRepository? authRepository,
  List<Override> overrides = const [],
  Duration? Function(int retryCount, Object error)? retry,
}) => ProviderScope(
  retry: retry,
  overrides: _testOverrides(
    notifications: notifications,
    permission: permission,
    database: database,
    sharedPreferences: sharedPreferences,
    tokenStorage: tokenStorage,
    httpAdapter: httpAdapter,
    authRepository: authRepository,
    overrides: overrides,
  ),
  child: child,
);

/// Mengisi shared_preferences palsu dengan [values].
///
/// Nilainya global untuk seluruh isolate test, jadi ini satu-satunya tempat
/// `SharedPreferences.setMockInitialValues` dipanggil. Test yang tidak
/// memakai container (misalnya test service) memanggil fungsi ini langsung.
void setTestSharedPreferences(Map<String, Object> values) =>
    SharedPreferences.setMockInitialValues(values);

/// Mengganti Keychain/Keystore dengan penyimpanan di memori berisi [values],
/// untuk test `SecureTokenStorage` (tugas B.2.3). Satu-satunya tempat
/// `FlutterSecureStorage.setMockInitialValues` dipanggil. Test lain memakai
/// [FakeTokenStorage] lewat parameter `tokenStorage`.
void setTestSecureStorage(Map<String, String> values) =>
    FlutterSecureStorage.setMockInitialValues(values);

List<Override> _testOverrides({
  required NotificationService? notifications,
  required NotificationPermissionService? permission,
  required AppDatabase? database,
  required Map<String, Object> sharedPreferences,
  required TokenStorage? tokenStorage,
  required HttpClientAdapter? httpAdapter,
  required AuthRepository? authRepository,
  required List<Override> overrides,
}) {
  setTestSharedPreferences(sharedPreferences);
  return [
    notificationServiceProvider.overrideWithValue(
      notifications ?? FakeNotificationService(),
    ),
    notificationPermissionServiceProvider.overrideWithValue(
      permission ?? FakeNotificationPermissionService(),
    ),
    tokenStorageProvider.overrideWithValue(
      tokenStorage ?? FakeTokenStorage(testSession),
    ),
    apiHttpAdapterProvider.overrideWithValue(
      httpAdapter ?? OfflineHttpAdapter(),
    ),
    // Hanya bila diberi: tanpa parameter ini perilaku test lama tidak berubah.
    if (authRepository != null)
      authRepositoryProvider.overrideWithValue(authRepository),
    if (database != null)
      appDatabaseProvider.overrideWithValue(database)
    else
      appDatabaseProvider.overrideWith((ref) {
        final db = AppDatabase(
          DatabaseConnection(
            NativeDatabase.memory(),
            closeStreamsSynchronously: true,
          ),
        );
        ref.onDispose(db.close);
        return db;
      }),
    ...overrides,
  ];
}
