import 'dart:async';

import 'package:subscription_tracker/data/services/settings_service.dart';

/// [SettingsService] palsu untuk kasus yang tidak bisa dibuat dengan
/// shared_preferences palsu: pembacaan yang tertunda dan penyimpanan gagal.
/// Test lain memakai service asli lewat parameter `sharedPreferences` helper.
class FakeSettingsService implements SettingsService {
  FakeSettingsService({this.days = SettingsService.fallbackReminderDays});

  /// Jarak pengingat bawaan saat ini; `null` = mati.
  int? days;

  /// Bila diisi, [defaultReminderDays] menunggu completer ini selesai, seperti
  /// shared_preferences yang lambat dibaca.
  Completer<void>? readGate;

  /// Bila diisi, [setDefaultReminderDays] melempar error ini.
  Object? saveError;

  /// Bila diisi, [defaultReminderDays] melempar error ini.
  Object? readError;

  @override
  Future<int?> defaultReminderDays() async {
    await readGate?.future;
    if (readError case final error?) throw error;
    return days;
  }

  @override
  Future<void> setDefaultReminderDays(int? days) async {
    if (saveError case final error?) throw error;
    this.days = days;
  }
}
