// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Database lokal. `keepAlive` agar hanya ada satu koneksi selama aplikasi
/// berjalan; test mengganti provider ini dengan `NativeDatabase.memory()`.

@ProviderFor(appDatabase)
final appDatabaseProvider = AppDatabaseProvider._();

/// Database lokal. `keepAlive` agar hanya ada satu koneksi selama aplikasi
/// berjalan; test mengganti provider ini dengan `NativeDatabase.memory()`.

final class AppDatabaseProvider
    extends $FunctionalProvider<AppDatabase, AppDatabase, AppDatabase>
    with $Provider<AppDatabase> {
  /// Database lokal. `keepAlive` agar hanya ada satu koneksi selama aplikasi
  /// berjalan; test mengganti provider ini dengan `NativeDatabase.memory()`.
  AppDatabaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appDatabaseProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appDatabaseHash();

  @$internal
  @override
  $ProviderElement<AppDatabase> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppDatabase create(Ref ref) {
    return appDatabase(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppDatabase value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppDatabase>(value),
    );
  }
}

String _$appDatabaseHash() => r'59cce38d45eeaba199eddd097d8e149d66f9f3e1';

/// Repository langganan. Dibungkus [SchedulingSubscriptionRepository] supaya
/// setiap simpan, ubah, dan hapus ikut memperbarui pengingat (tugas 6.2),
/// lalu mengabari [localChangeSignalProvider] untuk sinkronisasi (B.3.5).

@ProviderFor(subscriptionRepository)
final subscriptionRepositoryProvider = SubscriptionRepositoryProvider._();

/// Repository langganan. Dibungkus [SchedulingSubscriptionRepository] supaya
/// setiap simpan, ubah, dan hapus ikut memperbarui pengingat (tugas 6.2),
/// lalu mengabari [localChangeSignalProvider] untuk sinkronisasi (B.3.5).

final class SubscriptionRepositoryProvider
    extends
        $FunctionalProvider<
          SubscriptionRepository,
          SubscriptionRepository,
          SubscriptionRepository
        >
    with $Provider<SubscriptionRepository> {
  /// Repository langganan. Dibungkus [SchedulingSubscriptionRepository] supaya
  /// setiap simpan, ubah, dan hapus ikut memperbarui pengingat (tugas 6.2),
  /// lalu mengabari [localChangeSignalProvider] untuk sinkronisasi (B.3.5).
  SubscriptionRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'subscriptionRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$subscriptionRepositoryHash();

  @$internal
  @override
  $ProviderElement<SubscriptionRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SubscriptionRepository create(Ref ref) {
    return subscriptionRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SubscriptionRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SubscriptionRepository>(value),
    );
  }
}

String _$subscriptionRepositoryHash() =>
    r'9faac2b8c7d3fb9412f05e0413de4c4045de7038';

/// Kabar perubahan langganan di HP ini (tugas B.3.5). Tanpa dependensi,
/// supaya repository dan [syncTriggerProvider] tidak saling melingkar.

@ProviderFor(localChangeSignal)
final localChangeSignalProvider = LocalChangeSignalProvider._();

/// Kabar perubahan langganan di HP ini (tugas B.3.5). Tanpa dependensi,
/// supaya repository dan [syncTriggerProvider] tidak saling melingkar.

final class LocalChangeSignalProvider
    extends
        $FunctionalProvider<
          LocalChangeSignal,
          LocalChangeSignal,
          LocalChangeSignal
        >
    with $Provider<LocalChangeSignal> {
  /// Kabar perubahan langganan di HP ini (tugas B.3.5). Tanpa dependensi,
  /// supaya repository dan [syncTriggerProvider] tidak saling melingkar.
  LocalChangeSignalProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'localChangeSignalProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$localChangeSignalHash();

  @$internal
  @override
  $ProviderElement<LocalChangeSignal> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  LocalChangeSignal create(Ref ref) {
    return localChangeSignal(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LocalChangeSignal value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LocalChangeSignal>(value),
    );
  }
}

String _$localChangeSignalHash() => r'65c875f348300af4c2036b4957df884df90b8948';

