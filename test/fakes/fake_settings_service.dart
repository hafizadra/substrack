import 'dart:async';

import 'package:subscription_tracker/data/services/settings_service.dart';

/// [SettingsService] palsu untuk kasus yang tidak bisa dibuat dengan
/// shared_preferences palsu: pembacaan yang tertunda, pembacaan gagal, dan
/// penyimpanan gagal.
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

  /// Penanda pernah menyimpan langganan (tugas 7.5b).
  bool hasSaved = false;

  /// Bila diisi, [hasSavedSubscription] melempar error ini.
  Object? hasSavedReadError;

  /// Bila diisi, [markSubscriptionSaved] melempar error ini.
  Object? markSavedError;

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

  @override
  Future<bool> hasSavedSubscription() async {
    if (hasSavedReadError case final error?) throw error;
    return hasSaved;
  }

  @override
  Future<void> markSubscriptionSaved() async {
    if (markSavedError case final error?) throw error;
    hasSaved = true;
  }
}
