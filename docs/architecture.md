# Arsitektur — Subscription Tracker (Mobile)

Mengikuti panduan arsitektur resmi Flutter (UI layer + data layer, pola MVVM):
https://docs.flutter.dev/app-architecture/guide

## 1. Gambaran

```text
View (widget) ──► ViewModel (AsyncNotifier/StreamNotifier) ──► Repository (interface)
                                                                │
                                       tahap 1: LocalSubscriptionRepository ──► Drift (SQLite)
                                       tahap 2 (B.3): Local… menandai syncState; SubscriptionSyncService
                                                      mengirim lewat Dio → Spring Boot (bagian 7.4)

ViewModel / Repository ──► domain/logic (Dart murni: biaya, tanggal, pengingat, trial)
Repository ──► NotificationService ──► flutter_local_notifications
```

- **View** hanya menampilkan state dan meneruskan aksi pengguna ke ViewModel.
- **ViewModel** menyimpan state layar (`AsyncValue`: loading, error, data) dan memanggil repository.
  `AsyncNotifier` untuk data yang dimuat sekali (`build()` mengembalikan `Future`);
  `StreamNotifier` untuk data yang terus berubah dari `watchAll()` (`build()` mengembalikan
  `Stream`), sehingga layar diperbarui otomatis saat data berubah. Layar yang tidak memuat
  data saat dibuka (form Masuk/Daftar, tombol "Cek server") memakai `Notifier` biasa dengan
  field `isSubmitting`/`isChecking` di state. ViewModel menyiapkan teks
  tampilan (contoh `SubscriptionListItem`), jadi widget hanya menampilkan.
- **"Hari ini"** dibaca dari `todayProvider`, bukan `DateTime.now()` di widget atau ViewModel,
  supaya test bisa memakai tanggal tetap lewat override.
- **Repository** satu-satunya pintu data. Setelah menyimpan/mengubah/menghapus langganan, ia
  memakai `ReminderPlanner` (menghitung waktu) dan `NotificationService` (menjadwalkan)
  untuk memperbarui notifikasi langganan itu.
- **domain/logic** berisi fungsi murni yang mudah dites tanpa emulator.
- **Service** membungkus satu sumber eksternal (database, notifikasi, preferensi) tanpa logika bisnis.

Karena ViewModel hanya mengenal interface `SubscriptionRepository`, peralihan ke tahap 2
cukup mengganti provider repository; layar dan ViewModel tidak berubah.

## 2. Struktur folder

```text
lib/
├── main.dart                         # init timezone, notifikasi, ProviderScope, runApp
├── app.dart                          # MaterialApp.router, tema, locale id_ID
├── config/
│   └── app_constants.dart            # batas nominal, dll. (jam pengingat ada di ReminderPlanner)
├── routing/
│   └── app_router.dart               # go_router + StatefulShellRoute (3 tab)
├── domain/
│   ├── models/
│   │   ├── subscription.dart
│   │   ├── billing_period.dart       # enum WEEKLY, MONTHLY, QUARTERLY, YEARLY
│   │   ├── subscription_status.dart  # enum TRIAL, ACTIVE, PAUSED, CANCELLED, EXPIRED
│   │   ├── category.dart
│   │   └── catalog_service.dart      # dipakai rilis 2 (US-03)
│   └── logic/
│       ├── cost_calculator.dart      # BR-01, BR-02
│       ├── billing_date_calculator.dart  # BR-03, BR-13
│       ├── reminder_planner.dart     # BR-04, BR-05, BR-06 (jadwal pengingat), BR-11
│       └── trial_resolver.dart       # BR-06 (konversi trial)
├── data/
│   ├── database/
│   │   ├── app_database.dart         # kelas Drift + migrasi
│   │   ├── tables.dart
│   │   └── seed_data.dart            # kategori + katalog awal
│   ├── providers.dart                # provider Riverpod: database + repository (pilih implementasi)
│   ├── repositories/
│   │   ├── subscription_repository.dart        # interface
│   │   ├── local_subscription_repository.dart  # implementasi Drift
│   │   ├── scheduling_subscription_repository.dart # pembungkus: jadwalkan/batalkan pengingat (6.2)
│   │   ├── category_repository.dart            # interface (baca saja di tahap 1)
│   │   └── local_category_repository.dart      # implementasi Drift
│   └── services/
│       ├── subscription_maintenance_service.dart # rutinitas harian: konversi trial, roll-forward, jadwal ulang pengingat
│       ├── notification_service.dart # bungkus flutter_local_notifications + izin
│       ├── notification_permission_service.dart # requestPermissionOnce: dialog izin sekali (BR-07)
│       ├── reminder_messages.dart    # judul + isi notifikasi pengingat
│       └── settings_service.dart     # shared_preferences: pengingat bawaan (0 = mati, 6.4b)
├── ui/
│   ├── core/
│   │   ├── themes/app_theme.dart
│   │   ├── today_provider.dart       # todayProvider: tanggal hari ini tanpa jam (bisa di-override di test)
│   │   ├── daily_maintenance_provider.dart # menjalankan rutinitas harian tiap tanggal todayProvider berganti
│   │   ├── notification_permission_status_provider.dart # status izin notifikasi; refresh saat resume (6.4a)
│   │   └── widgets/
│   │       ├── app_shell.dart        # kerangka 3 tab + NavigationBar
│   │       ├── state_views.dart      # LoadingView (adaptif), ErrorView, EmptyView
│   │       └── adaptive_date_picker.dart # showAdaptiveDatePicker: Cupertino di iOS, Material di Android
│   ├── dashboard/
│   │   ├── view_models/
│   │   │   ├── dashboard_view_model.dart       # StreamNotifier + DashboardSummary
│   │   │   └── reminder_banner_view_model.dart # StreamNotifier<bool>: banner izin tampil? + tombolnya
│   │   └── widgets/
│   │       ├── dashboard_screen.dart
│   │       ├── dashboard_totals_card.dart
│   │       ├── nearest_trial_card.dart
│   │       └── reminder_permission_banner.dart # "Pengingat tidak aktif" (US-04 AC5)
│   ├── subscriptions/
│   │   ├── view_models/
│   │   │   ├── subscription_list_view_model.dart   # StreamNotifier + SubscriptionListItem
│   │   │   ├── subscription_detail_view_model.dart # StreamNotifier family(id) + SubscriptionDetail
│   │   │   └── subscription_form_view_model.dart   # AsyncNotifier + SubscriptionFormState
│   │   └── widgets/
│   │       ├── subscription_list_screen.dart
│   │       ├── subscription_detail_screen.dart
│   │       ├── subscription_form_screen.dart
│   │       ├── trial_period_fields.dart        # kolom tanggal trial + catatan pengingat (BR-06)
│   │       └── subscription_card.dart
│   └── settings/
│       ├── view_models/
│       │   ├── settings_view_model.dart         # alat uji notifikasi (debug)
│       │   └── default_reminder_view_model.dart # AsyncNotifier<int?>: pengingat bawaan (6.4b)
│       └── widgets/
│           ├── settings_screen.dart
│           └── default_reminder_section.dart    # AdaptiveSegmentedControl 1/3/7 hari/Mati
└── utils/
    ├── currency_format.dart          # BR-08 parsing, BR-12 format
    ├── date_format.dart              # BR-12
    ├── display_labels.dart           # label Indonesia untuk BillingPeriod, SubscriptionStatus, pengingat
    ├── serial_task_queue.dart        # antrean tugas async satu per satu (penjadwalan pengingat, 6.3)
    └── thousands_separator_input_formatter.dart # titik ribuan saat mengetik biaya (BR-08)

test/                                 # mencerminkan lib/
├── fakes/                            # repository palsu + data contoh, dipakai ulang antar-test
│   ├── fake_subscription_repository.dart  # watchAll dari StreamController; testSubscription()
│   └── in_memory_subscription_repository.dart # isi di memori, watchAll mengirim isi saat ini
├── domain/logic/                     # unit test semua BR
├── data/repositories/                # Drift in-memory
└── ui/                               # unit test ViewModel + widget test layar penting
```

### Tambahan Tahap 2 (B.2, login)

```text
lib/
├── config/
│   └── api_config.dart               # apiBaseUrl(): --dart-define API_BASE_URL, atau bawaan per platform
├── domain/models/
│   ├── auth_session.dart             # AuthSession: accessToken, userId, email (immutable, copyWith)
│   └── auth_failure.dart             # sealed AuthFailure: EmailTaken, InvalidCredentials, ValidationFailed,
│                                     #   SessionExpired, ServerUnreachable, ServerFailure (5xx),
│                                     #   UnexpectedFailure; getter `message` = teks milik aplikasi
├── data/
│   ├── api/
│   │   ├── api_client.dart           # Dio: baseUrl + /api/v1, timeout koneksi 5 dtk, terima 10 dtk
│   │   ├── api_error.dart            # sealed ApiError dari DioException: ApiUnreachable, ApiProblem
│   │   │                             #   (ProblemDetail), ApiInvalidResponse, ApiCancelled, ApiBadCertificate
│   │   ├── auth_failure_mapping.dart # ApiError → AuthFailure (pasangan status + code)
│   │   └── auth_interceptor.dart     # tempel Bearer token; 401 UNAUTHORIZED → sesi berakhir
│   ├── repositories/
│   │   ├── auth_repository.dart      # interface: register, login, restoreSession, fetchProfile, logout
│   │   └── remote_auth_repository.dart # implementasi lewat ApiClient + TokenStorage
│   └── services/
│       ├── token_storage.dart        # interface TokenStorage: read, write, clear
│       ├── secure_token_storage.dart # flutter_secure_storage (Keychain / Keystore), item JSON `auth_session`
│       └── server_health_service.dart # GET /actuator/health untuk alat debug
├── ui/auth/
│   ├── view_models/
│   │   ├── auth_session_view_model.dart # AuthSessionNotifier (keepAlive): sesi + alasan keluar terakhir
│   │   ├── login_view_model.dart
│   │   └── register_view_model.dart  # daftar → login otomatis
│   └── widgets/
│       ├── login_screen.dart
│       ├── register_screen.dart
│       └── auth_form_fields.dart     # kolom email + password (tombol mata), dipakai kedua layar
└── utils/
    └── auth_validators.dart          # email wajib + format sederhana, password 8–64 karakter

scripts/run_device.sh                 # iPhone asli: baca IP Mac saat itu → flutter run --dart-define
test/fakes/                           # + fake_http_adapter, offline_http_adapter, fake_token_storage,
                                      #   fake_auth_repository
```

Repository langganan, Drift, dan pengingat tidak berubah di B.2; sinkronisasi baru di B.3.

### Tambahan Tahap 2 (B.3.1, skema v2)

```text
build.yaml                            # daftar database untuk `drift_dev make-migrations`
drift_schemas/app_database/
├── drift_schema_v1.json              # snapshot skema per versi (generate, jangan diedit)
└── drift_schema_v2.json
lib/data/database/
├── app_database.steps.dart           # pembantu stepByStep + bentuk tabel per versi (generate)
├── sync_state.dart                   # enum SyncState (synced, pending*, failed)
└── client_ref.dart                   # generateClientRef(): 22 karakter base64url dari Random.secure
test/drift/app_database/
├── migration_test.dart               # validasi skema + migrasi dengan data + gagal di tengah
└── generated/                        # database per versi untuk test (generate)
```

Setiap kali skema berubah: naikkan `schemaVersion`, `dart run build_runner build`, lalu
`dart run drift_dev make-migrations` (menambah snapshot, memperbarui file steps dan
`generated/`; `migration_test.dart` yang sudah ada tidak ditimpa), lalu tulis langkah
`fromNToM` dan test datanya.

### Tambahan Tahap 2 (B.3.2, API langganan)

```text
lib/data/api/
├── subscription_dto.dart             # SubscriptionDto: fromJson ketat, toCreateJson/toUpdateJson
│                                     #   (null eksplisit, enum huruf besar), fromRow/toCompanion
├── subscription_api.dart             # SubscriptionApi: fetchAll, fetchOne, create, update, delete
└── subscription_api_failure.dart     # sealed SubscriptionApiFailure: RemoteNotFound, RemoteConflict,
                                      #   RemoteRejected, RemoteSessionExpired, RemoteUnreachable,
                                      #   RemoteServerError, RemoteUnexpected (status + code)
test/fakes/
├── subscription_examples.dart        # salinan SubscriptionExamples.java (sumber + hash di atas file)
└── subscription_server_rules.dart    # salinan aturan validasi server (sumber + hash di atas file)
```

Provider `subscriptionApiProvider` dibuat di B.3.3, tempat ia pertama kali dipakai.

### Tambahan Tahap 2 (B.3.3, push sinkronisasi)

```text
lib/data/
├── api/api_error.dart                # + ApiUnreachable.requestNotSent (7.4.2)
├── api/subscription_api_failure.dart # + RemoteUnreachable.requestNotSent
├── database/sync_state.dart          # + unconfirmedCreateVersion = -1
├── providers.dart                    # + subscriptionApiProvider, subscriptionSyncStoreProvider,
│                                     #   subscriptionSyncServiceProvider (keepAlive)
├── repositories/
│   ├── subscription_sync_store.dart  # interface SubscriptionSyncStore + PendingChange, StoreWrite
│   └── local_subscription_repository.dart # juga mengimplementasikan SubscriptionSyncStore
└── services/
    ├── sync_content.dart             # hasSameContent (15 kolom data), javaTrim (R4 no. 7)
    └── subscription_sync_service.dart # push satu putaran, konflik, SyncReport, SyncNotice
lib/ui/settings/
├── view_models/sync_debug_view_model.dart # (dihapus di B.3.7) syncDebugMessage
└── widgets/sync_debug_tile.dart      # (dihapus di B.3.7) "Sinkronkan (debug)", hanya mode debug
test/fakes/
└── fake_subscription_server.dart     # server palsu (HttpClientAdapter): offline, 401, 5xx,
                                      #   jawaban hilang, hold(method) untuk test R7
```

### Tambahan Tahap 2 (B.3.4, pull sinkronisasi)

```text
lib/data/
├── repositories/
│   ├── subscription_sync_store.dart  # + applyServerList, PullResult
│   └── local_subscription_repository.dart # applyServerList: gabung daftar server, satu transaksi
└── services/
    └── subscription_sync_service.dart # + syncAndPull (push → pull → rescheduleAll);
                                      #   sync() = push saja, @visibleForTesting
lib/ui/settings/view_models/sync_debug_view_model.dart # (dihapus di B.3.7) syncAndPull
test/fakes/
├── fake_subscription_server.dart     # + addOnServer, deleteOnServer, recreateDatabase,
│                                     #   listResponse (jawaban daftar mentah/rusak)
└── sync_dtos.dart                    # serverDto, withRemote, dataJson
```

### Tambahan Tahap 2 (B.3.5, pemicu dan status sinkron)

```text
lib/data/
├── providers.dart                    # + localChangeSignalProvider, syncStatusStoreProvider,
│                                     #   syncPrefsProvider, syncTriggersEnabledProvider,
│                                     #   syncTriggerProvider; repository diberi onChanged
├── repositories/
│   ├── scheduling_subscription_repository.dart # + onChanged (opsional) setelah tulisan berhasil
│   ├── sync_status_store.dart        # interface SyncStatusStore.watchSyncCounts + SyncCounts
│   └── local_subscription_repository.dart # juga mengimplementasikan SyncStatusStore
└── services/
    ├── local_change_signal.dart      # kabar perubahan, repository → SyncTrigger (tanpa dependensi)
    ├── sync_prefs.dart               # last_synced_at, initial_upload_done, initial_upload_count
    ├── sync_trigger.dart             # SyncTrigger: syncNow, requestSoon (debounce 2 dtk),
    │                                 #   resumed (sekali per menit), SyncMessage
    └── subscription_sync_service.dart # + SyncReport.uploaded (POST langganan baru)
lib/ui/core/auto_sync_provider.dart   # AutoSync: dibuka/setelah masuk (setelah rutinitas harian),
                                      #   keluar → batalkan debounce, resumed(); syncMessagesProvider
lib/ui/settings/
├── view_models/sync_status_view_model.dart # SyncStatusViewModel (StreamNotifier),
│                                     #   SyncNowViewModel (Notifier), lastSyncedLabel, syncNowMessage
└── widgets/sync_status_tile.dart     # "Sinkronkan sekarang" (bagian Sinkronisasi sejak P.1.5)
lib/app.dart                          # + scaffoldMessengerKey (SnackBar sinkron global), AutoSync
test/helpers/test_providers.dart      # + autoSync (bawaan false)
```

### Tambahan Tahap 2 (B.3.6, Keluar dan penjaga ganti akun)