@ProviderFor(categoryRepository)
final categoryRepositoryProvider = CategoryRepositoryProvider._();

final class CategoryRepositoryProvider
    extends
        $FunctionalProvider<
          CategoryRepository,
          CategoryRepository,
          CategoryRepository
        >
    with $Provider<CategoryRepository> {
  CategoryRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'categoryRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$categoryRepositoryHash();

  @$internal
  @override
  $ProviderElement<CategoryRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CategoryRepository create(Ref ref) {
    return categoryRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CategoryRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CategoryRepository>(value),
    );
  }
}

String _$categoryRepositoryHash() =>
    r'52606599b38250df2489acc2a92eaee3dfb6d126';

@ProviderFor(subscriptionMaintenanceService)
final subscriptionMaintenanceServiceProvider =
    SubscriptionMaintenanceServiceProvider._();

final class SubscriptionMaintenanceServiceProvider
    extends
        $FunctionalProvider<
          SubscriptionMaintenanceService,
          SubscriptionMaintenanceService,
          SubscriptionMaintenanceService
        >
    with $Provider<SubscriptionMaintenanceService> {
  SubscriptionMaintenanceServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'subscriptionMaintenanceServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$subscriptionMaintenanceServiceHash();

  @$internal
  @override
  $ProviderElement<SubscriptionMaintenanceService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SubscriptionMaintenanceService create(Ref ref) {
    return subscriptionMaintenanceService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SubscriptionMaintenanceService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SubscriptionMaintenanceService>(
        value,
      ),
    );
  }
}

String _$subscriptionMaintenanceServiceHash() =>
    r'66ba7bb69cbdfe35664c84982c23d653050e41be';

/// Antrean bersama penjadwalan pengingat: repository (simpan, ubah, hapus)
/// dan penjadwalan ulang saat aplikasi dibuka tidak berjalan bersamaan
/// (tugas 6.3). `keepAlive` agar semua pemakai mendapat antrean yang sama.

@ProviderFor(reminderScheduleQueue)
final reminderScheduleQueueProvider = ReminderScheduleQueueProvider._();

/// Antrean bersama penjadwalan pengingat: repository (simpan, ubah, hapus)
/// dan penjadwalan ulang saat aplikasi dibuka tidak berjalan bersamaan
/// (tugas 6.3). `keepAlive` agar semua pemakai mendapat antrean yang sama.

final class ReminderScheduleQueueProvider
    extends
        $FunctionalProvider<SerialTaskQueue, SerialTaskQueue, SerialTaskQueue>
    with $Provider<SerialTaskQueue> {
  /// Antrean bersama penjadwalan pengingat: repository (simpan, ubah, hapus)
  /// dan penjadwalan ulang saat aplikasi dibuka tidak berjalan bersamaan
  /// (tugas 6.3). `keepAlive` agar semua pemakai mendapat antrean yang sama.
  ReminderScheduleQueueProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reminderScheduleQueueProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reminderScheduleQueueHash();

  @$internal
  @override
  $ProviderElement<SerialTaskQueue> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SerialTaskQueue create(Ref ref) {
    return reminderScheduleQueue(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SerialTaskQueue value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SerialTaskQueue>(value),
    );
  }
}

String _$reminderScheduleQueueHash() =>
    r'1042ddb6a1a0224090fd2b7d03298db572a4c155';

/// Penjadwal notifikasi pengingat. `keepAlive` agar inisialisasi plugin dan
/// zona waktu hanya sekali; test mengganti provider ini dengan versi palsu.

@ProviderFor(notificationService)
final notificationServiceProvider = NotificationServiceProvider._();

/// Penjadwal notifikasi pengingat. `keepAlive` agar inisialisasi plugin dan
/// zona waktu hanya sekali; test mengganti provider ini dengan versi palsu.

