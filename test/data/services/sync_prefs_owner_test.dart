import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:subscription_tracker/data/services/sync_prefs.dart';

import '../../helpers/test_providers.dart';

// Tugas B.3.6: pemilik data di HP (`last_user_id`, SY-14) dan pengosongan
// status sinkron saat Keluar atau ganti akun (architecture.md 7.4.5).

void main() {
  final prefs = SyncPrefs();

  test('kunci pemilik: last_user_id', () {
    expect(SyncPrefs.lastUserIdKey, 'last_user_id');
  });

  test('belum pernah ada yang masuk → null', () async {
    setTestSharedPreferences({});
    expect(await prefs.lastUserId(), isNull);
  });

  test('setLastUserId lalu lastUserId', () async {
    setTestSharedPreferences({});
    await prefs.setLastUserId(7);
    expect(await prefs.lastUserId(), 7);
    await prefs.setLastUserId(8);
    expect(await prefs.lastUserId(), 8);
  });

  test('clearSyncStatus mengosongkan ketiga kunci status, last_user_id '
      'dan pengaturan lain tetap', () async {
    setTestSharedPreferences({
      SyncPrefs.lastSyncedAtKey: 1765000000000,
      SyncPrefs.initialUploadDoneKey: true,
      SyncPrefs.initialUploadCountKey: 3,
      SyncPrefs.lastUserIdKey: 7,
      'default_reminder_days_before': 3,
    });

    await prefs.clearSyncStatus();

    final stored = await SharedPreferences.getInstance();
    expect(stored.getKeys(), {
      SyncPrefs.lastUserIdKey,
      'default_reminder_days_before',
    });
    expect(await prefs.lastSyncedAt(), isNull);
    expect(await prefs.lastUserId(), 7);
  });

  test('setelah clearSyncStatus, unggah pertama akun berikutnya dihitung '
      'dari nol (SY-2)', () async {
    setTestSharedPreferences({
      SyncPrefs.initialUploadDoneKey: true,
      SyncPrefs.initialUploadCountKey: 3,
    });

    await prefs.clearSyncStatus();

    expect(await prefs.recordUploads(2, completed: true), 2);
  });
}
