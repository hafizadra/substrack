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
  Future<bool> areNotificationsEnabled() async => permissionGranted;

  @override
  Future<bool> scheduleReminder({
    required int id,
    required DateTime date,
    required String title,
    required String body,
  }) async {
    if (scheduleError case final error?) throw error;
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
  Future<void> cancel(int id) async {
    cancelledIds.add(id);
    scheduled.remove(id);
  }

  @override
  Future<void> cancelAll() async => scheduled.clear();
}