final class NotificationServiceProvider
    extends
        $FunctionalProvider<
          NotificationService,
          NotificationService,
          NotificationService
        >
    with $Provider<NotificationService> {
  /// Penjadwal notifikasi pengingat. `keepAlive` agar inisialisasi plugin dan
  /// zona waktu hanya sekali; test mengganti provider ini dengan versi palsu.
  NotificationServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationServiceHash();

  @$internal
  @override
  $ProviderElement<NotificationService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NotificationService create(Ref ref) {
    return notificationService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NotificationService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NotificationService>(value),
    );
  }
}

String _$notificationServiceHash() =>
    r'350de3cc64c1de4c369b00dcfb8e9021204909a1';

/// Penjaga dialog izin notifikasi agar hanya tampil sekali (BR-07, tugas
/// 6.2b).

@ProviderFor(notificationPermissionService)
final notificationPermissionServiceProvider =
    NotificationPermissionServiceProvider._();

/// Penjaga dialog izin notifikasi agar hanya tampil sekali (BR-07, tugas
/// 6.2b).

final class NotificationPermissionServiceProvider
    extends
        $FunctionalProvider<
          NotificationPermissionService,
          NotificationPermissionService,
          NotificationPermissionService
        >
    with $Provider<NotificationPermissionService> {
  /// Penjaga dialog izin notifikasi agar hanya tampil sekali (BR-07, tugas
  /// 6.2b).
  NotificationPermissionServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationPermissionServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationPermissionServiceHash();

  @$internal
  @override
  $ProviderElement<NotificationPermissionService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NotificationPermissionService create(Ref ref) {
    return notificationPermissionService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NotificationPermissionService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NotificationPermissionService>(
        value,
      ),
    );
  }
}

String _$notificationPermissionServiceHash() =>
    r'a49537b6b137398e5ce91e2f5f81a9374949e2a1';

/// Pengaturan ringan di shared_preferences, misalnya jarak pengingat bawaan
/// (tugas 6.4b). Test memakai service asli dengan shared_preferences palsu
/// dari helper test.

@ProviderFor(settingsService)
final settingsServiceProvider = SettingsServiceProvider._();

/// Pengaturan ringan di shared_preferences, misalnya jarak pengingat bawaan
/// (tugas 6.4b). Test memakai service asli dengan shared_preferences palsu
/// dari helper test.

final class SettingsServiceProvider
    extends
        $FunctionalProvider<SettingsService, SettingsService, SettingsService>
    with $Provider<SettingsService> {
  /// Pengaturan ringan di shared_preferences, misalnya jarak pengingat bawaan
  /// (tugas 6.4b). Test memakai service asli dengan shared_preferences palsu
  /// dari helper test.
  SettingsServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'settingsServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$settingsServiceHash();

  @$internal
  @override
  $ProviderElement<SettingsService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SettingsService create(Ref ref) {
    return settingsService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SettingsService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SettingsService>(value),
    );
  }
}

String _$settingsServiceHash() => r'663ca645ade0bc64dd9e8f646ef438ad55e37949';

/// Alamat server SubsTrack, dari `api_config.apiBaseUrl` (tugas B.2.1). Test
/// meng-override provider ini, bukan memakai `--dart-define`.

@ProviderFor(apiBaseUrl)
final apiBaseUrlProvider = ApiBaseUrlProvider._();

/// Alamat server SubsTrack, dari `api_config.apiBaseUrl` (tugas B.2.1). Test
/// meng-override provider ini, bukan memakai `--dart-define`.

