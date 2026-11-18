# Arsitektur — Subscription Tracker (Mobile)

Mengikuti panduan arsitektur resmi Flutter (UI layer + data layer, pola MVVM):
https://docs.flutter.dev/app-architecture/guide

## 1. Gambaran

```text
View (widget) ──► ViewModel (AsyncNotifier/StreamNotifier) ──► Repository (interface)
                                                                │
                                       tahap 1: LocalSubscriptionRepository ──► Drift (SQLite)
                                       tahap 2: SyncedSubscriptionRepository ──► Dio → Spring Boot
                                                                                 └► Drift (cache)

ViewModel / Repository ──► domain/logic (Dart murni: biaya, tanggal, pengingat, trial)
Repository ──► NotificationService ──► flutter_local_notifications
```

- **View** hanya menampilkan state dan meneruskan aksi pengguna ke ViewModel.
- **ViewModel** menyimpan state layar (`AsyncValue`: loading, error, data) dan memanggil repository.
  `AsyncNotifier` untuk data yang dimuat sekali (`build()` mengembalikan `Future`);
  `StreamNotifier` untuk data yang terus berubah dari `watchAll()` (`build()` mengembalikan
  `Stream`), sehingga layar diperbarui otomatis saat data berubah. ViewModel menyiapkan teks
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
| `/settings` | Pengaturan | Tab 3: jarak pengingat bawaan, info izin |

Rute di bawah `/subscriptions` (form tambah, detail, form ubah) ditumpuk di navigator root
(`parentNavigatorKey`), jadi tampil di atas tab tanpa NavigationBar.

Tahap 2 menambah `/login`, `/register`, dan redirect go_router bagi pengguna yang belum masuk.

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

Indeks: `(status)`, `(nextPaymentDate)`.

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

Tahap 2 menambah: dio, flutter_secure_storage, json_annotation + json_serializable.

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

## 7. Tahap 2 (ringkas, belum dikerjakan)

- Backend terpisah: folder/repo `subscription-tracker-api`, Spring Boot (Controller → Service →
  Repository) + Spring Security JWT + MySQL, skema dari proyek Software Engineering ditambah
  `users.role`, `catalog_services`, `status_changed_at`, `billing_day`.
- Endpoint minimal: `POST /auth/register`, `POST /auth/login`, `GET/POST /subscriptions`,
  `PUT/DELETE /subscriptions/{id}`, `GET /categories`, `GET /catalog-services`.
- Harga dikirim sebagai integer rupiah di JSON.
- Flutter: `SyncedSubscriptionRepository` menulis ke server dulu, lalu memperbarui Drift
  dengan `remoteId`; Drift tetap dibaca saat offline.

## 8. Keputusan

| Keputusan | Alasan |
| --- | --- |
| Offline dulu, backend belakangan | Nilai inti (catat, ingatkan, hitung) tidak butuh server; risiko sinkronisasi ditunda |
| Spring Boot, bukan backend Laravel tim | Tugas perorangan; kode Laravel bukan buatan sendiri |
| US-14 turun ke Should, katalog seed | Konsisten dengan US-03 (Should); MVP tanpa sistem peran |
| Uang sebagai int rupiah | Hindari error pembulatan double |
| Tanggal sebagai teks ISO | Hindari pergeseran zona waktu |
| Riverpod dengan generator | build_runner sudah wajib untuk Drift |
