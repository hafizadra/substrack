import 'dart:developer';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../domain/date_only.dart';
import '../../domain/logic/reminder_planner.dart';
import 'notification_service.dart';

/// [NotificationService] dengan flutter_local_notifications.
///
/// Inisialisasi (zona waktu dan plugin) berjalan sekali, saat method pertama
/// dipanggil, supaya tidak menahan tampilan pertama aplikasi. Izin tidak
/// diminta saat inisialisasi (BR-07).
class LocalNotificationService implements NotificationService {
  LocalNotificationService(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;

  Future<void>? _initialized;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'reminders',
      'Pengingat tagihan',
      channelDescription: 'Pengingat sebelum tagihan dan akhir free trial',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  @override
  Future<bool> requestPermission() async {
    await _ensureInitialized();
    final android = _androidPlugin;
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _iosPlugin;
    if (ios != null) {
      return await ios.requestPermissions(alert: true, sound: true) ?? false;
    }
    return false;
  }

  @override
  Future<bool> areNotificationsEnabled() async {
    await _ensureInitialized();
    final android = _androidPlugin;
    if (android != null) {
      return await android.areNotificationsEnabled() ?? false;
    }
    final ios = _iosPlugin;
    if (ios != null) {
      return (await ios.checkPermissions())?.isEnabled ?? false;
    }
    return false;
  }

  @override
  Future<bool> openNotificationSettings() async {
    await _ensureInitialized();
    final android = _androidPlugin;
    if (android != null) {
      return await android.openAppNotificationSettings() ?? false;
    }
    final ios = _iosPlugin;
    if (ios != null) {
      return await ios.openAppNotificationSettings() ?? false;
    }
    return false;
  }

  @override
  Future<bool> scheduleReminder({
    required int id,
    required DateTime date,
    required String title,
    required String body,
  }) async {
    await _ensureInitialized();
    // BR-05: jadwal lama selalu dibatalkan dulu, walaupun yang baru tidak
    // jadi dijadwalkan karena waktunya sudah lewat.
    await _plugin.cancel(id: id);
    final at = reminderDateTime(date, tz.local);
    if (!at.isAfter(tz.TZDateTime.now(tz.local))) return false;
    await _schedule(
      id: id,
      at: at,
      title: title,
      body: body,
      canScheduleExact: await _canScheduleExact(),
    );
    return true;
  }

  @override
  Future<void> scheduleTest(Duration delay) async {
    await _ensureInitialized();
    final canExact = await _canScheduleExact();
    await _plugin.cancel(id: NotificationService.testNotificationId);
    await _schedule(
      id: NotificationService.testNotificationId,
      at: tz.TZDateTime.now(tz.local).add(delay),
      title: 'Notifikasi uji',
      body: canExact
          ? 'Pengingat berfungsi (tepat waktu).'
          : 'Pengingat berfungsi (tidak tepat waktu, bisa tertunda).',
      canScheduleExact: canExact,
    );
  }

  @override
  Future<void> cancel(int id) async {
    await _ensureInitialized();
    await _plugin.cancel(id: id);
  }

  @override
  Future<List<PendingNotification>> pendingNotifications() async {
    await _ensureInitialized();
    final requests = await _plugin.pendingNotificationRequests();
    return [
      for (final request in requests)
        (id: request.id, title: request.title, body: request.body),
    ]..sort((a, b) => a.id.compareTo(b.id));
  }

  @override
  Future<void> cancelAll() async {
    await _ensureInitialized();
    await _plugin.cancelAll();
  }

  AndroidFlutterLocalNotificationsPlugin? get _androidPlugin => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  IOSFlutterLocalNotificationsPlugin? get _iosPlugin => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  /// Izin exact alarm hanya ada di Android; iOS mengabaikan mode Android.
  Future<bool> _canScheduleExact() async =>
      await _androidPlugin?.canScheduleExactNotifications() ?? false;

  Future<void> _schedule({
    required int id,
    required tz.TZDateTime at,
    required String title,
    required String body,
    required bool canScheduleExact,
  }) async {
    await _plugin.zonedSchedule(
      id: id,
      scheduledDate: at,
      notificationDetails: _details,
      androidScheduleMode: scheduleModeFor(canScheduleExact: canScheduleExact),
      title: title,
      body: body,
    );
  }

  /// Init yang gagal tidak disimpan, supaya panggilan berikutnya mencoba lagi.
  Future<void> _ensureInitialized() =>
      _initialized ??= _initialize().catchError((Object error, StackTrace st) {
        _initialized = null;
        Error.throwWithStackTrace(error, st);
      });

  Future<void> _initialize() async {
    tzdata.initializeTimeZones();
    final timezone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(
      resolveLocation(timezone.identifier, DateTime.now().timeZoneOffset),
    );
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        // BR-07: izin diminta lewat requestPermission, bukan saat init.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
  }
}

/// Waktu pengingat untuk [date] (tanggal tanpa jam): pukul
/// [ReminderPlanner.reminderHour] di zona [location] (BR-04).
///
/// Melempar [ArgumentError] bila [date] masih punya komponen jam.
tz.TZDateTime reminderDateTime(DateTime date, tz.Location location) {
  if (!isDateOnly(date)) {
    throw ArgumentError.value(date, 'date', 'harus dateOnly');
  }
  return tz.TZDateTime(
    location,
    date.year,
    date.month,
    date.day,
    ReminderPlanner.reminderHour,
  );
}

/// Mode jadwal Android (BR-07): exact bila diizinkan, selain itu inexact.
/// Keduanya `AllowWhileIdle`, supaya tetap muncul saat HP dalam mode Doze.
AndroidScheduleMode scheduleModeFor({required bool canScheduleExact}) =>
    canScheduleExact
    ? AndroidScheduleMode.exactAllowWhileIdle
    : AndroidScheduleMode.inexactAllowWhileIdle;

/// Zona waktu [identifier] dari perangkat (misalnya `Asia/Jakarta`).
///
/// Bila nama itu tidak ada di database timezone, dipakai zona dengan
/// [offset] tetap (offset perangkat saat ini), bukan UTC: 09.00 UTC sama
/// dengan 16.00 WIB. Zona pengganti ini tidak mengenal perubahan jam musim
/// panas.
tz.Location resolveLocation(String identifier, Duration offset) {
  try {
    return tz.getLocation(identifier);
  } on tz.LocationNotFoundException catch (error) {
    log(
      'Zona waktu "$identifier" tidak dikenal; memakai offset tetap $offset',
      name: 'NotificationService',
      error: error,
    );
    final name = 'Fixed/$identifier';
    return tz.Location(name, [tz.minTime], [0], [
      tz.TimeZone(offset, isDst: false, abbreviation: name),
    ]);
  }
}