final class ApiBaseUrlProvider
    extends $FunctionalProvider<String, String, String>
    with $Provider<String> {
  /// Alamat server SubsTrack, dari `api_config.apiBaseUrl` (tugas B.2.1). Test
  /// meng-override provider ini, bukan memakai `--dart-define`.
  ApiBaseUrlProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'apiBaseUrlProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$apiBaseUrlHash();

  @$internal
  @override
  $ProviderElement<String> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String create(Ref ref) {
    return apiBaseUrl(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$apiBaseUrlHash() => r'1cfb95c74df4c08c6474abb563c91e3a7aac901d';

/// Pengganti jaringan untuk [ApiClient]; `null` = jaringan sungguhan.
///
/// Helper test meng-override provider ini dengan adapter tanpa jaringan
/// (tugas B.2.3), sehingga test tidak pernah membuka socket. Test yang sudah
/// meng-override [apiClientProvider] sendiri tidak terpengaruh.

@ProviderFor(apiHttpAdapter)
final apiHttpAdapterProvider = ApiHttpAdapterProvider._();

/// Pengganti jaringan untuk [ApiClient]; `null` = jaringan sungguhan.
///
/// Helper test meng-override provider ini dengan adapter tanpa jaringan
/// (tugas B.2.3), sehingga test tidak pernah membuka socket. Test yang sudah
/// meng-override [apiClientProvider] sendiri tidak terpengaruh.

final class ApiHttpAdapterProvider
    extends
        $FunctionalProvider<
          HttpClientAdapter?,
          HttpClientAdapter?,
          HttpClientAdapter?
        >
    with $Provider<HttpClientAdapter?> {
  /// Pengganti jaringan untuk [ApiClient]; `null` = jaringan sungguhan.
  ///
  /// Helper test meng-override provider ini dengan adapter tanpa jaringan
  /// (tugas B.2.3), sehingga test tidak pernah membuka socket. Test yang sudah
  /// meng-override [apiClientProvider] sendiri tidak terpengaruh.
  ApiHttpAdapterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'apiHttpAdapterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$apiHttpAdapterHash();

  @$internal
  @override
  $ProviderElement<HttpClientAdapter?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  HttpClientAdapter? create(Ref ref) {
    return apiHttpAdapter(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HttpClientAdapter? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HttpClientAdapter?>(value),
    );
  }
}

String _$apiHttpAdapterHash() => r'4bf044e67fd70d38d11495d5f3c71c550891e85a';

/// Satu klien HTTP untuk seluruh aplikasi; ditutup saat container dibuang.
///
/// [AuthInterceptor] (tugas B.2.8) menempelkan token dari
/// [tokenStorageProvider] dan melaporkan 401 `UNAUTHORIZED` ke
/// [sessionRejectionSignalProvider].

@ProviderFor(apiClient)
final apiClientProvider = ApiClientProvider._();

/// Satu klien HTTP untuk seluruh aplikasi; ditutup saat container dibuang.
///
/// [AuthInterceptor] (tugas B.2.8) menempelkan token dari
/// [tokenStorageProvider] dan melaporkan 401 `UNAUTHORIZED` ke
/// [sessionRejectionSignalProvider].

final class ApiClientProvider
    extends $FunctionalProvider<ApiClient, ApiClient, ApiClient>
    with $Provider<ApiClient> {
  /// Satu klien HTTP untuk seluruh aplikasi; ditutup saat container dibuang.
  ///
  /// [AuthInterceptor] (tugas B.2.8) menempelkan token dari
  /// [tokenStorageProvider] dan melaporkan 401 `UNAUTHORIZED` ke
  /// [sessionRejectionSignalProvider].
  ApiClientProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'apiClientProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$apiClientHash();

  @$internal
  @override
  $ProviderElement<ApiClient> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ApiClient create(Ref ref) {
    return apiClient(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ApiClient value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ApiClient>(value),
    );
  }
}

String _$apiClientHash() => r'a47992a8eefcda563832b31e3a5984264c6791ff';

/// Kabar token ditolak server, dari [AuthInterceptor] ke
/// `AuthSessionNotifier` (tugas B.2.8).

@ProviderFor(sessionRejectionSignal)
final sessionRejectionSignalProvider = SessionRejectionSignalProvider._();

/// Kabar token ditolak server, dari [AuthInterceptor] ke
/// `AuthSessionNotifier` (tugas B.2.8).

final class SessionRejectionSignalProvider
    extends
        $FunctionalProvider<
          SessionRejectionSignal,
          SessionRejectionSignal,
          SessionRejectionSignal
        >
    with $Provider<SessionRejectionSignal> {
  /// Kabar token ditolak server, dari [AuthInterceptor] ke
  /// `AuthSessionNotifier` (tugas B.2.8).
  SessionRejectionSignalProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionRejectionSignalProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionRejectionSignalHash();

  @$internal
  @override
  $ProviderElement<SessionRejectionSignal> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SessionRejectionSignal create(Ref ref) {
    return sessionRejectionSignal(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SessionRejectionSignal value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SessionRejectionSignal>(value),
    );
  }
}

String _$sessionRejectionSignalHash() =>
    r'4e79671dc4a31b7e42383446c8eb4f180039ab8a';

/// Pemeriksa `/actuator/health` untuk alat debug di Pengaturan.

@ProviderFor(serverHealthService)
final serverHealthServiceProvider = ServerHealthServiceProvider._();

/// Pemeriksa `/actuator/health` untuk alat debug di Pengaturan.

final class ServerHealthServiceProvider
    extends
        $FunctionalProvider<
          ServerHealthService,
          ServerHealthService,
          ServerHealthService
        >
    with $Provider<ServerHealthService> {
  /// Pemeriksa `/actuator/health` untuk alat debug di Pengaturan.
  ServerHealthServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'serverHealthServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$serverHealthServiceHash();

  @$internal
  @override
  $ProviderElement<ServerHealthService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ServerHealthService create(Ref ref) {
    return serverHealthService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ServerHealthService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ServerHealthService>(value),
    );
  }
}

String _$serverHealthServiceHash() =>
    r'e69828ae53f442aa983bce9391995927115599ce';

/// Penyimpanan sesi masuk di Keychain/Keystore (tugas B.2.3). `keepAlive`
/// agar pemeriksaan penanda instal ulang hanya sekali; test memakai
/// `FakeTokenStorage` dari helper test.
///
/// Dibungkus [CachedTokenStorage] (tugas B.2.8), supaya `AuthInterceptor`
/// tidak membaca Keychain di setiap request. Repository dan interceptor
/// memakai objek yang sama, jadi masuk dan keluar langsung terlihat.

@ProviderFor(tokenStorage)
final tokenStorageProvider = TokenStorageProvider._();

/// Penyimpanan sesi masuk di Keychain/Keystore (tugas B.2.3). `keepAlive`
/// agar pemeriksaan penanda instal ulang hanya sekali; test memakai
/// `FakeTokenStorage` dari helper test.
///
/// Dibungkus [CachedTokenStorage] (tugas B.2.8), supaya `AuthInterceptor`
/// tidak membaca Keychain di setiap request. Repository dan interceptor
/// memakai objek yang sama, jadi masuk dan keluar langsung terlihat.

final class TokenStorageProvider
    extends $FunctionalProvider<TokenStorage, TokenStorage, TokenStorage>
    with $Provider<TokenStorage> {
  /// Penyimpanan sesi masuk di Keychain/Keystore (tugas B.2.3). `keepAlive`
  /// agar pemeriksaan penanda instal ulang hanya sekali; test memakai
  /// `FakeTokenStorage` dari helper test.
  ///
  /// Dibungkus [CachedTokenStorage] (tugas B.2.8), supaya `AuthInterceptor`
  /// tidak membaca Keychain di setiap request. Repository dan interceptor
  /// memakai objek yang sama, jadi masuk dan keluar langsung terlihat.
  TokenStorageProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tokenStorageProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tokenStorageHash();

  @$internal
  @override
  $ProviderElement<TokenStorage> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TokenStorage create(Ref ref) {
    return tokenStorage(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TokenStorage value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TokenStorage>(value),
    );
  }
}

String _$tokenStorageHash() => r'33c50de65efeb36f8edd8e95475b7075c5b035e4';

/// Repository akun (tugas B.2.4): server SubsTrack + sesi di [TokenStorage].

@ProviderFor(authRepository)
final authRepositoryProvider = AuthRepositoryProvider._();

/// Repository akun (tugas B.2.4): server SubsTrack + sesi di [TokenStorage].

final class AuthRepositoryProvider
    extends $FunctionalProvider<AuthRepository, AuthRepository, AuthRepository>
    with $Provider<AuthRepository> {
  /// Repository akun (tugas B.2.4): server SubsTrack + sesi di [TokenStorage].
  AuthRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authRepositoryHash();

  @$internal
  @override
  $ProviderElement<AuthRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AuthRepository create(Ref ref) {
    return authRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AuthRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AuthRepository>(value),
    );
  }
}

String _$authRepositoryHash() => r'b36c134188a688a35e58962ff2adaf0f5ca9fa01';

/// Endpoint langganan di server (tugas B.3.2), memakai [apiClientProvider]
/// yang sama dengan login, jadi token dan aturan 401 ikut berlaku.

@ProviderFor(subscriptionApi)
final subscriptionApiProvider = SubscriptionApiProvider._();

/// Endpoint langganan di server (tugas B.3.2), memakai [apiClientProvider]
/// yang sama dengan login, jadi token dan aturan 401 ikut berlaku.

final class SubscriptionApiProvider
    extends
        $FunctionalProvider<SubscriptionApi, SubscriptionApi, SubscriptionApi>
    with $Provider<SubscriptionApi> {
  /// Endpoint langganan di server (tugas B.3.2), memakai [apiClientProvider]
  /// yang sama dengan login, jadi token dan aturan 401 ikut berlaku.
  SubscriptionApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'subscriptionApiProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$subscriptionApiHash();

  @$internal
  @override
  $ProviderElement<SubscriptionApi> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SubscriptionApi create(Ref ref) {
    return subscriptionApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SubscriptionApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SubscriptionApi>(value),
    );
  }
}