```text
lib/data/
├── providers.dart                    # + localAccountDataStoreProvider, localAccountDataProvider
├── repositories/
│   ├── local_account_data_store.dart # interface: unsentCount (pending + failed),
│   │                                 #   deleteAllSubscriptions (satu transaksi)
│   └── local_subscription_repository.dart # juga mengimplementasikan LocalAccountDataStore
└── services/
    ├── local_account_data.dart       # erase (cancelAll + hapus di antrean pengingat, lalu status
    │                                 #   sinkron), checkSignIn, rememberOwner, acceptRestored
    ├── sync_prefs.dart               # + last_user_id, clearSyncStatus (last_user_id tetap)
    └── subscription_sync_service.dart # + pause/resume/isPaused, SyncStop.paused
lib/ui/auth/
├── view_models/guarded_sign_in.dart  # GuardedSignIn (pause → login → penjaga → resume),
│                                     #   ConfirmDiscard, switchCancelledMessage
├── view_models/auth_session_view_model.dart # sesi dipulihkan hanya untuk last_user_id
└── widgets/account_switch_dialog.dart # "Masuk dengan akun lain?" di layar Masuk/Daftar
lib/ui/settings/
├── view_models/sign_out_view_model.dart # SignOutViewModel, SignOutResult, signOutSyncTimeout
└── widgets/sign_out_dialogs.dart     # konfirmasi, "Mengirim perubahan…", perubahan belum terkirim
lib/ui/core/widgets/adaptive_dialog_action.dart # + isDefault (pilihan bawaan yang disorot)
```

### Tambahan Tahap 2 (B.3.7, uji menyeluruh dan penutupan B.3)

```text
lib/ui/settings/widgets/settings_screen.dart # baris "Sinkronkan (debug)" dihapus dari alat debug
test/data/services/
└── subscription_sync_end_to_end_test.dart # dua perangkat + satu server palsu: SY-1, SY-3,
                                           #   SY-4, SY-6, SY-7, SY-8
docs/manual_test_sync.md              # MTS-01 … MTS-13 + daftar periksa B.3.H
```

`SubscriptionSyncStore` adalah pintu data khusus petugas sinkronisasi (baca antrean, tulis
hasil server). Ia terpisah dari `SubscriptionRepository` supaya ViewModel tidak bisa
memanggilnya, tetapi diimplementasikan oleh kelas Drift yang sama dan memakai database yang
sama.

Override provider di test:

- Widget test satu layar: ganti repository dengan versi palsu
  (`subscriptionRepositoryProvider.overrideWithValue(FakeSubscriptionRepository())`) dan
  tanggal dengan `todayProvider.overrideWithValue(...)`; matikan retry otomatis Riverpod
  dengan `ProviderScope(retry: (_, _) => null)`.
- Test aplikasi penuh yang membuka layar berisi data (contoh `app_shell_test.dart`): ganti
  `appDatabaseProvider` dengan
  `AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true))`,
  karena database asli butuh plugin platform yang tidak ada di `flutter test`.

Kapan menambah lapisan: use case (`domain/use_cases/`) hanya dibuat bila sebuah logika
menggabungkan beberapa repository atau dipakai banyak ViewModel. Tahap 1 tidak membutuhkannya.

## 3. Navigasi

| Rute | Layar | Catatan |
| --- | --- | --- |
| `/` | Dashboard | Tab 1: total bulanan/tahunan, banner izin notifikasi |
| `/subscriptions` | Daftar langganan | Tab 2: semua langganan, trial ditandai |
| `/subscriptions/new` | Form tambah | Toggle free trial di form yang sama |
| `/subscriptions/:id` | Detail | Ubah, hapus, "Saya sudah membatalkan trial" |
| `/subscriptions/:id/edit` | Form ubah | Form yang sama dengan mode edit |
| `/settings` | Pengaturan | Tab 3 (sejak P.1.5, 7.3): kartu akun, Sinkronisasi, pengingat bawaan, info izin, Keluar |

Rute di bawah `/subscriptions` (form tambah, detail, form ubah) ditumpuk di navigator root
(`parentNavigatorKey`), jadi tampil di atas tab tanpa NavigationBar.

P.1 (US-17, rancangan P.1.0; dikerjakan P.1.4) menambah rute di **dalam** cabang tab
Pengaturan, jadi NavigationBar tetap terlihat. Rincian di 7.5.7.

| Rute | Layar | Catatan |
| --- | --- | --- |
| `/settings/profile` | Profil | Dibuka dari kartu akun; baris Nama, Email, Ubah password |
| `/settings/profile/name` | Ubah nama | Satu kolom, nama opsional |
| `/settings/profile/email` | Ganti email | Email baru + password saat ini |
| `/settings/profile/password` | Ganti password | Password saat ini + password baru (tombol mata, tanpa "Ulangi password") |
| `/settings/premium` | SubsTrack Premium | P.2: dibuka dari baris Premium; prototipe Upgrade (7.3) |

Tahap 2 (B.2) menambah rute di luar `StatefulShellRoute`, tanpa NavigationBar:

| Rute | Layar | Catatan |
| --- | --- | --- |
| `/loading` | LoadingView adaptif | Sekejap, selama token dibaca dari Keychain/Keystore |
| `/login` | Masuk | Banner "Sesi … berakhir" bila keluar karena 401 |
| `/register` | Daftar | Berhasil → login otomatis → Dashboard |

Login wajib (K2). Aturan `redirect`, diperiksa ulang lewat `refreshListenable` setiap sesi
berubah:

| Keadaan sesi | Membuka | Diarahkan ke |
| --- | --- | --- |
| sedang dibaca | apa saja | `/loading?from=<alamat tujuan>` |
| belum masuk (atau sesi error) | selain `/login`, `/register` | `/login` |
| sudah masuk | `/loading?from=X` | `X` bila aman, selain itu `/` |
| sudah masuk | `/login`, `/register` | `/` |
| lainnya | — | tidak dialihkan |

Aturan ini fungsi Dart murni `authRedirect` di `lib/routing/auth_redirect.dart` (B.2.7).
`from` menjaga alamat yang dibuka selama sesi dibaca; hanya alamat di dalam aplikasi
(diawali satu `/`, bukan rute login) yang diikuti. Sesi yang sedang dimuat ulang tetapi masih
punya nilai lama dibaca sebagai nilai itu. Layar Masuk tidak pernah tampil selama sesi masih
dibaca, jadi pengguna yang sudah masuk langsung melihat Dashboard setelah `/loading`.

Router tetap satu objek `keepAlive`. Ia tidak `ref.watch` sesi (router baru = riwayat tab
hilang), tetapi `ref.listen` sesi lalu menyentuh `ValueNotifier` yang dipasang sebagai
`refreshListenable`.

### Transisi halaman (F.1, 11 Des 2026)

Setiap rute di `app_router.dart` memakai `pageBuilder`, bukan `builder:`, lewat dua fungsi
pembantu:

| Fungsi | Page | Dipakai untuk | Hasil |
| --- | --- | --- | --- |
| `_page` | `MaterialPage` | Akar tiga tab; `/subscriptions/new`, `/:id`, `/:id/edit`; `/settings/profile` dan tiga layar ubahnya; `/settings/premium` (P.2) | Transisi dari `Theme.pageTransitionsTheme`: iOS geser dari kanan + geser-balik dari tepi kiri, Android transisi Material |
| `_instantPage` | `NoTransitionPage` | `/loading`, `/login`, `/register`, `StatefulShellRoute` (AppShell) | Muncul tanpa animasi |

- **Antartab** tidak pernah beranimasi: `goBranch` hanya mengganti anak `IndexedStack`, tidak
  ada halaman yang di-push.
- **Pengalihan otomatis** (Masuk → Beranda, Daftar → Beranda, Keluar atau 401 → Masuk) dan
  **Masuk ↔ Daftar** (`pushReplacement`) mengganti seluruh daftar halaman di navigator utama.
  Halaman yang datang diperlakukan sebagai push, jadi jenis Page halaman itu yang menentukan
  animasi. Karena itu Login, Register, dan shell memakai `NoTransitionPage` (K1, K2).
- Akibat K1: saat detail atau form langganan masuk di atas tab, layar tab di belakangnya diam
  (di iOS tanpa geser 1/3 ke kiri). Di Pengaturan → Profil layar belakang tetap ikut bergeser,
  karena akar tab memakai `MaterialPage`.
- Membuka alamat dalam (misalnya `/subscriptions/5`) lewat `/loading?from=` memunculkan
  detail dengan animasi push. Hanya terjadi lewat deep link, yang belum dipakai.

**Penyebab bug (temuan P.1.5).** go_router 18.0.0 pindah ke package `material_ui` dan
`cupertino_ui`. Untuk rute `builder:`, go_router memeriksa
`findAncestorWidgetOfExactType<MaterialApp>()` dengan kelas `MaterialApp` dari `material_ui`,
padahal aplikasi memakai kelas `MaterialApp` dari `flutter/material.dart`. Nama kelasnya sama,
tetapi kelasnya berbeda, sehingga pemeriksaan selalu gagal. go_router lalu memakai cadangan
`NoTransitionPage` untuk semua rute. Sejak tugas 0.4 tidak ada animasi perpindahan di kedua
platform dan tidak ada geser-balik di iOS.

**Alasan pilihan A** (`pageBuilder` → `MaterialPage` dari `flutter/material.dart`):
- Hanya satu file yang berubah, tanpa package baru dan tanpa mengubah versi go_router.
- Jenis halaman ditulis eksplisit dan tidak lagi bergantung pada tebakan go_router, jadi tetap
  benar meskipun go_router kelak mengenali `MaterialApp` yang lain.
- Transisi tetap berasal dari tema Flutter, jadi otomatis bergaya iOS di iPhone dan Material
  di Android, tanpa UI terpisah per platform.

**Setelah presentasi:** migrasi ke `MaterialApp` dari `material_ui` dapat dipertimbangkan,
karena itulah arah go_router dan Flutter. Migrasi menyentuh import Material di seluruh aplikasi
dan test, jadi terlalu besar dan berisiko sebelum presentasi. `pageBuilder` boleh tetap
dipakai setelah migrasi.

Test: `test/routing/ios_back_swipe_test.dart` (geser-balik di Profil, layar Nama, dan detail;
geser dari tengah tidak menutup) dan `test/routing/page_transition_test.dart` (tanpa animasi
push untuk pengalihan, Masuk ↔ Daftar, dan antartab; pembanding: detail beranimasi).

## 4. Skema Drift (tahap 1)

Diadaptasi dari rancangan database proyek Software Engineering. Tabel `users`, `notifications`,
`reminders`, `activity_logs`, dan `payment_methods` belum dibutuhkan di tahap 1: pengingat
disimpan sebagai kolom di langganan dan dijadwalkan di perangkat.

### `categories`

| Kolom | Tipe | Keterangan |
| --- | --- | --- |
| id | int PK autoincrement | |
| name | text, unik | Hiburan, Musik, Produktivitas, Penyimpanan Cloud, Pendidikan, Lainnya |
| icon | text | nama ikon Material |
| color | text | hex, contoh `#4F46E5` |

### `catalog_services` (seed; dipakai UI di rilis 2)

| Kolom | Tipe | Keterangan |
| --- | --- | --- |
| id | int PK | |
| name | text | Spotify, Netflix, YouTube Premium, ... |
| categoryId | int FK → categories | |
| logoAsset | text nullable | path aset lokal |
| cancellationUrl | text nullable | US-13 |
| isActive | bool, default true | US-14 menonaktifkan |

### `subscriptions`

| Kolom | Tipe | Keterangan |
| --- | --- | --- |
| id | int PK autoincrement | ID lokal |
| remoteId | int nullable | diisi tahap 2 (ID server) |
| name | text, 1–100 karakter | |
| priceIdr | int | BR-08 |
| billingPeriod | text (enum) | BR-01 |
| billingDay | int 1–31 | BR-03 |
| billingMonth | int 1–12 nullable | hanya YEARLY |
| nextPaymentDate | text `YYYY-MM-DD` | tanggal tanpa jam |
| status | text (enum) | BR-02 |
| statusChangedAt | text `YYYY-MM-DD` | BR-09 |
| categoryId | int nullable FK → categories, ON DELETE SET NULL | null = Tanpa Kategori |
| catalogServiceId | int nullable FK → catalog_services, ON DELETE SET NULL | rilis 2 |
| reminderDaysBefore | int nullable, default 3 | null = pengingat mati (BR-04) |
| trialStartDate | text nullable | BR-06 |
| trialEndDate | text nullable | BR-06 |
| priceAfterTrialIdr | int nullable | BR-06 |
| isConverted | bool, default false | BR-06 |
| createdAt, updatedAt | DateTime | |
| clientRef | text, unik (indeks) | skema v2 (B.3.1), lihat 7.4.2 |
| remoteVersion | int nullable | skema v2 |
| syncState | text (enum `SyncState`), default `pendingCreate` | skema v2 |
| syncError | text nullable | skema v2 |

Indeks: `(status)`, `(nextPaymentDate)`, `(categoryId)`, `(catalogServiceId)`, dan sejak v2
indeks unik `(clientRef)`.

Tanggal disimpan sebagai teks ISO tanpa jam supaya tidak bergeser karena zona waktu.
Konversi ke/dari `DateTime` lokal hanya di repository.

## 5. Package dan alasannya

| Package | Untuk | Alasan |
| --- | --- | --- |
| flutter_riverpod, riverpod_annotation | State + dependency injection | Sesuai AFL 1; ViewModel bisa dites tanpa BuildContext |
| drift, drift_flutter | Database lokal | Data relasional, query tanggal untuk tagihan mendatang, Stream reaktif |
| go_router | Navigasi | Rute deklaratif, ID di path, redirect untuk login tahap 2 |
| fl_chart | Grafik kategori | Rilis 2 (US-09); boleh ditambahkan saat itu |
| flutter_local_notifications | Pengingat | Muncul tanpa server dan saat aplikasi tertutup |
| timezone, flutter_timezone | Jadwal 09.00 waktu lokal | flutter_local_notifications butuh zona waktu perangkat |
| shared_preferences | Pengaturan ringan | Jarak pengingat bawaan |
| intl | Format rupiah dan tanggal Indonesia | BR-12 |
| **dev:** build_runner, drift_dev, riverpod_generator | Code generation | Drift sudah wajib build_runner, jadi Riverpod ikut memakai generator |

Tahap 2 menambah (disetujui 9 Des 2026, K1):

| Package | Untuk | Alasan |
| --- | --- | --- |
| dio | Klien HTTP | Interceptor (token dan 401 di satu tempat), timeout per request, error bertipe untuk membedakan server mati dari jawaban error. Test memakai `HttpClientAdapter` palsu, tanpa package mock |
| flutter_secure_storage | Token JWT | Keychain (iOS) dan Keystore (Android), bukan file teks shared_preferences. Di test diganti `FakeTokenStorage` lewat helper |

json_annotation + json_serializable ditunda ke B.3: B.2 hanya punya tiga bentuk JSON kecil
(`LoginResponse`, `UserProfile`, ProblemDetail), cukup `fromJson` manual. B.3 juga tidak
memakainya (S9, B.3.0): satu DTO langganan ditulis manual. B.3 tidak menambah package (S10). Versi dipasang lewat
`flutter pub add` dan dilaporkan sebelum lanjut; bila flutter_secure_storage meminta minSdk
Android lebih tinggi, dilaporkan dulu.

## 6. Pengingat: alur

1. `SchedulingSubscriptionRepository` membungkus repository data (tahap 1:
   `LocalSubscriptionRepository`). Setelah `add`/`update` berhasil, ketiga slot langganan itu
   dibatalkan, lalu `ReminderPlanner.planFor` menghitung pengingat berikutnya (atau dua untuk
   trial) dan teksnya dirakit `reminderMessage`. `delete` membatalkan ketiga slot. Perubahan
   status (batal trial, konversi, tidak aktif) tertangani dengan aturan yang sama. Gagal
   menjadwalkan (`Exception` plugin atau `ArgumentError` data) dicatat dengan `log` dan tidak
   menggagalkan penyimpanan; langkah 4 memulihkannya. *(tugas 6.2a)*
   Sebelum `add`/`update`, form ViewModel memanggil `requestPermissionOnce()` bila langganan
   punya pengingat (TRIAL, atau pengingat tagihan tidak mati). Dialog izin tampil paling banyak
   sekali; penolakan tidak menghentikan penyimpanan (BR-07). Di iOS, jadwal yang dibuat saat
   izin belum ada **tidak tercatat** sama sekali, jadi langkah 4 wajib menjadwalkan ulang.
   *(tugas 6.2b)*
