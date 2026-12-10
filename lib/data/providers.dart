import 'package:dio/dio.dart' show HttpClientAdapter;
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../config/api_config.dart' as api_config;
import '../utils/serial_task_queue.dart';
import 'api/api_client.dart';
import 'api/auth_interceptor.dart';
import 'api/session_rejection_signal.dart';
import 'api/subscription_api.dart';
import 'database/app_database.dart';
import 'repositories/auth_repository.dart';
import 'repositories/category_repository.dart';
import 'repositories/local_account_data_store.dart';
import 'repositories/local_category_repository.dart';
import 'repositories/local_subscription_repository.dart';
import 'repositories/remote_auth_repository.dart';
import 'repositories/scheduling_subscription_repository.dart';
import 'repositories/subscription_repository.dart';
import 'repositories/subscription_sync_store.dart';
import 'repositories/sync_status_store.dart';
import 'services/cached_token_storage.dart';
import 'services/local_account_data.dart';
import 'services/local_change_signal.dart';
import 'services/local_notification_service.dart';
import 'services/notification_permission_service.dart';
import 'services/notification_service.dart';
import 'services/secure_token_storage.dart';
import 'services/server_health_service.dart';
import 'services/settings_service.dart';
import 'services/subscription_maintenance_service.dart';
import 'services/subscription_sync_service.dart';
import 'services/sync_prefs.dart';
import 'services/sync_trigger.dart';
import 'services/token_storage.dart';

part 'providers.g.dart';

// Satu-satunya tempat implementasi repository dipilih. Tahap 2 cukup
// mengganti isi provider repository di file ini; ViewModel tetap memakai
// tipe interface.

/// Database lokal. `keepAlive` agar hanya ada satu koneksi selama aplikasi
/// berjalan; test mengganti provider ini dengan `NativeDatabase.memory()`.
@Riverpod(keepAlive: true)
AppDatabase appDatabase(Ref ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
}

/// Repository langganan. Dibungkus [SchedulingSubscriptionRepository] supaya
/// setiap simpan, ubah, dan hapus ikut memperbarui pengingat (tugas 6.2),
/// lalu mengabari [localChangeSignalProvider] untuk sinkronisasi (B.3.5).
@Riverpod(keepAlive: true)
SubscriptionRepository subscriptionRepository(Ref ref) =>
    SchedulingSubscriptionRepository(
      LocalSubscriptionRepository(ref.watch(appDatabaseProvider)),
      ref.watch(notificationServiceProvider),
      queue: ref.watch(reminderScheduleQueueProvider),
      onChanged: ref.watch(localChangeSignalProvider).notify,
    );

/// Kabar perubahan langganan di HP ini (tugas B.3.5). Tanpa dependensi,
/// supaya repository dan [syncTriggerProvider] tidak saling melingkar.
@Riverpod(keepAlive: true)
LocalChangeSignal localChangeSignal(Ref ref) {
  final signal = LocalChangeSignal();
  ref.onDispose(signal.close);
  return signal;
}

@Riverpod(keepAlive: true)
CategoryRepository categoryRepository(Ref ref) =>
    LocalCategoryRepository(ref.watch(appDatabaseProvider));

@Riverpod(keepAlive: true)
SubscriptionMaintenanceService subscriptionMaintenanceService(Ref ref) =>
    SubscriptionMaintenanceService(
      ref.watch(subscriptionRepositoryProvider),
      ref.watch(notificationServiceProvider),
      queue: ref.watch(reminderScheduleQueueProvider),
    );

/// Antrean bersama penjadwalan pengingat: repository (simpan, ubah, hapus)
/// dan penjadwalan ulang saat aplikasi dibuka tidak berjalan bersamaan
/// (tugas 6.3). `keepAlive` agar semua pemakai mendapat antrean yang sama.
@Riverpod(keepAlive: true)
SerialTaskQueue reminderScheduleQueue(Ref ref) => SerialTaskQueue();

