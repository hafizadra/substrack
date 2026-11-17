/// Notifikasi yang menunggu jadwal, seperti dilaporkan sistem. Waktu
/// jadwalnya tidak tersedia dari plugin.
typedef PendingNotification = ({int id, String? title, String? body});

/// Penjadwal notifikasi pengingat (architecture.md bagian 6).
///
/// Interface ini dipakai repository dan rutinitas harian (6.2, 6.3), supaya
/// test bisa memakai versi palsu tanpa plugin platform. Implementasi
/// sungguhan: `LocalNotificationService`.
abstract interface class NotificationService {
  /// ID cadangan untuk notifikasi uji. ID pengingat sungguhan selalu ≥ 10
  /// (`subscriptionId × 10 + slot`, subscriptionId mulai dari 1), jadi 1–9
  /// tidak pernah bentrok.
  static const testNotificationId = 1;

  /// Meminta izin notifikasi (Android 13+, iOS). Mengembalikan `true` bila
  /// diizinkan. Hanya dipanggil saat pengguna menyimpan langganan dengan
  /// pengingat aktif, bukan saat aplikasi dibuka (BR-07).
  Future<bool> requestPermission();

  /// `true` bila notifikasi aplikasi ini diizinkan, tanpa menampilkan dialog.
  Future<bool> areNotificationsEnabled();

  /// Membuka halaman pengaturan notifikasi aplikasi ini di pengaturan HP
  /// (US-04 AC5). Android: halaman notifikasi aplikasi, atau info aplikasi
  /// bila tidak ada. iOS 15.4+: Settings › aplikasi › Notifikasi, atau
  /// halaman aplikasi di Settings. Mengembalikan `false` bila tidak ada
  /// halaman yang bisa dibuka.
  Future<bool> openNotificationSettings();

  /// Menjadwalkan notifikasi [id] pada [date] pukul 09.00 waktu lokal
  /// perangkat (BR-04). Jadwal lama dengan [id] yang sama dibatalkan dulu
  /// (BR-05).
  ///
  /// [date] harus tanggal tanpa jam (`dateOnly`). Mengembalikan `false` dan
  /// tidak menjadwalkan apa pun bila waktunya sudah lewat.
  Future<bool> scheduleReminder({
    required int id,
    required DateTime date,
    required String title,
    required String body,
  });

  /// Menjadwalkan notifikasi uji [delay] dari sekarang, lewat jalur yang sama
  /// dengan pengingat (exact atau fallback). Untuk uji manual saja.
  Future<void> scheduleTest(Duration delay);

  /// Membatalkan notifikasi [id], terjadwal maupun yang sedang tampil.
  Future<void> cancel(int id);

  /// Notifikasi yang masih menunggu jadwal, terurut menurut `id`. Untuk uji
  /// manual saja (tombol debug di Pengaturan).
  Future<List<PendingNotification>> pendingNotifications();

  /// Membatalkan semua notifikasi aplikasi ini.
  Future<void> cancelAll();
}