2. `NotificationService` membatalkan notifikasi lama milik langganan itu, lalu menjadwalkan
   yang baru dengan `zonedSchedule` pada pukul 09.00 waktu lokal.
3. ID notifikasi: `subscriptionId × 10 + slot` (slot 0 = tagihan, 1 = trial H-2, 2 = trial H-0),
   sehingga pembatalan selalu tepat sasaran (BR-05, BR-10).
4. Saat aplikasi dibuka: konversi trial (BR-06) → roll-forward (BR-03) → jadwalkan ulang semua
   pengingat aktif, terdekat lebih dulu (BR-11). Dijalankan `dailyMaintenanceProvider` saat
   aplikasi dimulai dan lagi bila tanggal berganti saat aplikasi di-resume (tugas 5.3).
   `rescheduleAll` membaca ulang data (sudah dikonversi), mengecek tiap langganan dengan
   `planFor` (data rusak dilewati), lalu `planAll` memilih paling banyak 64. Jadwal lama
   dibersihkan dengan **selisih**, bukan `cancelAll`: ID ≥ 10 di `pendingNotifications()` yang
   tidak ada di rencana dibatalkan, lalu rencana dijadwalkan (`scheduleReminder` mengganti ID
   yang sama). Notifikasi yang sudah tampil dan notifikasi uji tidak tersentuh. Izin tidak dicek
   dan tidak diminta (BR-07). Gagal per pengingat dicatat, yang lain tetap jalan. *(tugas 6.3)*
5. Antrean jadwal: `rescheduleAll` dan bagian penjadwalan `SchedulingSubscriptionRepository`
   berjalan lewat satu `SerialTaskQueue` (`reminderScheduleQueueProvider`), supaya simpan/ubah/
   hapus yang terjadi bersamaan selalu menjadwalkan sesudahnya dengan data terbaru. Penulisan
   database dan loop konversi di `run()` tidak masuk antrean (`update` di dalamnya ikut antre,
   jadi membungkusnya akan deadlock). *(tugas 6.3)*
   Repository berhenti menunggu tugas jadwalnya setelah 5 detik (`Future.timeout` di sisi
   pemanggil, `TimeoutException` dicatat), supaya Simpan tidak berputar selamanya bila plugin
   menggantung. Tugasnya tetap berjalan di antrean, jadi urutan tidak berubah. `rescheduleAll`
   tidak diberi batas waktu karena tidak ada layar yang menunggunya.
6. Izin ditolak (US-04 AC5): `notificationPermissionStatusProvider` (`keepAlive`) membaca
   `areNotificationsEnabled()` tanpa dialog saat pertama dipakai, lalu `refresh()` dipanggil
   `SubscriptionTrackerApp` setiap resume. Bila izin berubah dari ditolak menjadi diizinkan
   (misalnya dari pengaturan HP), `refresh()` memanggil `rescheduleAll` lewat antrean yang sama
   (langkah 5). Banner dashboard tampil bila izin mati **dan** ada langganan dengan
   `ReminderPlanner.hasReminders` (TRIAL, atau ACTIVE dengan pengingat tagihan menyala); aturan
   yang sama dipakai form untuk memutuskan kapan izin diminta. Tombol banner memanggil
   `requestPermissionOnce()`: dialog tampil hanya bila belum pernah dijawab; pengaturan HP
   (`openNotificationSettings`, dari flutter_local_notifications) dibuka hanya bila hasilnya
   `previouslyDenied`. *(tugas 6.4a)*

## 7. Tahap 2: backend `substrack-api` dan login

### 7.1 Backend (B.1, selesai)

Repo terpisah `substrack-api` (publik, `~/Documents/project/substrack-api`). README di repo itu
adalah rujukan lengkap: cara menjalankan, daftar endpoint, contoh `curl`, Swagger, demo.

- Java 21, Spring Boot 4.2.0, Maven Wrapper; package per fitur (`auth`, `user`, `category`,
  `catalog`, `subscription`, `common`, `config`): Controller → Service → Repository.
- MySQL 9.5 lokal (Homebrew), skema lewat Flyway (V1 skema, V2 seed 6 kategori + 25 layanan
  dengan ID sama dengan seed Drift). Test memakai database `substrack_test`, tanpa Docker.
- Spring Security + OAuth2 Resource Server, JWT HS256 dari env `SUBSTRACK_JWT_SECRET`, berlaku
  7 hari, tanpa refresh token. Stateless: keluar cukup menghapus token di HP.
- Aturan sederhana ditegakkan dua kali: di Service (pesan bahasa Indonesia) dan sebagai CHECK
  tabel (YEARLY wajib `billing_month`, BR-04 tanpa pengingat 7 hari untuk WEEKLY, BR-06, BR-08).
- Langganan milik pengguna lain dijawab 404. `clientRef` (UUID dari HP) membuat POST
  idempoten untuk migrasi B.3; `version` untuk deteksi bentrok (409). Hapus = hard delete.
- JSON: harga integer rupiah, tanggal `YYYY-MM-DD` (kolom `DATE`, zona waktu dikunci UTC),
  enum huruf besar, sama dengan aturan data aplikasi.
- 330 test lulus di akhir B.1.9.

Perbedaan skema dengan proposal AFL 1 (rincian di README `substrack-api`, bagian "Perbedaan
dengan proposal AFL 1"): `free_trials` digabung ke `subscriptions` (hubungan satu-satu, sama
dengan Drift); `catalog_services` ditambah untuk US-03; `reminders` dan `notifications` tidak
dibuat karena pengingat dijadwalkan di HP; `payment_methods` dan `activity_logs` ditunda ke
Rilis 3. Normalisasi biaya dan konversi TRIAL → ACTIVE tetap dihitung di aplikasi karena harus
benar walaupun server mati.

### 7.2 Kontrak API yang dipakai B.2

Prefix `/api/v1`. Error berbentuk ProblemDetail: `{"status", "title", "detail", "instance",
"code", "errors"?}`, `detail` berbahasa Indonesia.

| Endpoint | Berhasil | Gagal yang ditangani aplikasi |
| --- | --- | --- |
| `POST /auth/register` `{email, password}` | 201 `{id, email, role, createdAt}` | 409 `EMAIL_TAKEN` "Email sudah digunakan"; 400 `VALIDATION` + `errors.email` / `errors.password` |
| `POST /auth/login` `{email, password}` | 200 `{accessToken, tokenType, expiresIn, user{…}}` | 401 `INVALID_CREDENTIALS` "Email atau password salah"; 400 `VALIDATION` |
| `GET /auth/me` (token) | 200 `{id, email, role, createdAt}` | 401 `UNAUTHORIZED` "Sesi tidak valid atau sudah berakhir. Silakan masuk kembali." |
| `GET /actuator/health` (tanpa prefix) | 200 `{"status":"UP"}` | — (alat cek server versi debug) |

- 401 punya dua arti. `INVALID_CREDENTIALS` = password salah, tetap di layar login.
  `UNAUTHORIZED` = token tidak sah, keluar. Aplikasi membedakannya lewat `code`.
- Server mengabaikan header `Authorization` di register/login dan menormalisasi email (trim +
  huruf kecil). Aplikasi tetap melakukan trim sebelum mengirim.
- Password di server: 8–64 karakter dan ≤ 72 byte UTF-8. Form daftar memvalidasi 8–64
  karakter; batas byte ditangani pesan `errors.password` dari server.
- Endpoint langganan, kategori, dan katalog (lihat README `substrack-api`) baru dipakai B.3.
- Endpoint profil (`PATCH /auth/me`, `PUT /auth/me/email`, `PUT /auth/me/password`) dan
  field `displayName` di `UserResponse` direncanakan di P.1.1–P.1.2; kontraknya di 7.5.2.

### 7.3 Aplikasi di B.2

Uji acceptance US-01: `docs/acceptance_test_mvp.md` bagian 4; langkah uji manual:
`docs/manual_test_auth.md` (tugas B.2.9).

```text
LoginScreen / RegisterScreen ──► LoginViewModel / RegisterViewModel (Notifier, autoDispose)
                                        │           AuthSessionNotifier (keepAlive) ◄── redirect router
                                        ▼                    ▲
                                 AuthRepository (interface) ─┘
                                        │ RemoteAuthRepository
                                        ├──► ApiClient (Dio + AuthInterceptor) ──► substrack-api
                                        └──► TokenStorage ──► SecureTokenStorage
```

- **Alamat server dari satu tempat:** `apiBaseUrl()` di `lib/config/api_config.dart` memakai
  `--dart-define=API_BASE_URL=…` bila ada, selain itu `http://10.0.2.2:8080` (emulator
  Android) atau `http://localhost:8080` (iOS Simulator). `apiBaseUrlProvider` memanggilnya
  supaya test bisa meng-override. iPhone asli memakai `scripts/run_device.sh`, yang membaca IP
  Mac setiap kali dijalankan (`ipconfig getifaddr en0`, lalu `en1`); IP tidak pernah disimpan
  di repo karena berubah-ubah di hotspot.
- **HTTP lokal sesempit mungkin:** iOS `NSAllowsLocalNetworking` (bukan
  `NSAllowsArbitraryLoads`) + `NSLocalNetworkUsageDescription` untuk dialog izin Jaringan Lokal
  di iPhone asli. Android hanya di source set `debug`: `network_security_config.xml` dengan
  `localhost`, `127.0.0.1`, `10.0.2.2`. Android tidak mendukung rentang IP, jadi HP Android
  asli ditambahkan per IP bila benar-benar dipakai (K5).
  Pengaturan ATS dan `network_security_config` tetap terpasang sebagai pagar untuk kode
  bawaan platform (misalnya WebView atau plugin native), tetapi terbukti **tidak membatasi
  dio**: dio memakai `HttpClient` dari `dart:io`, yang membuka socket sendiri, sehingga di
  emulator Android dan iOS Simulator HTTP ke IP Mac maupun `http://example.com` tetap
  tersambung (percobaan B.2.1, `docs/progress.md`). Alamat koneksi aplikasi hanya ditentukan
  oleh `api_config.dart`. `NSLocalNetworkUsageDescription` tetap dibutuhkan, karena izin
  Jaringan Lokal di iPhone asli berlaku untuk semua socket.
- **Token (B.2.3):** seluruh sesi (`accessToken`, `userId`, `email`) disimpan sebagai satu
  item JSON `auth_session` di Keychain/Keystore, supaya email tetap tersedia saat server mati
  dan token tidak pernah tersimpan tanpa pemiliknya. Isi yang rusak dibaca sebagai belum masuk
  dan dihapus.
  - iOS: `KeychainAccessibility.first_unlock_this_device`, `synchronizable: false`. Tidak ikut
    iCloud Keychain dan tidak dipulihkan ke perangkat lain; tetap terbaca saat layar terkunci
    setelah HP dibuka sekali sejak dinyalakan. `unlocked_this_device` ditolak karena gagal
    dibaca saat aplikasi bangun di latar belakang dengan layar terkunci; `passcode` ditolak
    karena gagal di HP tanpa kode sandi, termasuk Simulator.
  - Android: `AndroidOptions` bawaan. Kunci di Keystore tidak bisa keluar dari perangkat; data
    yang dipulihkan tanpa kuncinya dihapus plugin (`resetOnError`) sehingga terbaca kosong.
    `allowBackup="false"` tidak dipakai karena akan ikut menghentikan cadangan database
    Drift. Sebagai gantinya (B.2.5), file `shared_prefs` plugin dikecualikan dari cadangan:
    `res/xml/data_extraction_rules.xml` (API 31+, `cloud-backup` dan `device-transfer`) dan
    `res/xml/backup_rules.xml` (API 30 ke bawah), dipasang di manifest `main` supaya berlaku
    juga di build release. Isinya hanya `exclude`, jadi file lain tetap dicadangkan. Nama
    file dipastikan di emulator (plugin 11.2.0): `FlutterSecureStorage.xml`,
    `FlutterSecureKeyStorage.xml`, `FlutterSecureStorageConfiguration:FlutterSecureStorage.xml`.
    Bila versi plugin berubah, periksa ulang dengan
    `adb shell run-as com.hafizadra.subscription_tracker ls shared_prefs`.
  - Penanda instal ulang: iOS menyimpan Keychain walau aplikasi dihapus. Sebelum operasi
    pertama (`read`, `write`, atau `clear`), `SecureTokenStorage` memeriksa `auth_installed` di
    shared_preferences, sekali per proses. Bila belum ada: hapus `auth_session`, baru tulis
    penanda (bila mati di antaranya, penghapusan diulang dan itu aman). Operasi yang dipanggil
    bersamaan menunggu pemeriksaan yang sama. Bila pemeriksaan gagal, error diteruskan dan
    pemeriksaan diulang di operasi berikutnya.
  - Test: helper memberi `FakeTokenStorage` kosong (parameter `tokenStorage`) dan
    `OfflineHttpAdapter` lewat `apiHttpAdapterProvider` (parameter `httpAdapter`), sehingga
    tidak ada test yang menyentuh Keychain asli atau membuka socket. Test `SecureTokenStorage`
    memakai `setTestSecureStorage()` (penyimpanan di memori milik plugin).
  Kedaluwarsa token tidak dicek di HP (K4); hanya 401 `UNAUTHORIZED` dari server yang
  mengeluarkan pengguna, lewat `AuthInterceptor`.
  - Cache memori (B.2.8): `tokenStorageProvider` = `CachedTokenStorage(SecureTokenStorage())`.
    Hanya pembacaan pertama yang menyentuh Keychain/Keystore; `read` bersamaan menunggu satu
    pembacaan. `write`/`clear` mengosongkan memori dulu dan mengisinya hanya bila berhasil;
    bila gagal, pembacaan berikutnya kembali ke Keychain. `read` yang gagal tidak diingat.
    Repository dan interceptor memakai objek yang sama, jadi masuk/keluar langsung terlihat.
- **AuthRepository (B.2.4):** interface `AuthRepository`, implementasi `RemoteAuthRepository`
  (`ApiClient` + `TokenStorage`), provider `authRepositoryProvider`. Kegagalan dilempar sebagai
  `AuthFailure`; semua `DioException` lewat `authFailureFrom(ApiError.fromDioException(e))`
  tanpa aturan khusus per endpoint.
  - `register` tidak membuat sesi (server tidak memberi token); ViewModel memanggil `login`
    sesudahnya. `login` menyimpan sesi lalu mengembalikannya. Email dikirim dengan `trim()`,
    password apa adanya; email sesi diambil dari jawaban server (sudah huruf kecil).
  - Body 2xx yang tidak sesuai kontrak (kolom hilang atau bertipe salah, HTML dari login Wi-Fi
    publik) → `ApiInvalidResponse` → `UnexpectedFailure`; isi body tidak disimpan karena bisa
    memuat token.
  - Kegagalan `TokenStorage` (`Exception`, misalnya `PlatformException`) dicatat lewat logger
    yang bisa diganti (bawaan `dart:developer log`, nama `AuthRepository`) tanpa isi sesi, lalu
    menjadi `UnexpectedFailure`; `Error` (bug) tetap terlempar. Login berhasil di server tetapi
    gagal disimpan = gagal, supaya pengguna tidak masuk hanya di memori. Logout yang gagal
    menghapus juga dilaporkan, supaya pengguna tahu masih masuk.
  - `restoreSession` hanya membaca HP dan tidak pernah melempar: gagal baca → `null`
    (dianggap belum masuk), dicatat, sesi **tidak** dihapus.
  - `fetchProfile(session)` memasang `Authorization: Bearer` sendiri lewat `Options`, karena
    yang diperiksa adalah sesi yang diberikan, bukan sesi tersimpan; **`AuthInterceptor`
    tidak menimpa header `Authorization` yang sudah ada.** 401 `UNAUTHORIZED` → `SessionExpired` tanpa menghapus sesi
    (itu tugas interceptor). Email baru ditulis hanya bila sesi tersimpan masih memakai token
    yang sama, sehingga keluar atau ganti akun selama request berjalan tidak dibatalkan. `id`
    yang berbeda dengan sesi → `UnexpectedFailure`.
