import 'dart:async';

import 'package:subscription_tracker/data/services/notification_service.dart';

/// Satu notifikasi yang dijadwalkan lewat [FakeNotificationService].
typedef ScheduledReminder = ({
  int id,
  DateTime date,
  String title,
  String body,
});

/// Penjadwal notifikasi palsu untuk test: menyimpan jadwal di memori dan
/// mencatat panggilan, tanpa plugin platform.
class FakeNotificationService implements NotificationService {
  FakeNotificationService({this.permissionGranted = true});

  /// Jawaban [requestPermission] dan [areNotificationsEnabled].
  bool permissionGranted;

  /// Bila diisi, [scheduleReminder] dan [scheduleTest] melempar error ini.
  Object? scheduleError;

  /// Bila diisi, [areNotificationsEnabled] melempar error ini.
  Object? enabledCheckError;

  /// Jawaban [openNotificationSettings].
  bool openSettingsResult = true;

  /// Bila diisi, [openNotificationSettings] melempar error ini.
  Object? openSettingsError;

  var openSettingsCalls = 0;

  /// Bila diisi, [pendingNotifications] melempar error ini.
  Object? pendingError;

  /// ID yang membuat [scheduleReminder] melempar [Exception] (simulasi
  /// plugin gagal untuk satu pengingat saja).
  final failingIds = <int>{};

  /// Bila diisi, [pendingNotifications] menunggu sampai completer ini
  /// selesai, supaya test bisa menahan proses di tengah jalan.
  Completer<void>? pendingGate;

  /// Bila diisi, [scheduleReminder] menunggu sampai completer ini selesai
  /// (simulasi plugin menggantung).
  Completer<void>? scheduleGate;

  /// Jadwal yang masih aktif, per ID.
  final scheduled = <int, ScheduledReminder>{};

  /// ID yang dibatalkan, berurutan.
  final cancelledIds = <int>[];

  var permissionRequests = 0;
  final testDelays = <Duration>[];

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return permissionGranted;
  }

  @override
  Future<bool> areNotificationsEnabled() async {
    if (enabledCheckError case final error?) throw error;
    return permissionGranted;
  }

  @override
  Future<bool> openNotificationSettings() async {
    openSettingsCalls++;
    if (openSettingsError case final error?) throw error;
    return openSettingsResult;
  }

  @override
  Future<bool> scheduleReminder({
    required int id,
    required DateTime date,
    required String title,
    required String body,
  }) async {
    if (scheduleError case final error?) throw error;
    if (failingIds.contains(id)) throw Exception('Gagal menjadwalkan $id');
    if (scheduleGate case final gate?) await gate.future;
    await cancel(id);
    scheduled[id] = (id: id, date: date, title: title, body: body);
    return true;
  }

  @override
  Future<void> scheduleTest(Duration delay) async {
    if (scheduleError case final error?) throw error;
    testDelays.add(delay);
  }

  @override
  Future<List<PendingNotification>> pendingNotifications() async {
    if (pendingError case final error?) throw error;
    if (pendingGate case final gate?) await gate.future;
    return [
      for (final reminder in scheduled.values)
        (id: reminder.id, title: reminder.title, body: reminder.body),
    ]..sort((a, b) => a.id.compareTo(b.id));
  }

  @override
  Future<void> cancel(int id) async {
    cancelledIds.add(id);
    scheduled.remove(id);
  }

  @override
  Future<void> cancelAll() async => scheduled.clear();
}