/// Penjadwal notifikasi pengingat. `keepAlive` agar inisialisasi plugin dan
/// zona waktu hanya sekali; test mengganti provider ini dengan versi palsu.
@Riverpod(keepAlive: true)
NotificationService notificationService(Ref ref) =>
    LocalNotificationService(FlutterLocalNotificationsPlugin());

/// Penjaga dialog izin notifikasi agar hanya tampil sekali (BR-07, tugas
/// 6.2b).
@Riverpod(keepAlive: true)
NotificationPermissionService notificationPermissionService(Ref ref) =>
    NotificationPermissionService(ref.watch(notificationServiceProvider));

/// Pengaturan ringan di shared_preferences, misalnya jarak pengingat bawaan
/// (tugas 6.4b). Test memakai service asli dengan shared_preferences palsu
/// dari helper test.
@Riverpod(keepAlive: true)
SettingsService settingsService(Ref ref) => SettingsService();

/// Alamat server SubsTrack, dari `api_config.apiBaseUrl` (tugas B.2.1). Test
/// meng-override provider ini, bukan memakai `--dart-define`.
@Riverpod(keepAlive: true)
String apiBaseUrl(Ref ref) => api_config.apiBaseUrl(defaultTargetPlatform);

/// Pengganti jaringan untuk [ApiClient]; `null` = jaringan sungguhan.
///
/// Helper test meng-override provider ini dengan adapter tanpa jaringan
/// (tugas B.2.3), sehingga test tidak pernah membuka socket. Test yang sudah
/// meng-override [apiClientProvider] sendiri tidak terpengaruh.
@Riverpod(keepAlive: true)
HttpClientAdapter? apiHttpAdapter(Ref ref) => null;

/// Satu klien HTTP untuk seluruh aplikasi; ditutup saat container dibuang.
///
/// [AuthInterceptor] (tugas B.2.8) menempelkan token dari
/// [tokenStorageProvider] dan melaporkan 401 `UNAUTHORIZED` ke
/// [sessionRejectionSignalProvider].
@Riverpod(keepAlive: true)
ApiClient apiClient(Ref ref) {
  final client = ApiClient(
    ref.watch(apiBaseUrlProvider),
    adapter: ref.watch(apiHttpAdapterProvider),
  );
  client.dio.interceptors.add(
    AuthInterceptor(
      ref.watch(tokenStorageProvider),
      ref.watch(sessionRejectionSignalProvider).reject,
    ),
  );
  ref.onDispose(client.close);
  return client;
}

/// Kabar token ditolak server, dari [AuthInterceptor] ke
/// `AuthSessionNotifier` (tugas B.2.8).
@Riverpod(keepAlive: true)
SessionRejectionSignal sessionRejectionSignal(Ref ref) {
  final signal = SessionRejectionSignal();
  ref.onDispose(signal.close);
  return signal;
}

/// Pemeriksa `/actuator/health` untuk alat debug di Pengaturan.
@Riverpod(keepAlive: true)
ServerHealthService serverHealthService(Ref ref) =>
    ServerHealthService(ref.watch(apiClientProvider));

/// Penyimpanan sesi masuk di Keychain/Keystore (tugas B.2.3). `keepAlive`
/// agar pemeriksaan penanda instal ulang hanya sekali; test memakai
/// `FakeTokenStorage` dari helper test.
///
/// Dibungkus [CachedTokenStorage] (tugas B.2.8), supaya `AuthInterceptor`
/// tidak membaca Keychain di setiap request. Repository dan interceptor
/// memakai objek yang sama, jadi masuk dan keluar langsung terlihat.
@Riverpod(keepAlive: true)
TokenStorage tokenStorage(Ref ref) => CachedTokenStorage(SecureTokenStorage());

/// Repository akun (tugas B.2.4): server SubsTrack + sesi di [TokenStorage].
@Riverpod(keepAlive: true)
AuthRepository authRepository(Ref ref) => RemoteAuthRepository(
  ref.watch(apiClientProvider),
  ref.watch(tokenStorageProvider),
);