- **Layar Masuk (B.2.5):** `AuthSessionNotifier` (keepAlive, `AsyncNotifier<AuthSession?>`)
  memulihkan sesi lewat `restoreSession` dan diisi `signedIn` setelah login. Login yang
  selesai sebelum pemulihan dari HP tidak ditimpa hasil pemulihan yang lebih lama.
  `LoginViewModel` (`Notifier<LoginState>`, autoDispose) mengabaikan kirim kedua selama
  `isSubmitting` dan hanya menangkap `AuthFailure`. Penempatan pesan: `ValidationFailed`
  dengan kunci `email`/`password` → di bawah kolomnya (pesan server, hilang saat kolom
  diketik); selain itu `failure.message` di atas tombol. `InvalidCredentials` mengosongkan
  password saja. `SessionExpired` saat login hanya ditampilkan, sesi tidak diubah. Validasi
  di HP: email wajib + format longgar (ada `@`, tanpa spasi, setelah trim), password wajib
  tanpa cek panjang. Password tidak pernah di-trim; email di-trim oleh repository dan
  server (`LoginRequest`). Baris debug "Layar Masuk (sementara)" dan `context.go('/')`
  setelah masuk dari B.2.5/B.2.6 dihapus di B.2.7; sekarang redirect yang memindahkan
  pengguna setelah `signedIn`.
- **Layar Daftar (B.2.6):** `RegisterViewModel` (`Notifier<RegisterState>`, autoDispose)
  memanggil `register` lalu `login` dengan email dan password yang sama, dan mengembalikan
  `RegisterResult` (`ignored`, `failed`, `signedIn`, `accountCreated`). Repository dan
  notifier sesi diambil sebelum `await` pertama supaya login otomatis tetap selesai walau
  layar ditutup. Login otomatis gagal → `accountCreated` → layar Masuk lewat
  `pushReplacement` dengan `AuthPrefill` (email + "Akun berhasil dibuat. Silakan masuk.");
  daftar tidak diulang. Penempatan pesan: `EmailTaken` → "Email sudah digunakan" di bawah
  kolom email (dicatat sebagai pesan kolom, hilang saat diketik); `ValidationFailed` per
  kolom seperti layar Masuk; selain itu di atas tombol. Tautan Masuk ⇄ Daftar memakai
  `pushReplacement` dan membawa email lewat `extra` (bukan query, supaya tidak tercatat di
  alamat). Password tidak pernah dibawa antar layar.
  **Validasi di HP tidak boleh lebih ketat dari server** (`RegisterRequest.java`).
  Validasi email penuh (`@Email` Hibernate: label domain, tanda kutip, IDN) hanya ada di
  server; aplikasi hanya mencegah kesalahan yang jelas: wajib diisi (kosong menurut
  `isBlank` Java), maks 254 karakter setelah trim, dan ada `@`. Spasi tidak dicek, karena
  server menerima bagian lokal berkutip seperti `"a b"@c.com`. Kasus lain (misalnya `a@b.`)
  dikirim, dan `errors.email` dari server tampil di bawah kolom. Password sama persis dengan
  server: NotBlank (`isBlank` Java, spasi tak-putus U+00A0 bukan spasi), 8–64 unit UTF-16,
  maks 72 byte UTF-8 dihitung seperti `getBytes` Java (surrogate tunggal = 1 byte), dengan
  urutan dan teks pesan yang sama (NotBlank → Size → MaxUtf8Bytes).
- **`AuthInterceptor` (B.2.8)**, dipasang di `apiClientProvider`:
  - Request: `Authorization: Bearer <token>` dari `TokenStorage` hanya untuk alamat
    `/api/v1/…` selain `/auth/login` dan `/auth/register`. Alamat di luar `/api/v1`
    (`/actuator/health`) dan request yang sudah membawa `Authorization` (huruf besar-kecil
    tidak dibedakan; misalnya `fetchProfile`) tidak diubah. Belum masuk → tanpa header.
    Sesi tidak terbaca (Keychain terkunci) → request **tidak dikirim** (`DioException` →
    `UnexpectedFailure`), karena request tanpa token akan dijawab 401 dan mengeluarkan
    pengguna yang sesinya masih sah.
  - Error: 401 dengan `code: UNAUTHORIZED` atas request yang membawa token (dan bukan
    login/register) → token itu dikirim ke `SessionRejectionSignal`, lalu error diteruskan
    apa adanya (pemanggil tetap menerima `SessionExpired`). 401 `INVALID_CREDENTIALS`, 401
    tanpa `code`, 403, 5xx, dan server mati tidak dilaporkan.
  - Interceptor tidak mencetak apa pun dan tidak ada `LogInterceptor`, supaya token tidak
    masuk log.
- **Sinyal sesi ditolak (B.2.8):** `SessionRejectionSignal` (stream broadcast, provider
  keepAlive) memisahkan lapisan: interceptor hanya menulis token yang ditolak,
  `AuthSessionNotifier` membacanya. Lapisan data tidak mengenal ViewModel, dan tidak ada
  lingkaran repository → ApiClient → interceptor → repository.
