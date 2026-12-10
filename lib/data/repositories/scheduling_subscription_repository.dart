import 'dart:async';
import 'dart:developer';

import '../../domain/logic/reminder_planner.dart';
import '../../domain/models/subscription.dart';
import '../../utils/serial_task_queue.dart';
import '../services/notification_service.dart';
import '../services/reminder_messages.dart';
import 'subscription_repository.dart';

/// Pembungkus repository yang menjaga pengingat terjadwal tetap sesuai data
/// (architecture.md bagian 6, BR-05, BR-10).
///
/// Setiap `add`/`update` yang berhasil membatalkan semua slot notifikasi
/// langganan itu, lalu menjadwalkan hasil [ReminderPlanner.planFor]. Jadi
/// perubahan status (batal trial, konversi trial, tidak aktif), pengingat
/// dimatikan, atau tanggal diubah tertangani dengan aturan yang sama.
/// `delete` membatalkan semua slotnya.
///
/// Gagal menjadwalkan tidak menggagalkan penyimpanan: datanya sudah tersimpan,
/// error dicatat, dan jadwal dipulihkan saat aplikasi dibuka (tugas 6.3).
///
/// Bagian penjadwalan berjalan lewat [SerialTaskQueue] yang sama dengan
/// `SubscriptionMaintenanceService.rescheduleAll`, supaya keduanya tidak
/// saling menyela. Penulisan ke database tetap di luar antrean.
///
/// Pemanggil berhenti menunggu jadwal setelah [scheduleTimeout], supaya
/// tombol Simpan tidak berputar selamanya bila plugin menggantung. Tugasnya
/// tetap berjalan di antrean sesuai urutan; datanya sudah tersimpan.
///
/// [onChanged] (tugas B.3.5) dipanggil setelah `add`/`update`/`delete`
/// berhasil ditulis ke database, sebelum pengingat dijadwalkan. Aplikasi
/// memakainya untuk sinkronisasi ±2 detik setelah perubahan, sehingga
/// ViewModel tidak perlu tahu soal sinkronisasi. Tidak dipanggil bila
/// penulisan gagal.
class SchedulingSubscriptionRepository implements SubscriptionRepository {
  /// [queue] harus antrean yang sama dengan `SubscriptionMaintenanceService`.
  /// [clock] memberi waktu lokal sekarang; test mengisinya dengan waktu tetap.
  /// [scheduleTimeout] dipersingkat di test.
  SchedulingSubscriptionRepository(
    this._inner,
    this._notifications, {
    required this._queue,
    DateTime Function()? clock,
    this.scheduleTimeout = const Duration(seconds: 5),
    this._onChanged,
  }) : _clock = clock ?? DateTime.now;

  /// Batas waktu pemanggil menunggu penjadwalan satu langganan.
  final Duration scheduleTimeout;

  final SubscriptionRepository _inner;
  final NotificationService _notifications;
  final SerialTaskQueue _queue;
  final DateTime Function() _clock;
  final void Function()? _onChanged;

  @override
  Stream<List<Subscription>> watchAll() => _inner.watchAll();

  @override
  Future<Subscription?> getById(int id) => _inner.getById(id);

  @override
  Future<Subscription> add(Subscription subscription) async {
    final saved = await _inner.add(subscription);
    _onChanged?.call();
    await _reschedule(saved);
    return saved;
  }

  @override
  Future<Subscription> update(Subscription subscription) async {
    final saved = await _inner.update(subscription);
    _onChanged?.call();
    await _reschedule(saved);
    return saved;
  }

  @override
  Future<void> delete(int id) async {
    await _inner.delete(id);
    _onChanged?.call();
    await _runScheduling(id, () => _cancelAllSlots(id));
  }

  Future<void> _reschedule(Subscription subscription) async {
    final id = subscription.id;
    // Repository selalu mengembalikan langganan dengan id; dicek supaya
    // tidak perlu `!`.
    if (id == null) throw StateError('Langganan tersimpan tanpa id');
    await _runScheduling(id, () async {
      // Dibatalkan dulu, supaya data yang ditolak planner tidak
      // meninggalkan jadwal lama.
      await _cancelAllSlots(id);
      final planned = ReminderPlanner.planFor(subscription, now: _clock());
      for (final reminder in planned) {
        final message = reminderMessage(subscription, reminder);
        await _notifications.scheduleReminder(
          id: reminder.notificationId,
          date: reminder.date,
          title: message.title,
          body: message.body,
        );
      }
    });
  }

  /// Menjalankan [body] lewat antrean dengan [_guard], dan berhenti menunggu
  /// setelah [scheduleTimeout]. `timeout` tidak membatalkan tugasnya: tugas
  /// itu tetap selesai di antrean, jadi urutan jadwal tidak berubah.
  Future<void> _runScheduling(
    int subscriptionId,
    Future<void> Function() body,
  ) async {
    try {
      await _queue
          .run(() => _guard(subscriptionId, body))
          .timeout(scheduleTimeout);
    } on TimeoutException catch (error, stackTrace) {
      log(
        'Pengingat langganan id $subscriptionId belum selesai dijadwalkan '
        'setelah ${scheduleTimeout.inMilliseconds} ms; tetap berjalan di antrean',
        name: 'SchedulingSubscriptionRepository',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// Membatalkan ketiga slot (tagihan, trial H-2, trial H-0), karena slot
  /// yang dipakai bisa berganti saat status berubah (BR-05, BR-10). ID sama
  /// dengan `PlannedReminder.notificationId`.
  Future<void> _cancelAllSlots(int subscriptionId) async {
    for (final slot in ReminderSlot.values) {
      await _notifications.cancel(subscriptionId * 10 + slot.index);
    }
  }

  /// Hanya error plugin ([Exception], misalnya `PlatformException`) dan data
  /// tidak valid dari [ReminderPlanner] ([ArgumentError]) yang ditangkap.
  /// Error lain adalah bug dan tetap dilempar.
  Future<void> _guard(int subscriptionId, Future<void> Function() body) async {
    try {
      await body();
    } on Exception catch (error, stackTrace) {
      _logFailure(subscriptionId, error, stackTrace);
    } on ArgumentError catch (error, stackTrace) {
      _logFailure(subscriptionId, error, stackTrace);
    }
  }

  void _logFailure(int subscriptionId, Object error, StackTrace stackTrace) {
    log(
      'Pengingat langganan id $subscriptionId gagal dijadwalkan',
      name: 'SchedulingSubscriptionRepository',
      error: error,
      stackTrace: stackTrace,
    );
  }
}