/// Endpoint langganan di server (tugas B.3.2), memakai [apiClientProvider]
/// yang sama dengan login, jadi token dan aturan 401 ikut berlaku.
@Riverpod(keepAlive: true)
SubscriptionApi subscriptionApi(Ref ref) =>
    SubscriptionApi(ref.watch(apiClientProvider));

/// Pintu data petugas sinkronisasi (tugas B.3.3): repository lokal di atas
/// database yang sama dengan [subscriptionRepositoryProvider].
@Riverpod(keepAlive: true)
SubscriptionSyncStore subscriptionSyncStore(Ref ref) =>
    LocalSubscriptionRepository(ref.watch(appDatabaseProvider));

/// Petugas sinkronisasi (tugas B.3.3). `keepAlive`, karena menyimpan status
/// putaran yang sedang berjalan dan stream pemberitahuannya.
@Riverpod(keepAlive: true)
SubscriptionSyncService subscriptionSyncService(Ref ref) {
  final service = SubscriptionSyncService(
    store: ref.watch(subscriptionSyncStoreProvider),
    api: ref.watch(subscriptionApiProvider),
    maintenance: ref.watch(subscriptionMaintenanceServiceProvider),
    tokenStorage: ref.watch(tokenStorageProvider),
  );
  ref.onDispose(service.dispose);
  return service;
}

/// Jumlah perubahan belum terkirim dan gagal untuk bagian Akun (tugas B.3.5),
/// dari database yang sama dengan [subscriptionRepositoryProvider].
@Riverpod(keepAlive: true)
SyncStatusStore syncStatusStore(Ref ref) =>
    LocalSubscriptionRepository(ref.watch(appDatabaseProvider));

/// Waktu sinkron terakhir dan penanda unggah pertama (tugas B.3.5), serta
/// pemilik data di HP (`last_user_id`, B.3.6).
@Riverpod(keepAlive: true)
SyncPrefs syncPrefs(Ref ref) => SyncPrefs();

/// Hitung dan hapus data langganan di HP untuk Keluar dan penjaga ganti akun
/// (tugas B.3.6), dari database yang sama dengan
/// [subscriptionRepositoryProvider].
@Riverpod(keepAlive: true)
LocalAccountDataStore localAccountDataStore(Ref ref) =>
    LocalSubscriptionRepository(ref.watch(appDatabaseProvider));

/// Data langganan milik akun di HP ini (tugas B.3.6): hapus saat Keluar dan
/// penjaga ganti akun (SY-11 – SY-14).
@Riverpod(keepAlive: true)
LocalAccountData localAccountData(Ref ref) => LocalAccountData(
  store: ref.watch(localAccountDataStoreProvider),
  notifications: ref.watch(notificationServiceProvider),
  reminderQueue: ref.watch(reminderScheduleQueueProvider),
  prefs: ref.watch(syncPrefsProvider),
);

/// Menyalakan pemicu sinkronisasi otomatis (tugas B.3.5): saat dibuka,
/// setelah masuk, saat kembali dari latar belakang, dan setelah perubahan.
///
/// Helper test meng-override provider ini menjadi `false` secara bawaan,
/// supaya test lama yang membuka aplikasi tidak mengirim request atau
/// meninggalkan timer. Tombol "Sinkronkan sekarang" tetap berfungsi.
@Riverpod(keepAlive: true)
bool syncTriggersEnabled(Ref ref) => true;

/// Pintu aplikasi ke sinkronisasi (tugas B.3.5). `keepAlive`, karena
/// menyimpan timer debounce dan waktu putaran tuntas terakhir.
@Riverpod(keepAlive: true)
SyncTrigger syncTrigger(Ref ref) {
  final service = ref.watch(subscriptionSyncServiceProvider);
  final tokens = ref.watch(tokenStorageProvider);
  final trigger = SyncTrigger(
    syncAndPull: service.syncAndPull,
    isSignedIn: () async => await tokens.read() != null,
    prefs: ref.watch(syncPrefsProvider),
    notices: service.notices,
    localChanges: ref.watch(localChangeSignalProvider).changes,
    automatic: ref.watch(syncTriggersEnabledProvider),
  );
  ref.onDispose(trigger.dispose);
  return trigger;
}