String _$subscriptionApiHash() => r'5f8b0690c51890e7d76326084dfb73238be30c4c';

/// Pintu data petugas sinkronisasi (tugas B.3.3): repository lokal di atas
/// database yang sama dengan [subscriptionRepositoryProvider].

@ProviderFor(subscriptionSyncStore)
final subscriptionSyncStoreProvider = SubscriptionSyncStoreProvider._();

/// Pintu data petugas sinkronisasi (tugas B.3.3): repository lokal di atas
/// database yang sama dengan [subscriptionRepositoryProvider].

final class SubscriptionSyncStoreProvider
    extends
        $FunctionalProvider<
          SubscriptionSyncStore,
          SubscriptionSyncStore,
          SubscriptionSyncStore
        >
    with $Provider<SubscriptionSyncStore> {
  /// Pintu data petugas sinkronisasi (tugas B.3.3): repository lokal di atas
  /// database yang sama dengan [subscriptionRepositoryProvider].
  SubscriptionSyncStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'subscriptionSyncStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$subscriptionSyncStoreHash();

  @$internal
  @override
  $ProviderElement<SubscriptionSyncStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SubscriptionSyncStore create(Ref ref) {
    return subscriptionSyncStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SubscriptionSyncStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SubscriptionSyncStore>(value),
    );
  }
}