- **Sesi berakhir (B.2.8):** `AuthSessionNotifier` menerima token yang ditolak:
  - Diabaikan bila token itu bukan token sesi saat ini (sudah keluar, atau sudah masuk lagi
    dengan token baru) atau sedang dikeluarkan. Beberapa 401 hampir bersamaan → `logout()`
    sekali.
  - Selain itu `AuthRepository.logout()` → state `null` → `sessionNoticeProvider` diisi
    `SessionExpired().message` ("Sesi tidak valid atau sudah berakhir. Silakan masuk
    kembali."). Redirect B.2.7 membawa ke `/login`, yang menampilkan pemberitahuan itu di
    slot pemberitahuan (urutan: pesan error login → pemberitahuan sesi → `prefill.notice`).
    Pemberitahuan berupa satu nilai, bukan antrean, jadi tidak muncul berkali-kali; dikosongkan
    saat `signedIn` dan `signOut`.
  - Login baru selama penghapusan berjalan tidak dibatalkan.
  - **Bila sesi gagal dihapus, pengguna tetap dikeluarkan** (berbeda dengan "Keluar" manual).
    Alasannya: server sudah menyatakan token itu tidak sah, jadi tetap masuk hanya
    menghasilkan 401 berulang tanpa jalan keluar. Pada "Keluar" manual token masih sah, jadi
    terlihat keluar padahal token tersimpan akan menyesatkan. Kegagalannya dicatat
    repository tanpa token. Token mati yang tertinggal ditimpa login berikutnya, atau dipulihkan
    saat aplikasi dibuka lalu ditolak lagi oleh `GET /auth/me` sehingga penghapusan dicoba
    ulang.
  - Data Drift, antrean, dan pengingat tidak disentuh (K3 tetap berlaku untuk 401, SY-13).
- **Saat start (B.2.8):** sesi yang dipulihkan dari HP (bukan sesi dari login yang baru
  terjadi) diperiksa dengan `GET /auth/me` di latar belakang setelah `build` selesai, tanpa
  menahan layar. 200 → email di state diperbarui (bila token masih sama); 401
  `UNAUTHORIZED` → keluar lewat sinyal di atas; gagal jaringan, 5xx, atau jawaban rusak →
  diabaikan, tetap masuk (K4). Container yang dibuang selama request berjalan tidak
  menyentuh state (`ref.mounted`).
- **Bagian Akun di Pengaturan** (dibuat di B.2.7, dilengkapi kemudian). Keadaan sebelum
  P.1.5: Pengingat bawaan → Akun (email, "Sinkronkan sekarang" (B.3.5, 7.4.3), "Keluar") →
  alat debug. Kartu akun, bagian Sinkronisasi, dan Keluar tidak tampil bila belum masuk
  (hanya terjadi di test widget).
  **Tata letak final (keputusan P9, P.1.0, 11 Des 2026; selesai di P.1.5)** menggantikan
  catatan lama "letak bagian Akun bersifat sementara" dan urutan rencana lama (email →
  Sinkronkan → Profil → Premium → Keluar). Baris email dan "Profil" digabung menjadi satu
  kartu akun, dan Keluar dipisah ke bawah:

  ```text
  Pengaturan
  ┌──────────────────────────────────────────┐
  │ (H) Hafiz Adra                         › │  ← kartu akun; ketuk → /settings/profile
  │     hafiz@contoh.com                     │     tanpa nama: judul = email, subjudul "Atur profil"
  ├──────────────────────────────────────────┤
  │ ★ SubsTrack Premium                    › │  ← P.2; kartu sendiri, lihat "Hasil P.2"
  └──────────────────────────────────────────┘
  Sinkronisasi
    ⟳ Sinkronkan sekarang                       (SyncStatusTile yang sudah ada)
  Pengingat bawaan
    [1 hari | 3 hari | 7 hari | Mati]
  ┌──────────────────────────────────────────┐
  │ Keluar                                   │  ← merah, kelompok sendiri
  └──────────────────────────────────────────┘
  (debug) Kirim notifikasi uji · Notifikasi terjadwal · Cek server
  ```

  - Alasan: pola umum Pengaturan iOS (kartu Apple Account) dan Android (kartu akun Google);
    Premium mudah terlihat saat presentasi; Keluar (sejak S7 menghapus data HP) jauh dari
    baris yang sering diketuk.
  - Kartu akun: lingkaran inisial dari huruf pertama nama, atau email bila nama kosong;
    tanpa foto profil.
  - **Premium (T2):** P.1 tidak membuat baris kosong atau baris "Segera hadir" (prinsip
    B.2.7). P.2 menyisipkan satu baris di antara kartu akun dan Sinkronisasi; sampai itu
    selesai, kartu akun langsung diikuti bagian Sinkronisasi.
  - `AccountSection` dipecah menjadi `AccountCard`, `SyncSection` (`SyncStatusTile` yang
    sudah ada), dan `SignOutTile` (logika `_signOut` dipindah apa adanya; perilaku Keluar
    tidak berubah). Komentar "sementara" di `settings_screen.dart` dan `account_section.dart`
    diganti rujukan ke bagian ini.
  - Test widget lama yang gagal karena "Keluar" pindah ke bawah dilaporkan satu per satu
    sebelum diubah, dan hanya cara menemukannya yang diubah (risiko R5, `docs/roadmap.md` P.1.5).
  - **Hasil P.1.5 (11 Des 2026):** `account_section.dart` dihapus dan dipecah menjadi
    `account_card.dart` (`AccountCard`, `accountInitial`), `sync_section.dart` (judul
    "Sinkronisasi" + `SyncStatusTile`), dan `sign_out_tile.dart` (`Divider` + baris Keluar;
    `_signOut` dipindah apa adanya). Judul "Akun" dan keterangan "Akun yang sedang dipakai"
    tidak ada lagi (D1, D3). Slot Premium hanya komentar penanda di `SettingsScreen` (D2).
    Kartu: `Card.filled` + `ListTile`; inisial per *grapheme* (`String.characters`, diekspor
    `flutter/widgets.dart`, tanpa package baru); judul/subjudul satu baris berelipsis.
    Pembaca layar: lingkaran inisial di `ExcludeSemantics`; kartu dibacakan sebagai satu node
    (`MergeSemantics`): label "nama⏎email" (atau "email⏎Atur profil"), petunjuk
    "Membuka Profil", tombol. `ListTile` Material sendiri sudah menggabungkan semantics;
    `MergeSemantics` dipasang eksplisit supaya tetap berlaku bila baris diganti widget iOS.
  - **Hasil P.2 (12 Des 2026):** `PremiumTile` (`premium_tile.dart`) menggantikan komentar
    penanda. Berbeda dari diagram, baris ini **kartu sendiri** (`Card.filled` + `ListTile`) tepat
    di bawah kartu akun, bukan bagian dari kartu akun: kartu akun dibacakan pembaca layar sebagai
    satu node (`MergeSemantics`), jadi Premium di dalamnya ikut terbaca sebagai bagian tombol
    Profil. Subjudul "Multi-perangkat, ekspor, analisis" (sinkronisasi satu perangkat sudah
    termasuk paket Gratis); petunjuk pembaca layar "Membuka halaman Premium"; tidak tampil bila
    belum masuk. Halaman `/settings/premium` (`PremiumScreen`): tiga keunggulan dan keterangan
    paket Gratis dari tabel requirements.md bagian 6, pilihan Bulanan/Tahunan
    (`AdaptiveSegmentedControl`, harga di `PremiumPlan` sebagai `int`: 12900 dan 99000), tombol
    "Upgrade" → `PremiumDemoDialog` (`AlertDialog.adaptive`, satu tombol "Mengerti"). Batas
    paket Gratis hanya informasi; tidak ada yang diblokir dan tidak ada request ke server.
  - **Premium tanpa ViewModel (keputusan pemilik, P.2):** paket yang dipilih disimpan di
    `State` milik `PremiumScreen` (`StatefulWidget`). Alasannya: ini keadaan tampilan sementara
    yang tidak dimuat, tidak disimpan, dan tidak dikirim ke mana pun, jadi tidak ada repository
    yang perlu dipanggil dan tidak perlu ViewModel. Bila kelak pilihan paket dikirim ke server
    atau disimpan, keadaan itu pindah ke ViewModel seperti layar lain.
- **Keluar** *(sejak B.3.6: S7, menggantikan K3; rincian 7.4.6)*: dialog
  `AlertDialog.adaptive` ("Keluar dari akun?" / "Data langganan akan dihapus dari HP ini.
  Data tetap tersimpan di akunmu."), lalu `SignOutViewModel`: putaran sinkronisasi dengan
  dialog proses, peringatan bila masih ada perubahan belum terkirim, hapus data dan
  pengingat dari HP, dan terakhir `AuthSessionNotifier.signOut()` → `AuthRepository.logout()`
  (hanya sesi, tanpa request ke server). Selama proses, state sesi tidak dijadikan loading
  (router akan memantulkan ke `/loading`). Bila data atau sesi gagal dihapus, pengguna tetap
  masuk dan muncul SnackBar "Gagal keluar. Coba lagi.", supaya tidak terlihat keluar padahal
  token masih tersimpan. *(Sampai B.3.5: teks "Data langganan di HP ini tetap tersimpan." dan
  data tidak disentuh, K3.)*
- **Belum masuk tetap menjalankan pengingat:** rutinitas harian di `app.dart` tidak
  bergantung pada rute. Sejak B.3.6 Keluar membatalkan semua pengingat dan menghapus
  datanya, jadi yang masih berbunyi saat belum masuk hanya pengingat milik sesi yang
  berakhir (401, SY-13) atau data tahap 1 yang belum pernah masuk. Isi notifikasi tidak
  diubah (S8).
- **Test (B.2.7):** helper bawaan **sudah masuk** (`FakeTokenStorage(testSession)`), sehingga
  test lama yang membuka aplikasi tidak tertahan di layar Masuk. Keadaan belum masuk:
  `tokenStorage: FakeTokenStorage()` atau `authRepository: FakeAuthRepository()`.
  Sejak B.2.8 setiap test yang membaca sesi dengan bawaan helper mengirim satu `GET
  /auth/me` ke `OfflineHttpAdapter` (gagal diam-diam, tetap masuk); test yang menghitung
  request perlu memperhitungkannya.
- **Pemetaan error (B.2.2):** `DioException` → `ApiError` → `AuthFailure`. Yang dicocokkan
  pasangan status + `code`: 409 `EMAIL_TAKEN`, 401 `INVALID_CREDENTIALS`, 401 `UNAUTHORIZED`,
  400 `VALIDATION`. Pasangan lain jatuh ke aturan status: 5xx → `ServerFailure`, selain itu
  `UnexpectedFailure` (termasuk 401 tanpa `code`, sehingga hanya `UNAUTHORIZED` yang
  mengeluarkan pengguna). Body bukan ProblemDetail (HTML proxy, `/error` bawaan Spring) tetap
  memakai status-nya. Body ber-header JSON yang rusak kehilangan status di dio
  (`unknown` + `FormatException`) → `UnexpectedFailure`. Dibatalkan dan sertifikat ditolak →
  `UnexpectedFailure`, bukan `ServerUnreachable`, supaya masalah keamanan tidak tersamar
  sebagai server mati.
- **Sumber teks pesan:** teks milik aplikasi (`AuthFailure.message`), bukan `detail` dari
  server, juga untuk `code` yang tidak dikenal. Alasannya: kalimat atau bahasa server bisa
  berubah tanpa rilis aplikasi, body bisa berasal dari proxy atau `/error` Spring yang
  berbahasa Inggris, dan teks aplikasi bisa diuji tanpa server. `detail` hanya disimpan untuk
  debug. Pengecualian: pesan per kolom `errors` dipakai apa adanya, karena server tidak
  mengirim nama aturan yang dilanggar (misalnya batas 72 byte UTF-8) sehingga aplikasi tidak
  bisa menyusun kalimatnya sendiri. Risikonya bahasa berbeda bila server berganti bahasa;
  dampaknya kecil karena form memvalidasi email dan 8–64 karakter di HP. Bila server kelak
  mengirim kode aturan per kolom, aplikasi beralih ke teks sendiri.
- **Server mati:** `connectionError`, `connectionTimeout`, `receiveTimeout`, `sendTimeout` →
  `ServerUnreachable`, ditampilkan sebagai pesan, tidak crash. 5xx → "Terjadi kesalahan di
  server. Coba lagi nanti." Pengguna yang sudah masuk tetap bisa memakai data lokal seperti
  tahap 1; pengguna yang belum pernah masuk tertahan di layar login sampai server menyala
  (harga dari K2).

### 7.4 B.3: sinkronisasi langganan (rancangan B.3.0; selesai B.3.7, 10 Des 2026)

**Status:** B.3.0–B.3.7 selesai; tersisa B.3.H (uji iPhone asli, digabung dengan B.2.H).
Bukti per kriteria: `docs/acceptance_test_mvp.md` bagian 5; uji manual
`docs/manual_test_sync.md`. Sejak B.3.7 sinkronisasi manual hanya lewat "Sinkronkan
sekarang" di bagian Sinkronisasi (bagian Akun sebelum P.1.5); baris debug "Sinkronkan
(debug)" dihapus, dan `SubscriptionSyncService.sync()` (push saja) tetap
`@visibleForTesting`. Batasan yang
diketahui: 7.4.6 (HP dari B.3.5 tanpa `last_user_id`) dan 7.4.7 (database server dibuat
ulang).

Keputusan S1–S10 (disetujui 9 Des 2026) ada di `docs/progress.md` entri B.3.0; rencana lengkap
di luar repo: `~/Documents/project/_review/b3_rencana.md`. Kriteria penerimaan: SY-1 … SY-16
di `docs/requirements.md` bagian 3. Rancangan lama ("`SyncedSubscriptionRepository` menulis
ke server dulu") dibatalkan.

**Yang disinkronkan (S1):** hanya tabel `subscriptions`, termasuk kolom trial dan
`reminderDaysBefore`. Kategori dan katalog tetap seed lokal (ID sama dengan seed server).
Pengaturan (pengingat bawaan, penanda izin, penanda 7.5b) dan jadwal notifikasi tetap lokal;
jadwal dihitung ulang dari data setelah sinkronisasi. `substrack-api` tidak diubah.

#### 7.4.1 HP lebih dulu dengan antrean kirim (S2)

Simpan, ubah, dan hapus tetap menulis ke Drift seperti tahap 1 dan langsung selesai; baris
ditandai "belum terkirim". Pengiriman ke server berjalan terpisah. Offline tidak berbeda dari
online bagi layar, dan ViewModel serta UI tidak berubah.

```text
ViewModel ──► SchedulingSubscriptionRepository ──► LocalSubscriptionRepository ──► Drift
                     │ (pengingat, sudah ada)            (menandai syncState)
                     └──► SyncTrigger.requestSoon() ──► SubscriptionSyncService
                                                          ├─ push/pull ──► SubscriptionApi ──► Dio
                                                          └─ selesai ──► rescheduleAll
```

- Model domain `Subscription` **tidak berubah**. Kolom sinkron hanya dikenal tabel Drift,
  repository lokal, dan `SubscriptionSyncService`.
- `SubscriptionApi` (`lib/data/api/`) memakai `ApiClient` yang sama, jadi token dan aturan 401
  `AuthInterceptor` (7.3) berlaku tanpa perubahan.
- JSON manual (S9): `SubscriptionDto` dengan `fromJson`/`toJson` sendiri, tanpa
  `json_serializable`. Kunci JSON sama dengan kolom Drift; enum dikirim huruf besar (`ACTIVE`)
  padahal Drift menyimpan `.name` huruf kecil, jadi DTO yang memetakannya. Kolom null tetap
  dikirim sebagai `null` (server tidak mengisi bawaan, lihat R4 di bawah). Test bolak-balik
  memakai contoh `SubscriptionExamples` dari backend.
- Tanpa package baru (S10): `clientRef` dibuat dengan `Random.secure()`.

#### 7.4.2 Kolom sinkron di Drift (skema v2)

| Kolom | Isi |
| --- | --- |
| `remoteId` | sudah ada sejak tahap 1 (nullable, unik); diisi setelah POST berhasil |
| `clientRef` (baru) | 22 karakter base64url acak dari `Random.secure()`, dibuat saat baris dibuat; unik. Cocok dengan pola server `^[A-Za-z0-9_-]{1,64}$` |
| `remoteVersion` (baru) | `version` server terakhir yang diketahui; null bila belum pernah terkirim; **-1** (`unconfirmedCreateVersion`, B.3.3) bila POST sudah dikirim tetapi jawabannya belum diterima |
| `syncState` (baru) | `synced`, `pendingCreate`, `pendingUpdate`, `pendingDelete`, `failed` |
| `syncError` (baru, nullable) | pesan 400 dari server untuk baris `failed` |

- `add` → `pendingCreate`. `update` → `pendingUpdate` (tetap `pendingCreate` bila belum pernah
  terkirim; `failed` kembali ke pending karena pengguna mengubahnya).
- `delete` baris yang punya `remoteId` → `pendingDelete` (*tombstone*), tidak langsung
  dihapus, supaya DELETE ke server tidak terlupa saat offline. Baris tanpa `remoteId` langsung
  dihapus, **kecuali** `remoteVersion = -1`: POST-nya mungkin sudah tersimpan di server, jadi
  baris itu juga menjadi tombstone (push: POST ulang dengan `clientRef` yang sama untuk
  mendapat `remoteId`, lalu DELETE). Ini juga berlaku untuk baris `failed` yang pernah
  dicoba POST: 400 tidak melepas penanda -1, karena server memeriksa aturan sebelum
  `clientRef`, jadi 400 tidak menjamin baris itu belum pernah tersimpan. Menghapusnya
  membuat tombstone singkat ("1 perubahan belum terkirim" di bagian Sinkronisasi) sampai putaran
  berikutnya mengirim POST ulang, dijawab 400, lalu tombstone dibuang (ditemukan di uji
  manual B.3.5, test `subscription_sync_failed_tombstone_test.dart`). `watchAll` dan
  `getById` tidak menampilkan baris `pendingDelete`. Pengingat
  dibatalkan saat itu juga (BR-10), bukan menunggu server.
- Penanda -1 (B.3.3) dipasang tepat sebelum POST dan diganti `version` server saat jawaban
  datang. Bila POST gagal dan request **pasti belum terkirim** (`requestNotSent`), penanda
  dikembalikan ke null. Dio 5 `IOHttpClientAdapter` melempar `connectionTimeout` dan
  `connectionError` + `SocketException` (koneksi ditolak, tanpa jaringan, host tidak dikenal)
  dari `openUrl`, sebelum request ditulis, jadi keduanya `requestNotSent = true`.
  `sendTimeout`, `receiveTimeout`, `connectionError` + `HttpException` ("Connection closed
  before full header was received"), dan `unknown` + `SocketException` terjadi setelah
  request mungkin sampai, jadi -1 tetap. Nilai -1 tidak pernah keluar ke server: baris
  diubah ke DTO dengan `remoteVersion` null, dan PUT hanya untuk baris yang punya
  `remoteId`. Skema v2 tidak punya CHECK pada `remote_version`, jadi tidak ada migrasi.
- **ID lokal tidak pernah berubah**, jadi ID notifikasi (`id × 10 + slot`, bagian 6) tetap
  stabil. Baris yang baru datang dari server mendapat ID lokal baru.
- Migrasi v1 → v2 (migrasi pertama proyek, B.3.1): `schemaVersion` 2; `onUpgrade` memakai
  `stepByStep(from1To2: …)` dan seluruhnya berada dalam **satu transaksi**, termasuk
  `PRAGMA user_version = 2`. Langkahnya:
  1. `alterTable` membangun ulang tabel `subscriptions` dalam bentuk v2 dan menyalin semua
     baris. `clientRef` wajib (NOT NULL) dan SQLite tidak bisa `ADD COLUMN … NOT NULL` tanpa
     bawaan tetap, jadi diisi penampung `v1-<id>`; `syncState` terisi `pendingCreate` dari
     bawaannya.
  2. Setiap penampung diganti `generateClientRef()`. `v1-<id>` tidak boleh tersisa: dua HP
     sama-sama punya id 1, dan server menganggap clientRef sama di satu akun sebagai
     langganan yang sama.
  3. Indeks unik `subscriptions_client_ref` dibuat setelah semua baris terisi.

  Drift sendiri tidak membungkus `onUpgrade` dalam transaksi. Tanpa transaksi, kegagalan di
  tengah meninggalkan kolom baru dengan `user_version` masih 1, dan setiap pembukaan
  berikutnya gagal ("duplicate column"). Dengan transaksi, kegagalan mengembalikan database
  ke v1 yang utuh, dan pembukaan berikutnya mencoba lagi dari awal (diuji di
  `migration_test.dart`). Keunikan `clientRef` memakai indeks terpisah, bukan `.unique()` di
  kolom, supaya hasil migrasi sama persis dengan install baru (divalidasi `SchemaVerifier`).
  Snapshot skema v1 dibuat dari commit sebelum perubahan skema (`4688bc1`). Uji manual di
  emulator Android dengan data tahap 1 lulus 10 Des 2026 (entri B.3.1 di `progress.md`);
  iPhone pemilik baru di B.3.H.

#### 7.4.3 Satu putaran sinkronisasi

Urutan: **kirim antrean (push) → tarik daftar server (pull) → `rescheduleAll`** (bagian 6
langkah 4, BR-11) bila ada yang berubah. Hanya satu putaran berjalan pada satu waktu; pemicu
yang datang selama putaran berjalan ditandai "ulangi sekali lagi setelah selesai", tidak
ditumpuk.

Pemicu (S3):

| Pemicu | Catatan |
| --- | --- |
| Setelah masuk (termasuk daftar) | unggah data lokal (7.4.5), lalu tarik |
| Saat aplikasi dibuka | **setelah** rutinitas harian (konversi trial, roll-forward), supaya hasilnya ikut terkirim |
| Kembali dari latar belakang | paling sering sekali per menit; memakai pemicu resume yang sudah ada |
| Setelah simpan/ubah/hapus | ditunda ±2 detik (*debounce*), beberapa perubahan dikirim sekaligus |
| Tombol "Sinkronkan sekarang" di bagian Sinkronisasi | dengan "Terakhir disinkronkan …" dan jumlah belum terkirim/gagal |

Tidak ada sinkronisasi saat aplikasi tertutup (butuh package baru).

Pelaksanaan pemicu (B.3.5):

```text
ViewModel ─► SchedulingSubscriptionRepository(onChanged) ─► LocalSubscriptionRepository
                         │ add/update/delete berhasil
                         ▼
                 LocalChangeSignal ──► SyncTrigger.requestSoon() ─(2 dtk)─┐
AutoSync (sesi kosong → ada, setelah rutinitas harian) ─► syncNow() ──────┤
app.dart onResume ─► AutoSync.resumed() ─► SyncTrigger.resumed() ─────────┤
"Sinkronkan sekarang" ─► SyncNowViewModel ─► syncNow() ───────────────────┴─► syncAndPull()
```

- **Satu pintu:** `SyncTrigger` (`syncTriggerProvider`, keepAlive). Semua pemicu berakhir di
  `syncAndPull()`; belum masuk (token kosong) → tidak ada putaran. Pemicu saat putaran
  berjalan tetap memanggil `syncAndPull()`, yang bergabung dan mengulang sekali (B.3.3);
  hasil putaran yang sama dicatat sekali.
- **Setelah perubahan:** `SchedulingSubscriptionRepository` memanggil `onChanged` setelah
  tulisan ke Drift berhasil. Provider meneruskannya ke `LocalChangeSignal`, provider tanpa
  dependensi, karena repository → pemicu langsung akan melingkar (pemicu → petugas
  sinkronisasi → rutinitas harian → repository). ViewModel tidak tahu soal sinkronisasi.
  Tulisan petugas sinkronisasi lewat `LocalSubscriptionRepository` langsung, jadi tidak
  memicu debounce. Timer dimulai ulang di setiap perubahan; `syncNow()` membatalkannya.
- **Saat dibuka dan setelah masuk:** `AutoSync` mendengarkan `authSessionProvider`; sesi
  yang berganti dari kosong menjadi ada (dipulihkan saat start, masuk, atau daftar) →
  tunggu `dailyMaintenanceProvider` (berhasil atau gagal) → `syncNow()`. Sesi menjadi kosong
  (Keluar atau 401) → debounce dibatalkan. Pemicu tidak dipasang di `AuthSessionNotifier`.
- **Resume:** `app.dart` meng-invalidate `todayProvider` dulu, lalu `AutoSync.resumed()`
  menunggu rutinitas harian (berjalan lagi bila tanggal berganti). `SyncTrigger.resumed()`
  dilewati hanya bila **putaran terakhir** (pemicu mana pun) selesai tanpa berhenti kurang
  dari 1 menit lalu. Putaran yang berhenti (offline, 5xx) menghapus catatan itu, sehingga
  batas ini tidak pernah menahan perubahan yang belum terkirim; setelah putaran tuntas,
  perubahan baru sudah ditangani debounce.
- **Waktu sinkron terakhir:** `last_synced_at` (shared_preferences, `SyncPrefs`), diisi setiap
  putaran yang selesai tanpa berhenti; `SyncTrigger.completions` memberi tahu bagian Sinkronisasi.
  Putaran dari baris debug tidak mengisinya.
- **Bagian Akun:** "Sinkronkan sekarang" dengan "Terakhir disinkronkan hari ini, 14.05"
  (kemarin, "8 Des", atau "Belum pernah disinkronkan"), "N perubahan belum terkirim"
  (`pending*` termasuk tombstone) dan "N langganan gagal disinkronkan" (`failed`, warna
  error), keduanya hanya bila > 0, dari `SyncStatusStore.watchSyncCounts()`. Hasil tombol:
  "Sinkronisasi selesai.", "Server tidak dapat dihubungi. Periksa koneksi lalu coba lagi."
  (offline/5xx), "Sinkronisasi gagal. Coba lagi nanti." (di luar kontrak), tanpa pesan untuk
  401. Putaran otomatis tidak pernah menampilkan pesan error (SY-10).
- **Pemberitahuan global:** `SyncTrigger.messages` (pemberitahuan petugas sinkronisasi +
  unggah pertama) → `syncMessagesProvider` → `app.dart` menampilkan SnackBar lewat
  `scaffoldMessengerKey` `MaterialApp.router`, di layar mana pun, bergantian (tanpa
  `hideCurrentSnackBar`). `SyncMessage` tanpa `==`, supaya dua pesan sama tetap tampil.
- **Test:** `syncTriggersEnabledProvider` bawaan `true`; helper test meng-override-nya
  `false` (parameter `autoSync`), jadi test lama yang membuka aplikasi tidak mengirim request
  atau meninggalkan timer. Tombol manual tetap berjalan. Waktu debounce dan resume diuji di
  `testWidgets` (berjalan di FakeAsync) dengan jam `tester.binding.clock`.
- **Baris debug** "Sinkronkan (debug)" dipertahankan sampai B.3.7 (test lama mewajibkannya).

Push, per baris pending:

| Baris | Request | Jawaban → tindakan |
| --- | --- | --- |
| `pendingCreate` | `POST /` dengan `clientRef` | 201 → simpan `remoteId`, `remoteVersion`, `synced`. **200** (clientRef sudah ada, POST sebelumnya sampai tetapi jawabannya hilang) → simpan `remoteId`/`version` dari jawaban; bila isinya beda dengan isi lokal sekarang → `pendingUpdate` lalu PUT. Tidak pernah membuat duplikat |
| `pendingUpdate` | `PUT /{remoteId}` isi lengkap + `remoteVersion` | 200 → `remoteVersion` baru, `synced`. 409 / 404 → lihat 7.4.4 |
| `pendingDelete` | `DELETE /{remoteId}` | 204 atau 404 → hapus baris lokal |
| `pendingDelete` tanpa `remoteId` (penanda -1) | `POST /` dengan `clientRef` sama, lalu `DELETE` | 201/200 → DELETE langsung di putaran yang sama. 400 → tombstone dibuang (dicatat di log) |
| semua | — | 400 `VALIDATION` → `failed` + `syncError`; tidak dicoba lagi sampai pengguna mengubah baris itu, dan tidak menahan baris lain |

Pelaksanaan push (B.3.3, `SubscriptionSyncService`):

- Antrean dibaca sekali di awal putaran, urut `id`. Tanpa token → putaran tidak dimulai.
  Offline, 5xx, 401, atau jawaban di luar kontrak menghentikan putaran (baris berikutnya
  pasti gagal juga); 400/404/409 hanya memengaruhi baris itu.
- Setelah POST/PUT berhasil, yang disimpan adalah **isi jawaban server** (sudah dinormalisasi,
  misalnya nama di-*trim* seperti `String.trim()` Java), bukan isi lokal. Pengingat dijadwalkan
  ulang sekali di akhir putaran bila ada isi yang berubah.
- **Satu putaran pada satu waktu:** `sync()` yang dipanggil saat putaran berjalan
  mengembalikan `Future` yang sama dan menandai "ulangi sekali". 401 membatalkan ulangan.
- **Perubahan pengguna selama request berjalan (R7):** setiap tulisan hasil server dilakukan
  dalam transaksi Drift yang membandingkan baris sekarang dengan yang dibaca saat request
  dikirim (seluruh isi DTO persis + `syncState`; bukan `updatedAt`, karena resolusinya detik). Bila beda, isi
  pengguna dipertahankan: hanya `remoteId`/`remoteVersion` dari server yang disimpan, baris
  tetap pending dan dikirim di putaran berikutnya (log "perubahan pengguna dipertahankan").
  Tombstone yang baru mendapat `remoteId` dari POST langsung di-DELETE.
- Hasil putaran: `SyncReport` (terkirim, gagal, konflik isi beda, dihapus di perangkat lain,
  alasan berhenti) dan `Stream<SyncNotice>` untuk pemberitahuan "… dari perangkat lain"
  (SnackBar global sejak B.3.5; baris debug yang menampilkannya di B.3.3–B.3.6 dihapus di
  B.3.7). 409 isi sama dihitung
  "terkirim"; 409 isi beda dihitung "konflik", bukan "terkirim".

Pull (`GET /`, selalu daftar lengkap, tidak ada filter "berubah sejak"):

- Baris server yang belum ada di HP (dicocokkan lewat `remoteId`) → ditambahkan, `synced`.
- Baris `synced` yang isinya berubah di server → ditimpa, ID lokal tetap.
- Baris `synced` yang hilang dari daftar server → dihapus beserta pengingatnya (dihapus di
  perangkat lain, atau database server dikosongkan; lihat 7.4.7).
- Baris `pending*` dan `failed` **tidak** disentuh pull; push yang menanganinya. Penulisan per
  baris dilakukan dalam transaksi Drift yang memeriksa `syncState` lagi, supaya simpanan
  pengguna di tengah putaran tidak tertimpa (R7).

Pelaksanaan pull (B.3.4, `SubscriptionSyncService.syncAndPull` dan
`SubscriptionSyncStore.applyServerList`):

- **Pintu:** kode aplikasi hanya memakai `syncAndPull()` (push → pull → `rescheduleAll`).
  `sync()` tetap push saja (perilaku B.3.3) dan ditandai `@visibleForTesting`, karena test
  push memeriksa daftar request persis. `syncAndPull()` yang dipanggil saat `sync()` berjalan
  bergabung dan ulangannya ikut menarik.
- **Pull hanya berjalan bila push selesai tanpa berhenti** (bukan 401, offline, 5xx, atau di
  luar kontrak). GET yang gagal dipetakan ke `SyncStop` yang sama; tidak ada baris yang
  disentuh.
- **Satu transaksi** untuk seluruh daftar. Semua baris lokal (termasuk tombstone) dibaca ulang
  di dalam transaksi, lalu keputusan per baris diambil dari bacaan itu. Simpanan pengguna
  selama GET sudah terlihat (barisnya `pending*`, dilewati); simpanan selama transaksi
  menunggu sampai transaksi selesai lalu menulis di atasnya sebagai `pendingUpdate`. Error di
  tengah membatalkan seluruh penggabungan.
- Pencocokan memakai `remoteId` **dan** `clientRef`:

  | Kasus | Tindakan |
  | --- | --- |
  | baris server belum ada di HP | ditambah, ID lokal baru, `clientRef`/`remoteId`/`remoteVersion` dari server, `synced` |
  | `synced`, isi beda (`hasSameContent(exact: true)`) | kolom data + `remoteVersion` ditimpa, ID lokal tetap |
  | `synced`, isi sama, version beda | hanya `remoteVersion` (bukan "ditarik", pengingat tidak dijadwalkan ulang) |
  | `synced`, tidak ada di daftar | dihapus |
  | `pending*` (termasuk tombstone) atau `failed` | tidak disentuh; tombstone tidak dihidupkan lagi |
  | `clientRef` server dipakai baris lokal lain (misalnya `failed` dengan penanda -1) | baris server dilewati, dicatat di log (indeks unik `clientRef` akan menolak INSERT) |
  | `remoteId` sama, `clientRef` beda (id server dipakai ulang) | baris lokal `synced` dihapus dan baris server ditambah sebagai baris baru; bila baris lokal pending, baris server dilewati |
  | kategori/katalog tidak dikenal di HP (FK) | baris server dilewati dan dicatat; tidak pernah menghapus apa pun |

- **Rutinitas harian pada baris tarikan:** setiap baris yang ditulis pull (baru atau
  ditimpa) dijalankan konversi trial (BR-06) lalu roll-forward (BR-03), seperti 409 isi beda.
  Bila hasilnya beda, baris menjadi `pendingUpdate` dengan version server, dan putaran
  **diulang sekali** (paling banyak sekali per panggilan) supaya PUT langsung terkirim.
  Perangkat lain yang memajukan baris yang sama mendapat 409 isi sama (SY-5).
- **Pengaman SY-16** (daftar ini menentukan baris mana yang dihapus): `fetchAll` menolak
  seluruh daftar bila status bukan 200, body bukan array (halaman HTML), JSON rusak, atau satu
  item tidak sesuai kontrak (B.3.2); service menolak daftar dengan `id` atau `clientRef`
  ganda. Semua penolakan = `SyncStop.unexpected` tanpa tulisan. Daftar `[]` yang sah memang
  menghapus semua baris `synced` (disengaja, 7.4.7) dan dicatat di log. Tidak ada batas
  "jangan hapus bila lebih dari X%", karena bertentangan dengan SY-16.
- **Pengingat (R5):** `rescheduleAll` sekali di akhir putaran, hanya bila push mengubah isi
  atau pull menambah, menimpa isi, atau menghapus baris. ID lokal tidak berubah saat
  ditimpa, jadi ID notifikasi tetap; baris baru mendapat ID `AUTOINCREMENT` yang tidak pernah
  dipakai ulang.
- **`SyncReport`:** + `pulled` (baru + ditimpa), `removedByPull`, `refreshedAfterPull`. Baris
  debug menambahkan "· ditarik N · dihapus M" hanya bila salah satunya lebih dari 0. Pull
  tidak memunculkan pemberitahuan per baris.
- **SY-9 dan SY-6 (keputusan B.3.4):** SY-9 menjamin pull tidak menimpa perubahan pengguna
  yang belum terkirim. Bila baris yang sama juga diubah di perangkat lain, PUT berikutnya
  dijawab 409 dan SY-6 tetap berlaku: isi server menang dengan pemberitahuan "<nama>
  diperbarui dari perangkat lain." (7.4.4). Bila baris itu dihapus di perangkat lain, hapus
  menang (SY-7).

Perilaku gagal:

| Keadaan | Yang terjadi |
| --- | --- |
| Offline / server mati (`ServerUnreachable`), 5xx | putaran otomatis berhenti diam-diam, dicoba di pemicu berikutnya. Tombol "Sinkronkan sekarang" menampilkan pesan "Server tidak dapat dihubungi…" (teks B.2) |
| 401 `UNAUTHORIZED` | aturan B.2.8: keluar dengan pemberitahuan. Data dan antrean **tidak** dihapus (7.4.6) |

#### 7.4.4 Konflik (S4, S5)

`version` adalah *optimistic lock*: server menolak PUT dengan `version` lama (409) alih-alih
menimpa diam-diam. Sumber konflik yang paling sering adalah rutinitas harian di dua perangkat:
roll-forward (BR-03) dan konversi trial (BR-06) dihitung di setiap HP, jadi PUT kedua kena 409
padahal isinya sama.

1. 409 → `GET /{id}`.
2. Isi server **sama** dengan isi lokal (semua kolom data, tanpa `version` dan timestamp) →
   simpan `remoteVersion` baru, `synced`, tanpa pemberitahuan.
3. Isi **beda** → data server menimpa baris lokal (ID lokal tetap), lalu rutinitas harian
   dijalankan pada baris itu; bila hasilnya berubah lagi, baris menjadi `pendingUpdate` dengan
   `version` baru. Pemberitahuan singkat "<nama> diperbarui dari perangkat lain."; isi lokal
   yang dibuang dicatat di log debug.
4. Paling banyak satu 409 per baris per putaran; 409 kedua ditunda ke putaran berikutnya.
5. PUT dijawab **404** (dihapus di perangkat lain) → **hapus menang**: baris lokal dihapus,
   pengingatnya dibatalkan, pemberitahuan "<nama> sudah dihapus di perangkat lain."

6. **Pengguna mengubah baris saat 409-nya sedang diselesaikan** (keputusan B.3.3, disetujui
   10 Des 2026) → **perubahan pengguna menang**. Transaksi R7 (7.4.3) melihat baris sudah
   berbeda dari isi yang dikirim, jadi isi server tidak ditulis; hanya `remoteId` dan
   `version` server yang disimpan, baris tetap `pendingUpdate`, dan PUT dengan `version`
   baru dikirim di putaran berikutnya. Tidak ada pemberitahuan; log mencatat "409 isi beda …
   perubahan pengguna dipertahankan". Alasannya: perubahan itu dibuat pengguna setelah
   melihat data, jadi lebih baru daripada isi server yang dibaca.

Duplikat karena isi sama tidak digabung: Netflix yang dicatat terpisah di dua HP menjadi dua
baris, dan pengguna menghapus salah satunya. Penggabungan berdasarkan nama terlalu berisiko.

#### 7.4.5 Pertama kali masuk dengan data lokal (S6)

Semua baris tanpa `remoteId` (data tahap 1, data selama B.2, data uji 7.4 di iPhone) sudah
`pendingCreate` sejak migrasi v2, jadi putaran setelah masuk mengunggahnya ke akun yang masuk
dan menggabungkannya dengan data server. Tidak ada kolom pemilik: siapa pun yang pertama kali
masuk dan sinkron menjadi pemiliknya. Pemberitahuan satu kali setelah unggah pertama: "N
langganan di HP ini disimpan ke akunmu."

Pelaksanaan (B.3.5): `SyncReport.uploaded` = POST langganan baru yang diterima server (201
atau 200; tombstone tidak dihitung). Selama `initial_upload_done` (shared_preferences,
`SyncPrefs`) belum diisi, setiap putaran menambahkan `uploaded` ke `initial_upload_count`,
termasuk putaran yang terputus di tengah. Putaran pertama yang selesai tanpa berhenti
mengisi penanda; bila total > 0, pemberitahuan tampil. Total 0 (HP tanpa data lama) tetap
mengisi penanda tanpa pesan. Langganan yang ditambah setelah masuk tetapi sebelum putaran
tuntas pertama ikut terhitung (disetujui). B.3.6 mengosongkan `last_synced_at`,
`initial_upload_done`, dan `initial_upload_count` saat Keluar dan saat penjaga ganti akun
membersihkan data.

#### 7.4.6 Keluar, sesi berakhir, dan ganti akun (S7, S8)

**Keluar atas kemauan sendiri** (S7, menggantikan K3):

1. Dialog adaptif yang sudah ada, teks diganti: "Data langganan akan dihapus dari HP ini. Data
   tetap tersimpan di akunmu."
2. Setelah dikonfirmasi: coba satu putaran sinkronisasi dengan batas waktu.
3. Antrean kosong → hapus semua langganan lokal, `cancelAll` pengingat (dipanggil eksplisit,
   bukan mengandalkan data kosong), hapus sesi → layar Masuk.
4. Masih ada perubahan belum terkirim → dialog kedua "N perubahan belum terkirim dan akan
   hilang bila keluar sekarang." dengan [Batal] (bawaan yang disorot) dan [Keluar dan hapus].
5. Tidak ada yang dihapus di server. Masuk lagi = data ditarik dari server.

**Sesi berakhir (401):** data, antrean, dan pengingat **tidak** dihapus (perilaku K3 tetap
berlaku untuk 401). Pengguna yang sama biasanya masuk lagi, dan perubahan offline-nya tetap
terkirim. Pengingat tetap berbunyi, karena pemilik datanya masih sama.

**Penjaga ganti akun** (tidak boleh dipangkas): `lastUserId` disimpan di shared_preferences
setiap kali masuk. Bila yang masuk berikutnya **akun lain** padahal masih ada data milik akun
sebelumnya (hanya mungkin setelah 401), data lokal dihapus dulu, dengan dialog seperti langkah
4 bila antrean tidak kosong, sebelum putaran pertama berjalan. Tanpanya data dan perubahan
offline akun lama terunggah ke akun lain, dan itu tidak bisa dibatalkan dari HP. Data tanpa
pemilik dari tahap 1 tidak terkena aturan ini (ia mengikuti 7.4.5).

**Pelaksanaan (B.3.6):**

- **Penahan sinkronisasi** ada di `SubscriptionSyncService` (`pause`/`resume`, bertumpuk),
  karena semua pemicu (debounce, resume, saat dibuka, tombol, baris debug) berakhir di
  `syncAndPull`. Selama ditahan, setiap putaran langsung `SyncStop.paused` tanpa request.
  `pause` pada putaran yang sedang berjalan menunggu request saat itu selesai, lalu putaran
  berhenti tanpa request berikutnya dan tanpa pull.
- **Keluar (`SignOutViewModel`):** batalkan debounce → `syncAndPull` dengan batas 15 detik
  (`Timer` yang dibatalkan begitu putaran selesai) → `pause` (request yang sedang berjalan
  ditunggu, paling lama `receiveTimeout` 10 detik) → 401 selama putaran: berhenti tanpa
  menghapus (SY-13) → hitung **N = pending + failed** → N > 0: dialog kedua → `erase` →
  hapus sesi → `resume` (token sudah kosong, jadi tidak ada putaran setelah data dihapus).
  Dialog proses "Mengirim perubahan…" tidak bisa ditutup (barrier, `PopScope`), supaya tidak
  ada perubahan baru yang ikut terhapus tanpa terhitung; ia menutup route-nya sendiri, bukan
  route teratas.
- **Urutan hapus (`LocalAccountData.erase`):** di dalam antrean pengingat `cancelAll` lalu
  hapus semua baris dalam satu transaksi, lalu `clearSyncStatus`; sesi paling akhir.
  `cancelAll` gagal → tidak ada yang berubah; hapus gagal → data utuh, pengingat terjadwal
  lagi saat dibuka atau setelah sinkron; sesi gagal dihapus → tetap masuk dengan data
  kosong, putaran berikutnya menariknya lagi. Semua kegagalan → "Gagal keluar. Coba lagi."
- **Penjaga ganti akun (`GuardedSignIn`, layar Masuk dan Daftar):** `pause` **sebelum**
  login (repository langsung menyimpan token, jadi pemicu resume saat dialog terbuka bisa
  mengunggah data lama) → login → `checkSignIn`: `last_user_id` kosong (data tahap 1) atau
  sama → lolos; akun lain → `erase` (juga bila tabel kosong, karena status sinkron masih
  milik akun lama), dengan dialog "Masuk dengan akun lain?" bila N > 0 → `rememberOwner` →
  `resume` → `signedIn`. Jadi redirect ke Dashboard dan putaran pertama (`AutoSync`) baru
  berjalan setelah data bersih. Batal → `logout` (sesi baru dihapus, tanpa request), tetap di
  layar Masuk dengan "Masuk dibatalkan. Data akun sebelumnya tetap di HP ini."; dari layar
  Daftar, akun sudah dibuat dan pengguna dibawa ke layar Masuk dengan pemberitahuan yang
  sama. Data lama gagal dihapus → sesi baru dihapus, pesan `UnexpectedFailure`.
- **Sesi yang dipulihkan** dipakai hanya bila miliknya `last_user_id`. `last_user_id` belum
  ada (HP yang naik dari B.3.5 dalam keadaan masuk) → akun itu diadopsi sebagai pemilik.
  Akun lain → sesi dihapus dan belum masuk; ini menutup kasus aplikasi ditutup saat dialog
  penjaga terbuka, atau token gagal dihapus setelah Batal.
- `last_user_id` tidak dihapus saat Keluar: datanya sudah kosong, dan nilai itu tetap
  melindungi bila penghapusan gagal di tengah.
- **Batasan yang diketahui (B.3.7):** HP yang **keluar** saat masih memakai build B.3.5
  (Keluar waktu itu masih K3: data tetap, sesi dihapus) tidak punya `last_user_id` dan tidak
  punya sesi untuk diadopsi. Setelah naik ke B.3.6 ke atas, datanya diperlakukan seperti data
  tahap 1 dan diunggah ke akun yang pertama masuk (7.4.5). Hanya mungkin di emulator dan
  Simulator uji: build B.3.x tidak pernah dipasang di iPhone asli (yang berisi build tahap 1),
  dan uji manual selalu mulai dari data bersih. Tidak ditangani.
- Test di `helpers/test_providers` tidak berubah; tes widget yang menunggu sinkronisasi atau
  penghapusan menyelipkan waktu nyata (`tester.runAsync`) di antara `pump`, karena
  `pumpAndSettle` berhenti begitu tidak ada frame.

**Isi notifikasi (S8)** tidak diubah: isi spesifik adalah inti US-04 AC1. Privasi layar kunci
diatur pengaturan HP. Pengingat setelah keluar hilang karena langkah 3.

**K3 digantikan S7.** Alasan K3 ("data hanya ada di HP, menghapusnya = kehilangan data") tidak
berlaku setelah B.3. Yang tersisa adalah kerugiannya: akun lain di HP yang sama melihat dan
mengunggah data itu, dan pengingatnya tetap berbunyi setelah keluar. Perilaku B.2 di 7.3
("Keluar", "Belum masuk tetap menjalankan pengingat") berlaku sampai B.3.6. Test lama diubah di
B.3.6 dan dilaporkan satu per satu: `app_router_test` (keluar lalu masuk lagi, B.2.7),
`settings_screen_test` (teks dialog Keluar), dan `auth_session_view_model_test` group
`signOut` bila memeriksa data lokal. `session_expiry_test` › "data langganan di HP tidak
dihapus (K3)" **tidak** diubah dan harus tetap lulus. Dokumen uji yang ikut disesuaikan:
`manual_test_auth.md` MTA-07, MTA-10, MTA-12(e).

#### 7.4.7 Server adalah sumber kebenaran

Setelah B.3, data di server yang menentukan; data di HP adalah salinan ditambah antrean yang
belum terkirim. Akibat yang **disengaja**:

- Mengosongkan database server (`DROP`/`TRUNCATE`, membuat ulang database `substrack`, atau
  menghapus akun lewat MySQL) **menghapus data di HP pada pull berikutnya**: semua baris
  `synced` yang tidak ada lagi di daftar server dihapus dari HP beserta pengingatnya. Hanya
  baris yang belum terkirim yang bertahan, lalu diunggah ulang.
- Bila akunnya ikut hilang, `/auth/me` atau request sinkron dijawab 401 dan pengguna keluar
  (B.2.8); data tetap di HP sampai yang masuk berikutnya akun lain (penjaga ganti akun).
- Ini berbeda dengan B.2, saat menghapus database server tidak menyentuh data di HP.

Untuk uji dan demo: jangan mengosongkan database server kecuali memang menguji perilaku ini,
dan **jangan membuat ulang database server (`DROP`/`TRUNCATE`, database `substrack` baru)
setelah ada data**: `id` server mulai lagi dari 1, padahal HP masih menyimpan `remoteId`
lama. Pull menangani baris `synced` (B.3.4, `clientRef` beda), tetapi baris yang belum
terkirim dengan `remoteId` lama bisa mengirim PUT/DELETE ke langganan lain.

**Batasan yang diketahui (keputusan B.3.7): database server yang dibuat ulang tidak
didukung.** Dampak bila itu terjadi dan perangkat lain sudah mengunggah ulang:

- PUT dari baris `pendingUpdate` dengan `remoteId` lama mengenai langganan lain milik akun
  yang sama. Bila `version` kebetulan sama (mudah, karena baris baru mulai dari 0), server
  menjawab 200 dan **langganan lain itu tertimpa diam-diam**. Bila beda, 409 → `fetchOne`
  membaca langganan lain dan baris lokal ditimpa isinya (bisa bentrok dengan indeks unik
  `clientRef`).
- DELETE dari tombstone lama menghapus langganan lain di server.
- POST yang mendapat `id` yang masih dipegang baris `synced` lain di HP melanggar indeks unik
  `remote_id`; putaran berhenti dengan error.
- `id` akun juga mulai lagi dari 1: `last_user_id` di HP bisa kebetulan sama dengan akun baru
  (penjaga ganti akun tidak bertanya), dan token lama yang masih berlaku (secret JWT sama)
  bisa diterima sebagai akun baru dengan `id` itu.

Pemeriksaan `clientRef` pada jawaban PUT/`fetchOne` sengaja **tidak** ditambahkan: kasus
terburuk (PUT dengan version sama, DELETE) sudah merusak data server sebelum jawabannya bisa
diperiksa. Pencegahan penuh butuh GET sebelum setiap PUT/DELETE atau server yang memeriksa
`clientRef` (perubahan `substrack-api`, di luar B.3). **Aturan operasional:** data uji dan
akun dihapus hanya dengan `DELETE` (AUTO_INCREMENT InnoDB tidak kembali ke 1, juga setelah
MySQL 8 dijalankan ulang); database, tabel, dan volume MySQL tidak dibuat ulang setelah ada
data.
Uji sesi berakhir tetap memakai secret JWT sementara (MTA-11), bukan menghapus akun. Catatan
ini ada di `docs/manual_test_sync.md` (B.3.7) dan dirujuk dari `manual_test_auth.md`
(B.3.6).

#### 7.4.8 Aturan server vs aplikasi (risiko R4, diperiksa di B.3.0)

Server menolak data yang melanggar CHECK `V1__init.sql` atau `SubscriptionRules`. Hasil
pembandingan (rincian file dan baris di `docs/progress.md` entri B.3.0):

- Tidak ditemukan data yang dibuat aplikasi lewat form atau rutinitas harian yang akan ditolak
  server. Aturan YEARLY ↔ `billingMonth`, WEEKLY tanpa pengingat 7 hari, dan kolom/harga TRIAL
  di aplikasi hanya dijaga kode domain dan form, **bukan** CHECK Drift, jadi baris lama yang
  menyimpang tetap mungkin. Baris seperti itu menjadi `failed` dan tidak menahan baris lain.
- Wajib di DTO (B.3.2): enum huruf besar; `reminderDaysBefore` null dikirim eksplisit (Drift
  punya bawaan 3, server tidak); nama dibandingkan setelah dinormalisasi server.
- ID kategori dan katalog lokal mengikuti urutan insert seed (tanpa ID eksplisit). Urutannya
  sama dengan `V2__seed.sql`; sejak B.3.1 dikunci oleh `test/data/database/seed_ids_test.dart`.

### 7.5 P.1: Profil (US-17) (rancangan P.1.0, 11 Des 2026)

**Status:** rancangan; belum ada kode. Keputusan P1–P11, T1, T2 ada di `docs/progress.md`
entri P.1.0; rencana lengkap di luar repo: `~/Documents/project/_review/p1_rencana.md`
(revisi 11 Des). Kriteria penerimaan: PR-1 … PR-9 di `docs/requirements.md` US-17. Tidak ada
package baru (P11). Tidak ada migrasi Drift.

#### 7.5.1 Data profil di server (P1, P2; tugas P.1.1)

Migrasi Flyway V3 di `substrack-api` (migrasi pertama setelah B.1):

```sql
-- V3: profil pengguna (US-17, tugas P.1.1).
ALTER TABLE users
    ADD COLUMN display_name        VARCHAR(50) NULL AFTER email,
    ADD COLUMN password_changed_at DATETIME(3) NULL AFTER password_hash,
    ADD CONSTRAINT chk_users_display_name CHECK (
        display_name IS NULL
        OR (CHAR_LENGTH(display_name) BETWEEN 1 AND 50
            AND display_name = TRIM(display_name)));
```

- Kedua kolom nullable dan **tidak diisi untuk baris lama**. `password_changed_at = NULL`
  berarti "belum pernah diganti", jadi token yang sudah tersimpan (termasuk iPhone akun demo)
  tetap sah setelah V3 berjalan (risiko R1).
- `display_name` memakai collation bawaan tabel; nama tidak dibandingkan untuk keunikan.
- Entity `User` wajib cocok dengan V3 (`ddl-auto: validate`).
- **Cadangan wajib:** sebelum backend versi V3 pertama kali dijalankan pada database
  `substrack` (berisi `demo@substrack.com`): `mysqldump substrack >
  ~/Documents/project/_review/substrack_sebelum_v3.sql`, lalu pastikan file tidak kosong dan
  memuat `demo@substrack.com` (`grep -c`). Database test `substrack_test` tidak memerlukannya.

Aturan nama tampilan (P2): opsional; di-trim di server (compact constructor record, pola
`RegisterRequest`) dan di HP sebelum kirim; kosong setelah trim = dihapus (`null`); maks 50
unit UTF-16; tanpa baris baru dan karakter kontrol (`\p{Cc}`) → "Nama tidak boleh berisi baris
baru"; tidak unik. Validasi di HP memeriksa maks 50 dan baris baru saja; pesan
`errors.displayName` dari server tampil apa adanya.

*(Keputusan P.1.2, 11 Des 2026)* Server juga menolak pemisah baris dan paragraf Unicode
U+2028/U+2029 dengan pesan yang sama (`[^\p{Cc}\p{Zl}\p{Zp}]*`). Untuk dua karakter ini server
sedikit lebih ketat daripada HP; pesannya tetap tampil di bawah kolom nama, seperti pesan per
kolom lainnya. Karakter kontrol dan baris baru di **tepi** dibuang oleh `trim()` (sama dengan
`trim()` Dart di HP), jadi yang ditolak hanya yang ada di tengah nama.

#### 7.5.2 Kontrak tiga endpoint (P4; tugas P.1.2)

Semua wajib token (sudah dicakup `anyRequest().authenticated()`; `SecurityConfig` tidak
berubah). Profil tidak memakai `version`.

| Endpoint | Body | Berhasil | Gagal |
| --- | --- | --- | --- |
| `PATCH /api/v1/auth/me` | `{displayName}` (string atau `null`) | 200 `UserResponse` | 400 `VALIDATION` `errors.displayName`; 401 `UNAUTHORIZED` |
| `PUT /api/v1/auth/me/email` | `{email, currentPassword}` | 200 `UserResponse` (email baru) | 400 `VALIDATION` (`errors.email`, `errors.currentPassword`); 409 `EMAIL_TAKEN`; 401 `UNAUTHORIZED` |
| `PUT /api/v1/auth/me/password` | `{currentPassword, newPassword}` | 200 `LoginResponse` (**token baru** + `user`) | 400 `VALIDATION` (`errors.currentPassword`, `errors.newPassword`); 401 `UNAUTHORIZED` |

- `UserResponse` mendapat field `displayName` (bisa `null`), ikut di jawaban register, login
  (`user`), dan `GET /auth/me` (sejak P.1.1). Build aplikasi yang sudah terpasang tidak
  terganggu: `_parseUser` di `remote_auth_repository.dart` mengabaikan kunci tambahan.
- `PATCH` untuk nama (satu kolom diubah), `PUT` untuk email dan password (satu nilai utuh
  diganti).
- *(Keputusan P.1.2)* `PATCH /auth/me` dengan body `{}` (kunci `displayName` tidak dikirim)
  diperlakukan sama dengan `{"displayName": null}`: nama dihapus. Record Java tidak bisa
  membedakan keduanya, dan aplikasi selalu mengirim kuncinya. Perilaku ini tertulis di Swagger.
- Email baru dinormalisasi seperti `RegisterRequest` (`trim().toLowerCase(Locale.ROOT)`);
  password tidak di-trim.
- Swagger: contoh body dan daftar jawaban di `@Operation`; README `substrack-api` ikut
  diperbarui.

#### 7.5.3 Kode error (P5)

| Kasus | Jawaban |
| --- | --- |
| Password saat ini salah | **400 `VALIDATION`, `errors.currentPassword` "Password saat ini salah"** (bukan 401: di aplikasi 401 berarti belum/tidak lagi masuk) |
| Password saat ini kosong | 400 `errors.currentPassword` "Password saat ini wajib diisi" |
| Email baru format salah / > 254 | 400 `errors.email`, aturan dan pesan sama persis dengan `RegisterRequest` |
| Email baru dipakai akun lain | 409 `EMAIL_TAKEN` "Email sudah digunakan" (sama dengan US-01) |
| Email baru sama dengan email sekarang (setelah normalisasi) | 200, tidak ada yang berubah (bukan 409) |
| Password baru tidak sah | 400 `errors.newPassword`, aturan sama persis dengan register (NotBlank → Size 8–64 → MaxUtf8Bytes 72) |
| Password baru sama dengan password lama | 400 `errors.newPassword` "Password baru harus berbeda dari password saat ini" |
| Akun dihapus / token dicabut | 401 `UNAUTHORIZED` (lewat `CurrentUser`) |

- Urutan pemeriksaan di service: `@Valid` → password saat ini (BCrypt) → aturan bisnis
  (email unik, password berbeda). Password dicek **sebelum** email unik, supaya endpoint tidak
  bisa dipakai menebak email terdaftar tanpa tahu password.
- Email unik: "sama dengan email sekarang → selesai" dulu, baru `existsByEmailAndIdNot(email,
  id)`, karena `existsByEmail` menemukan diri sendiri (risiko R3). Balapan dua akun ke email
  yang sama: `DataIntegrityViolationException` pada `uk_users_email` → `EmailTakenException`
  (pola `AuthService.register`; pemeriksaan dipindah ke helper bersama di paket `auth`).
- Pemetaan di aplikasi tidak butuh kode baru: `VALIDATION` → `ValidationFailed` (pesan di
  bawah kolomnya), `EMAIL_TAKEN` → `EmailTaken`, `UNAUTHORIZED` → `SessionExpired`.

#### 7.5.4 Pencabutan token setelah ganti password (P3, P6, P7)

JWT tidak bisa "dihapus": token sah selama tanda tangannya benar dan belum kedaluwarsa, dan
server tidak menyimpan daftar token. Untuk mencabutnya, server membandingkan isi token dengan
database setiap kali token dipakai.

1. `PUT /auth/me/password` dalam satu transaksi: cek password lama → simpan hash baru dan
   `password_changed_at = sekarang` **dipotong ke detik** → buat token baru dengan `iat` = waktu
   yang sama. Token baru (`iat == password_changed_at`) lolos; token yang terbit pada detik
   sebelumnya ditolak.
2. Aturan tolak: `password_changed_at != null && iat < password_changed_at` → 401
   `UNAUTHORIZED`. Batasan yang diketahui: token yang terbit di detik yang sama tepat sebelum
   ganti password masih lolos (celah ≤ 1 detik, karena `iat` berketelitian detik).
3. **Tempat pemeriksaan: `CurrentUser`**, yang sudah membaca database di setiap request
   bertoken. `existsById` diganti `findById` lalu dibandingkan dengan `jwt.getIssuedAt()`.
   `GET /auth/me` (sekarang `Long.parseLong(jwt.getSubject())` langsung) dan tiga endpoint
   baru memakai `CurrentUser`, supaya satu aturan berlaku untuk semua endpoint bertoken.
   Validator tambahan di `JwtDecoder` ditolak (akses database di pemeriksaan kriptografi,
   sulit diuji terpisah).
4. **Ganti email tidak mencabut token** (P6): token tidak memuat email, dan ganti email sudah
   memerlukan password saat ini. Perangkat lain melihat email baru saat aplikasi dibuka
   berikutnya (`_verifyRestored` → `GET /auth/me`).
5. Perangkat lain setelah ganti password: request berikutnya (sinkron atau `GET /auth/me`)
   dijawab 401 `UNAUTHORIZED` → alur B.2.8 yang sudah ada: keluar dengan "Sesi tidak valid
   atau sudah berakhir…", **data dan antrean tetap** (SY-13), lalu masuk dengan password baru.
   `last_user_id` sama, jadi penjaga ganti akun tidak menghapus apa pun dan antrean terkirim.
   Tidak ada kode baru untuk perangkat lain.

**Hasil P.1.1 (11 Des 2026)** — poin 2 dan 3 sudah berjalan di `substrack-api`, dengan
rincian yang disetujui saat implementasi:

- **Query kolom, bukan `findById`.** `CurrentUser` memakai
  `UserRepository.findStatusPasswordById` (JPQL yang hanya memilih `passwordChangedAt`, hasilnya
  record `StatusPassword`). `findById` bisa mengembalikan entity dari cache *persistence
  context* walaupun barisnya sudah dihapus atau diubah di transaksi yang sama, sehingga tiga
  test lama "token pengguna yang sudah dihapus → 401" gagal. Query kolom selalu membaca
  database, sama seperti `existsById` sebelumnya.
- **K1:** `password_changed_at` dipotong ke detik **saat dibandingkan** juga (bukan hanya saat
  disimpan di P.1.2), jadi aturannya `iat < truncate(password_changed_at, detik)`.
- **K2:** bila password pernah diganti dan `iat` tidak ada, token ditolak. **Batasan yang
  diketahui:** bila token tidak punya `iat` tetapi punya `exp`, Spring Security
  (`MappedJwtClaimSetConverter`) mengisi `iat = exp − 1 detik`, sehingga token itu lolos.
  Aturan K2 hanya berlaku untuk token tanpa `iat` **dan** tanpa `exp`. Dampaknya hanya ada
  bila kunci JWT bocor; dalam kasus itu pemegang kunci bisa memalsukan `iat` apa pun juga,
  jadi tidak ada celah tambahan. `JwtConfig` tidak diubah.
- `GET /auth/me` lewat `CurrentUser` juga memperbaiki token sah dengan `sub` bukan angka:
  sebelumnya 500, sekarang 401 `UNAUTHORIZED`.

#### 7.5.5 Sesi dan repository di aplikasi (P8; tugas P.1.3)

- `AuthSession` mendapat field opsional `displayName`, ikut tersimpan di item `auth_session`
  (Keychain/Keystore). Alasannya sama dengan email (B.2.3): tetap tersedia saat server mati.
  **Pembaca wajib menerima JSON lama tanpa `displayName` atau dengan `null`** (risiko R4:
  aturan B.2.3 "isi rusak dibaca sebagai belum masuk dan dihapus" akan mengeluarkan akun demo
  di iPhone). Ini test pertama P.1.3.
- *Konsep Dart:* `copyWith({String? displayName})` dengan `displayName ?? this.displayName`
  tidak bisa menghapus nama, karena `null` berarti "tidak diubah". Karena server selalu
  mengirim profil lengkap, sesi baru dibuat langsung dari jawaban server.
- `login` dan `fetchProfile` mengisi `displayName` dari `user`. `fetchProfile` saat start
  memperbarui email **dan** nama (tetap hanya bila token tersimpan masih sama).
- Tambahan interface `AuthRepository` (implementasi `RemoteAuthRepository`; `FakeAuthRepository`
  di helper test ikut diperluas):

  ```dart
  Future<AuthSession> updateDisplayName(String? displayName);
  Future<AuthSession> changeEmail({required String email, required String currentPassword});
  Future<AuthSession> changePassword({required String currentPassword, required String newPassword});
  ```

  Ketiganya mengembalikan sesi baru yang **sudah disimpan** di `TokenStorage` (pola `login`),
  dan hanya menyimpan bila sesi tersimpan masih milik `userId` yang sama (pola `fetchProfile`),
  supaya Keluar selama request berjalan tidak dibatalkan. Gagal simpan → `UnexpectedFailure`
  (pola B.2.4). Untuk ganti password artinya token lama tersimpan dan sudah dicabut → request
  berikutnya 401 → masuk lagi dengan password baru; data tetap.
- `AuthSessionNotifier.profileUpdated(AuthSession)`: mengganti state tanpa melewati alur login
  (state tidak dijadikan loading, karena router memantulkan ke `/loading`), hanya bila
  `userId` sama. Tidak menyentuh `sessionNoticeProvider`.
- `last_user_id` menyimpan `id`, bukan email, jadi tidak terpengaruh ganti email/password.
  Sinkronisasi memakai token dan `userId`, jadi ganti nama/email tidak berpengaruh.

**Hasil P.1.3 (11 Des 2026):**

- Pembaca Keychain tidak memasukkan `displayName` ke *map pattern* (pattern hanya cocok bila
  semua kunci yang disebut ada); nama dibaca terpisah, dan selain teks dianggap belum diisi
  (K-a). Sesi tanpa nama ditulis tanpa kunci itu, sama dengan format B.2.3 (K-b).
- `copyWith(displayName: () => null)` menghapus nama (K-c). Dari server, kunci hilang atau
  `null` = belum diisi; tipe lain = body tidak sesuai kontrak (K-d).
- Tiga method profil memasang header Bearer dari sesi tersimpan saat mulai (belum masuk →
  `SessionExpired` tanpa request). Nama/email digabung ke sesi yang tersimpan saat jawaban
  tiba, supaya token yang lebih baru tidak tertimpa; token baru dari ganti password ditulis
  bila `userId` tersimpan sama.
- `profileUpdated` juga diabaikan selama pengeluaran sesi karena 401 berjalan (K-e).

#### 7.5.6 Pause/resume sinkronisasi saat ganti password (risiko R6; tugas P.1.4)

Server mencabut token lama begitu transaksi ganti password selesai. Bila putaran sinkron
(debounce, resume) mengirim request dengan token lama **sebelum** HP menyimpan token baru,
jawabannya 401 `UNAUTHORIZED`, dan `SessionRejectionSignal` membawa token yang saat itu masih
token sesi, sehingga **HP yang mengganti ikut keluar**. Pencegahan:

```text
ChangePasswordViewModel.submit()
  SubscriptionSyncService.pause()      (menunggu putaran yang sedang berjalan; pola GuardedSignIn)
  AuthRepository.changePassword(...)   (simpan sesi baru di TokenStorage)
  AuthSessionNotifier.profileUpdated(sesi baru)
  SubscriptionSyncService.resume()     (selalu, juga saat gagal)
```

- Pemberitahuan "Sesi berakhir" tidak boleh muncul di HP yang mengganti; diuji dengan gate
  (pola `loginGate` B.2).
- Jawaban hilang (timeout) setelah server menyimpan: HP masih memegang token lama yang sudah
  dicabut → request berikutnya 401 → keluar dengan pemberitahuan sesi berakhir; data tetap.
  Diterima sebagai batasan; pesan di layar: "Tidak dapat memastikan password sudah diganti.
  Bila diminta masuk lagi, gunakan password baru."

#### 7.5.7 Rute, layar, dan ViewModel Profil (P10, T1; tugas P.1.4)

Rute di dalam cabang tab Pengaturan (tab bawah tetap terlihat, tombol kembali benar):

```text
/settings/profile              ProfileScreen          (baris Nama, Email, Ubah password)
/settings/profile/name         EditDisplayNameScreen  (1 kolom)
/settings/profile/email        ChangeEmailScreen      (email baru + password saat ini)
/settings/profile/password     ChangePasswordScreen   (password saat ini + password baru)
```

| ViewModel | Isi state | Catatan |
| --- | --- | --- |
| — (`ProfileScreen`) | Tidak perlu ViewModel sendiri: membaca `authSessionProvider` | Baris "Nama" berisi nama atau teks redup "Belum diisi" |
| `EditDisplayNameViewModel` | `isSubmitting`, `fieldError`, `formError` | Simpan nonaktif bila tidak berubah |
| `ChangeEmailViewModel` | sama, plus `fieldErrors` per kolom | `EmailTaken` → di bawah kolom email |
| `ChangePasswordViewModel` | sama | Dua kolom saja, tanpa "Ulangi password" (K6); pause/resume sinkron (7.5.6) |

- Ketiganya `Notifier` biasa (form tanpa data saat dibuka, AGENTS.md), `autoDispose`;
  dependensi diambil sebelum `await` pertama (pola `RegisterViewModel`), supaya hasil tetap
  dicatat walau layar ditutup. Kirim kedua selama `isSubmitting` diabaikan.
- Berhasil → `context.pop()` lalu SnackBar di Profil: "Nama disimpan.", "Email diganti.",
  "Password diganti. Perangkat lain perlu masuk lagi."
- Validasi di HP sama dengan atau lebih longgar dari server: email memakai
  `auth_validators.dart` (wajib, ≤ 254, ada `@`); password baru memakai validator register
  yang sama persis (8–64 karakter, 72 byte).
- **Ganti password (K6, revisi 11 Des):** tanpa kolom "Ulangi password"; salah ketik dicegah
  tombol mata di kolom password baru, memakai `PasswordField` dari `auth_form_fields.dart`
  (tooltip "Tampilkan password"/"Sembunyikan password"), sama dengan layar Daftar. Kolom
  password saat ini memakai `PasswordField` yang sama. `autofillHints`: `newPassword` /
  `password`.
- **Tombol Simpan di bawah form (T1):** `FilledButton` dengan
  `CircularProgressIndicator.adaptive` saat `isSubmitting`. Tombol hanya memanggil `submit()`
  dan membaca `isSubmitting`; tidak ada validasi atau navigasi di `onPressed` selain `pop`
  setelah berhasil, supaya tahap UI iOS bisa memindahkan tombol tanpa mengubah ViewModel.
- Offline: `ServerUnreachable` → pesan di atas tombol, isian tidak dikosongkan. Profil **tidak
  punya antrean offline**: mengubah profil butuh server.
- Persiapan tahap UI iOS: ViewModel bebas platform (pesan berupa teks di state); widget baris
  dan kolom dibungkus sendiri (`ProfileRow`, `ProfileTextField`, `ProfilePasswordField`) dan
  dipakai ulang di ketiga layar; navigasi `context.push`/`pop` (bukan bottom sheet); tidak ada
  cabang `Platform.isIOS`. Test widget dijalankan untuk Android dan iOS
  (`debugDefaultTargetPlatformOverride`) dan mencari elemen lewat teks/`Key`, bukan tipe widget.
**Hasil P.1.4 (11 Des 2026):**

- Kode di `lib/ui/profile/` (`widgets/`, `view_models/`) dan `lib/utils/profile_validators.dart`.
  Pintu masuk sementara sampai P.1.5: baris email di bagian Akun Pengaturan bisa diketuk (K1).
  Sejak P.1.5 diganti kartu akun di paling atas Pengaturan (7.3).
- Validasi ketiga form ada di ViewModel, bukan `Form` validator di widget (K3, konsekuensi
  T1): isian dicatat lewat `…Changed()`, dan `submit()` memvalidasi sendiri. State bersama
  `ProfileFormState` (`isSubmitting`, `fieldErrors`, `formError`, `canSubmit`).
- `PasswordField` mendapat parameter opsional `labelText` (bawaan "Password"; K4).
- Ganti password: `ServerUnreachable` dan `UnexpectedFailure` diberi kalimat "Tidak dapat
  memastikan password sudah diganti…" di belakang pesan biasanya (K2), karena
  `ServerUnreachable` tidak membedakan server mati dan jawaban hilang.
- Pesan berhasil dikirim lewat `context.pop(pesan)`; Profil menampilkannya tanpa
  `hideCurrentSnackBar` (antre di belakang pemberitahuan sinkron, pelajaran MTS-06).
- **Router:** `refreshListenable` hanya disentuh bila keadaan yang dibaca `authRedirect`
  berubah (memuat tanpa nilai, error, masuk/belum). Sebelumnya setiap perubahan sesi memicu
  pemeriksaan ulang; `profileUpdated` lalu memasang lagi layar ubah yang baru ditutup `pop`.

- Yang tidak berubah: formulir Daftar dan Masuk, isi notifikasi (S8), skema Drift, logika
  sinkronisasi, `SignOutViewModel`, `GuardedSignIn`, `last_user_id`, `pubspec.yaml`,
  `android/`, `ios/`, `SecurityConfig` backend. Nama tidak ditampilkan di Dashboard atau
  notifikasi.
- Di luar P.1: verifikasi email, lupa/reset password, hapus akun dari aplikasi, foto profil,
  *rate limiting* (percobaan password saat ini hanya dibatasi token sah dan BCrypt yang
  lambat, risiko R7), notifikasi "password diganti" ke perangkat lain.

## 8. Keputusan

| Keputusan | Alasan |
| --- | --- |
| Offline dulu, backend belakangan | Nilai inti (catat, ingatkan, hitung) tidak butuh server; risiko sinkronisasi ditunda |
| Spring Boot, bukan backend Laravel tim | Tugas perorangan; kode Laravel bukan buatan sendiri |
| US-14 turun ke Should, katalog seed | Konsisten dengan US-03 (Should); MVP tanpa sistem peran |
| Uang sebagai int rupiah | Hindari error pembulatan double |
| Tanggal sebagai teks ISO | Hindari pergeseran zona waktu |
| Riverpod dengan generator | build_runner sudah wajib untuk Drift |
| Backend lokal di MacBook, tanpa hosting | Penilaian lewat presentasi; alamat server diatur per target saat run |
| Login wajib di B.2 (K2) | Sesuai redirect di bagian 3; cocok dengan migrasi data lokal ke akun di B.3 |
| ~~Data lokal tidak dihapus saat keluar (K3)~~ **digantikan S7 (B.3.0)**; tetap berlaku untuk sesi berakhir (401) | Data belum ada di server sebelum B.3; menghapusnya = kehilangan data |
| Keluar menghapus data langganan dan pengingat dari HP setelah dicoba dikirim; dialog bila masih ada yang belum terkirim (S7, B.3) | Setelah B.3 data tersimpan di server dan masuk lagi menariknya kembali; data akun lama tidak boleh terlihat atau terunggah oleh akun lain di HP yang sama. Rincian 7.4.6 |
| Sinkronisasi HP lebih dulu dengan antrean kirim (S2) | Simpan tetap instan dan berjalan offline; ViewModel dan UI tidak berubah |
| Konflik: isi sama → ambil `version` server; isi beda → server menang; dihapus di perangkat lain → hapus menang (S4, S5) | Rutinitas harian di dua HP menghasilkan 409 berisi sama setiap hari; aturan sederhana tanpa layar baru |
| Server sumber kebenaran setelah B.3 | Data HP = salinan + antrean; mengosongkan database server ikut menghapus data HP yang sudah tersinkron (7.4.7) |
| JSON langganan manual, tanpa `json_serializable` (S9, menutup K1) | Satu DTO; menghindari bentrok versi `analyzer` dengan `drift_dev` dan `riverpod_generator` |
| Kedaluwarsa token tidak dicek di HP (K4) | Pengguna yang offline lebih dari 7 hari tidak terkunci dari data lokalnya |
| Admin katalog/kategori (US-14, US-15) tidak dikerjakan | Katalog ±25 layanan dan jarang berubah; dikelola lewat migrasi Flyway baru (nomor berikutnya; V3 dipakai US-17) di `substrack-api`. Kolom `role` dan klaim role di JWT tetap ada sebagai fondasi |
| Profil: kolom `display_name` dan `password_changed_at` di V3, keduanya nullable dan tidak diisi untuk baris lama (P1, P3) | Nama sama di semua perangkat; `NULL` = belum pernah diganti, jadi token akun demo tetap sah setelah V3. Rincian 7.5.1 |
| Token dicabut lewat `iat < password_changed_at` di `CurrentUser` (P3) | Satu tempat untuk semua endpoint bertoken; tanpa klaim baru atau tabel denylist. Celah ≤ 1 detik diterima. Rincian 7.5.4 |
| Password saat ini salah = 400 `errors.currentPassword`, bukan 401 (P5) | 401 di aplikasi berarti sesi tidak sah; pesan tampil di bawah kolomnya tanpa pemetaan baru |
| Ganti email tidak mencabut token; ganti password memberi token baru (P6, P7) | Token tidak memuat email; HP yang mengganti password tetap masuk, perangkat lain keluar lewat alur 401 B.2.8 |
| `displayName` opsional di `AuthSession`, JSON lama tetap terbaca (P8) | Kartu akun tetap terisi saat server mati; akun demo di iPhone tidak keluar sendiri saat build P.1 dipasang |
| Tata letak final Pengaturan: kartu akun di atas, Keluar sendirian di bawah (P9) | Pola Pengaturan iOS dan Android; Keluar (menghapus data HP) jauh dari baris yang sering diketuk. Rincian 7.3 |
| Profil = daftar baris yang masing-masing membuka layar ubah; Simpan di bawah form (P10, T1) | Satu tujuan per layar; password saat ini hanya diminta di layar yang butuh; konsisten dengan form lain |
| Transisi diatur dengan `pageBuilder` (`MaterialPage` / `NoTransitionPage`), bukan `builder:` (F.1, pilihan A) | `builder:` di go_router 18 mencari `MaterialApp` dari `material_ui`, sehingga semua rute tanpa transisi dan tanpa geser-balik iOS. Migrasi ke `material_ui` ditunda sampai setelah presentasi. Rincian bagian 3 |
| Premium hanya prototipe UI | Bahan presentasi model freemium; tombol "Upgrade" hanya menampilkan dialog, tanpa pembayaran dan tanpa backend. B.3 berlaku untuk semua akun |
