import 'dart:developer';

import '../../domain/logic/billing_date_calculator.dart';
import '../../domain/logic/reminder_planner.dart';
import '../../domain/logic/trial_resolver.dart';
import '../../domain/models/subscription.dart';
import '../../utils/serial_task_queue.dart';
import '../repositories/subscription_repository.dart';
import 'notification_service.dart';
import 'reminder_messages.dart';

/// Rutinitas "saat aplikasi dibuka" (architecture.md bagian 6): konversi
/// trial yang sudah berakhir (BR-06), roll-forward tanggal tagihan ACTIVE
/// yang sudah lewat (BR-03), lalu penjadwalan ulang semua pengingat (BR-11).
class SubscriptionMaintenanceService {
  /// [queue] harus antrean yang sama dengan `SchedulingSubscriptionRepository`.
  /// [clock] memberi waktu lokal sekarang; test mengisinya dengan waktu tetap.
  SubscriptionMaintenanceService(
    this._repository,
    this._notifications, {
    required this._queue,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final SubscriptionRepository _repository;
  final NotificationService _notifications;
  final SerialTaskQueue _queue;
  final DateTime Function() _clock;

  /// Memproses semua langganan untuk [today] (tanggal tanpa jam), lalu
  /// menjadwalkan ulang pengingat dari data yang sudah diperbarui.
  ///
  /// Hanya langganan yang berubah yang disimpan ulang (`updated`). Langganan
  /// dengan data rusak ([ArgumentError] dari logika domain) dilewati dan
  /// dicatat (`skipped`), supaya langganan lain tetap diproses.
  ///
  /// Bagian ini sengaja tidak masuk antrean: `update` di bawah ikut
  /// menjadwalkan lewat antrean, jadi membungkusnya akan deadlock.
  Future<({int updated, int skipped})> run({required DateTime today}) async {
    final subscriptions = await _repository.watchAll().first;
    var updated = 0;
    var skipped = 0;
    for (final original in subscriptions) {
      final Subscription refreshed;
      try {
        refreshed = BillingDateCalculator.rollForward(
          TrialResolver.convertIfEnded(original, today: today),
          today: today,
        );
      } on ArgumentError catch (error) {
        log(
          'Langganan id ${original.id} dilewati: data tidak valid',
          name: 'SubscriptionMaintenance',
          error: error,
        );
        skipped++;
        continue;
      }
      if (refreshed == original) continue;
      await _repository.update(refreshed);
      updated++;
    }
    await rescheduleAll();
    return (updated: updated, skipped: skipped);
  }

  /// Menyamakan notifikasi terjadwal dengan data: paling banyak
  /// [ReminderPlanner.maxScheduled] pengingat terdekat dijadwalkan (BR-11),
  /// dan pengingat terjadwal yang tidak ada di rencana dibatalkan.
  ///
  /// Izin tidak dicek dan tidak diminta (BR-07). Di iOS jadwal tanpa izin
  /// dibuang sistem; di Android alarmnya tetap tersimpan. Pembukaan aplikasi
  /// berikutnya mengulang langkah ini, jadi izin yang diberikan belakangan
  /// tetap menghasilkan pengingat.
  ///
  /// Hasil: `scheduled` = pengingat yang dijadwalkan, `skipped` = langganan
  /// yang datanya ditolak [ReminderPlanner], `failed` = pengingat yang gagal
  /// dijadwalkan plugin. Satu kegagalan tidak menghentikan yang lain.
  Future<({int scheduled, int skipped, int failed})> rescheduleAll() =>
      // Data dibaca di dalam antrean, supaya simpan/ubah/hapus yang terjadi
      // bersamaan menjadwalkan sesudahnya dengan data terbaru.
      _queue.run(_rescheduleAll);

  Future<({int scheduled, int skipped, int failed})> _rescheduleAll() async {
    final now = _clock();
    final subscriptions = await _repository.watchAll().first;

    // planAll gagal seluruhnya bila satu langganan rusak, jadi tiap
    // langganan dicek dulu dengan planFor.
    final valid = <Subscription>[];
    var skipped = 0;
    for (final subscription in subscriptions) {
      try {
        ReminderPlanner.planFor(subscription, now: now);
        valid.add(subscription);
      } on ArgumentError catch (error) {
        log(
          'Pengingat langganan id ${subscription.id} dilewati: data tidak valid',
          name: 'SubscriptionMaintenance',
          error: error,
        );
        skipped++;
      }
    }
    final planned = ReminderPlanner.planAll(valid, now: now);

    await _cancelUnplanned({for (final r in planned) r.notificationId});

    final byId = {
      for (final subscription in valid) ?subscription.id: subscription,
    };
    var scheduled = 0;
    var failed = 0;
    for (final reminder in planned) {
      final subscription = byId[reminder.subscriptionId];
      // planFor selalu memakai id langganannya sendiri.
      if (subscription == null) {
        throw StateError('Rencana tanpa langganan ${reminder.subscriptionId}');
      }
      final message = reminderMessage(subscription, reminder);
      try {
        final ok = await _notifications.scheduleReminder(
          id: reminder.notificationId,
          date: reminder.date,
          title: message.title,
          body: message.body,
        );
        if (ok) scheduled++;
      } on Exception catch (error, stackTrace) {
        _logPluginFailure(
          'Pengingat ${reminder.notificationId} gagal dijadwalkan',
          error,
          stackTrace,
        );
        failed++;
      }
    }
    return (scheduled: scheduled, skipped: skipped, failed: failed);
  }

  /// Membatalkan pengingat terjadwal yang tidak ada di [keep]: sisa di luar
  /// batas 64, jadwal basi, atau jadwal langganan yang sudah tidak ada.
  ///
  /// Sengaja tidak memakai `cancelAll`, supaya notifikasi yang sudah tampil
  /// dan notifikasi uji tidak ikut terhapus. Kalau daftar jadwal tidak
  /// terbaca, pembersihan dilewati dan diulang saat aplikasi dibuka lagi.
  Future<void> _cancelUnplanned(Set<int> keep) async {
    final List<PendingNotification> pending;
    try {
      pending = await _notifications.pendingNotifications();
    } on Exception catch (error, stackTrace) {
      _logPluginFailure('Daftar jadwal tidak terbaca', error, stackTrace);
      return;
    }
    for (final notification in pending) {
      // ID 1–9 cadangan (notifikasi uji), bukan pengingat; lihat
      // NotificationService.testNotificationId.
      if (notification.id < 10 || keep.contains(notification.id)) continue;
      try {
        await _notifications.cancel(notification.id);
      } on Exception catch (error, stackTrace) {
        _logPluginFailure(
          'Jadwal ${notification.id} gagal dibatalkan',
          error,
          stackTrace,
        );
      }
    }
  }

  void _logPluginFailure(String message, Object error, StackTrace stackTrace) {
    log(
      message,
      name: 'SubscriptionMaintenance',
      error: error,
      stackTrace: stackTrace,
    );
  }
}