String _$subscriptionSyncStoreHash() =>
    r'5e5a6a2d12a41553dc2b7eb0aae5466b3b92adc0';

/// Petugas sinkronisasi (tugas B.3.3). `keepAlive`, karena menyimpan status
/// putaran yang sedang berjalan dan stream pemberitahuannya.

@ProviderFor(subscriptionSyncService)
final subscriptionSyncServiceProvider = SubscriptionSyncServiceProvider._();

/// Petugas sinkronisasi (tugas B.3.3). `keepAlive`, karena menyimpan status
/// putaran yang sedang berjalan dan stream pemberitahuannya.

final class SubscriptionSyncServiceProvider
    extends
        $FunctionalProvider<
          SubscriptionSyncService,
          SubscriptionSyncService,
          SubscriptionSyncService
        >
    with $Provider<SubscriptionSyncService> {
  /// Petugas sinkronisasi (tugas B.3.3). `keepAlive`, karena menyimpan status
  /// putaran yang sedang berjalan dan stream pemberitahuannya.
  SubscriptionSyncServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'subscriptionSyncServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$subscriptionSyncServiceHash();

  @$internal
  @override
  $ProviderElement<SubscriptionSyncService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SubscriptionSyncService create(Ref ref) {
    return subscriptionSyncService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SubscriptionSyncService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SubscriptionSyncService>(value),
    );
  }
}

String _$subscriptionSyncServiceHash() =>
    r'133776745474a727f21fab47fbdf74d94e6f5444';

/// Jumlah perubahan belum terkirim dan gagal untuk bagian Akun (tugas B.3.5),
/// dari database yang sama dengan [subscriptionRepositoryProvider].

@ProviderFor(syncStatusStore)
final syncStatusStoreProvider = SyncStatusStoreProvider._();

/// Jumlah perubahan belum terkirim dan gagal untuk bagian Akun (tugas B.3.5),
/// dari database yang sama dengan [subscriptionRepositoryProvider].

final class SyncStatusStoreProvider
    extends
        $FunctionalProvider<SyncStatusStore, SyncStatusStore, SyncStatusStore>
    with $Provider<SyncStatusStore> {
  /// Jumlah perubahan belum terkirim dan gagal untuk bagian Akun (tugas B.3.5),
  /// dari database yang sama dengan [subscriptionRepositoryProvider].
  SyncStatusStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncStatusStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncStatusStoreHash();

  @$internal
  @override
  $ProviderElement<SyncStatusStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SyncStatusStore create(Ref ref) {
    return syncStatusStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SyncStatusStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SyncStatusStore>(value),
    );
  }
}

String _$syncStatusStoreHash() => r'315f5dada8ca0080013e30cd330fd1a93d15955c';

/// Waktu sinkron terakhir dan penanda unggah pertama (tugas B.3.5), serta
/// pemilik data di HP (`last_user_id`, B.3.6).

@ProviderFor(syncPrefs)
final syncPrefsProvider = SyncPrefsProvider._();

/// Waktu sinkron terakhir dan penanda unggah pertama (tugas B.3.5), serta
/// pemilik data di HP (`last_user_id`, B.3.6).

final class SyncPrefsProvider
    extends $FunctionalProvider<SyncPrefs, SyncPrefs, SyncPrefs>
    with $Provider<SyncPrefs> {
  /// Waktu sinkron terakhir dan penanda unggah pertama (tugas B.3.5), serta
  /// pemilik data di HP (`last_user_id`, B.3.6).
  SyncPrefsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncPrefsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncPrefsHash();

  @$internal
  @override
  $ProviderElement<SyncPrefs> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SyncPrefs create(Ref ref) {
    return syncPrefs(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SyncPrefs value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SyncPrefs>(value),
    );
  }
}

String _$syncPrefsHash() => r'9f16c12adb79b8614f01e580b2a56b6c70428319';

/// Hitung dan hapus data langganan di HP untuk Keluar dan penjaga ganti akun
/// (tugas B.3.6), dari database yang sama dengan
/// [subscriptionRepositoryProvider].

@ProviderFor(localAccountDataStore)
final localAccountDataStoreProvider = LocalAccountDataStoreProvider._();

/// Hitung dan hapus data langganan di HP untuk Keluar dan penjaga ganti akun
/// (tugas B.3.6), dari database yang sama dengan
/// [subscriptionRepositoryProvider].

final class LocalAccountDataStoreProvider
    extends
        $FunctionalProvider<
          LocalAccountDataStore,
          LocalAccountDataStore,
          LocalAccountDataStore
        >
    with $Provider<LocalAccountDataStore> {
  /// Hitung dan hapus data langganan di HP untuk Keluar dan penjaga ganti akun
  /// (tugas B.3.6), dari database yang sama dengan
  /// [subscriptionRepositoryProvider].
  LocalAccountDataStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'localAccountDataStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$localAccountDataStoreHash();

  @$internal
  @override
  $ProviderElement<LocalAccountDataStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  LocalAccountDataStore create(Ref ref) {
    return localAccountDataStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LocalAccountDataStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LocalAccountDataStore>(value),
    );
  }
}

String _$localAccountDataStoreHash() =>
    r'52cc8cbe510e4ba12ecaa8540e17cccbde78dfdf';

/// Data langganan milik akun di HP ini (tugas B.3.6): hapus saat Keluar dan
/// penjaga ganti akun (SY-11 – SY-14).

@ProviderFor(localAccountData)
final localAccountDataProvider = LocalAccountDataProvider._();

/// Data langganan milik akun di HP ini (tugas B.3.6): hapus saat Keluar dan
/// penjaga ganti akun (SY-11 – SY-14).

final class LocalAccountDataProvider
    extends
        $FunctionalProvider<
          LocalAccountData,
          LocalAccountData,
          LocalAccountData
        >
    with $Provider<LocalAccountData> {
  /// Data langganan milik akun di HP ini (tugas B.3.6): hapus saat Keluar dan
  /// penjaga ganti akun (SY-11 – SY-14).
  LocalAccountDataProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'localAccountDataProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$localAccountDataHash();

  @$internal
  @override
  $ProviderElement<LocalAccountData> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LocalAccountData create(Ref ref) {
    return localAccountData(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LocalAccountData value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LocalAccountData>(value),
    );
  }
}

String _$localAccountDataHash() => r'571df1ae23a6bb2056ccc3e1768c81543b2b8437';

/// Menyalakan pemicu sinkronisasi otomatis (tugas B.3.5): saat dibuka,
/// setelah masuk, saat kembali dari latar belakang, dan setelah perubahan.
///
/// Helper test meng-override provider ini menjadi `false` secara bawaan,
/// supaya test lama yang membuka aplikasi tidak mengirim request atau
/// meninggalkan timer. Tombol "Sinkronkan sekarang" tetap berfungsi.

@ProviderFor(syncTriggersEnabled)
final syncTriggersEnabledProvider = SyncTriggersEnabledProvider._();

/// Menyalakan pemicu sinkronisasi otomatis (tugas B.3.5): saat dibuka,
/// setelah masuk, saat kembali dari latar belakang, dan setelah perubahan.
///
/// Helper test meng-override provider ini menjadi `false` secara bawaan,
/// supaya test lama yang membuka aplikasi tidak mengirim request atau
/// meninggalkan timer. Tombol "Sinkronkan sekarang" tetap berfungsi.

final class SyncTriggersEnabledProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Menyalakan pemicu sinkronisasi otomatis (tugas B.3.5): saat dibuka,
  /// setelah masuk, saat kembali dari latar belakang, dan setelah perubahan.
  ///
  /// Helper test meng-override provider ini menjadi `false` secara bawaan,
  /// supaya test lama yang membuka aplikasi tidak mengirim request atau
  /// meninggalkan timer. Tombol "Sinkronkan sekarang" tetap berfungsi.
  SyncTriggersEnabledProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncTriggersEnabledProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncTriggersEnabledHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return syncTriggersEnabled(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$syncTriggersEnabledHash() =>
    r'10d690e7f5ebe32c03f57b810656fd13c46795b2';

/// Pintu aplikasi ke sinkronisasi (tugas B.3.5). `keepAlive`, karena
/// menyimpan timer debounce dan waktu putaran tuntas terakhir.

@ProviderFor(syncTrigger)
final syncTriggerProvider = SyncTriggerProvider._();

/// Pintu aplikasi ke sinkronisasi (tugas B.3.5). `keepAlive`, karena
/// menyimpan timer debounce dan waktu putaran tuntas terakhir.

final class SyncTriggerProvider
    extends $FunctionalProvider<SyncTrigger, SyncTrigger, SyncTrigger>
    with $Provider<SyncTrigger> {
  /// Pintu aplikasi ke sinkronisasi (tugas B.3.5). `keepAlive`, karena
  /// menyimpan timer debounce dan waktu putaran tuntas terakhir.
  SyncTriggerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncTriggerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncTriggerHash();

  @$internal
  @override
  $ProviderElement<SyncTrigger> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SyncTrigger create(Ref ref) {
    return syncTrigger(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SyncTrigger value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SyncTrigger>(value),
    );
  }
}

String _$syncTriggerHash() => r'f110b09243358becbf5aaca64ca228b476898c5b';
