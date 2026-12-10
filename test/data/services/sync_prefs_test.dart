import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/services/sync_prefs.dart';

import '../../helpers/test_providers.dart';

// Tugas B.3.5: waktu sinkron terakhir (SY-10) dan penanda unggah pertama
// (SY-2) di shared_preferences.

void main() {
  final prefs = SyncPrefs();

  test('waktu sinkron terakhir: kosong lalu tersimpan', () async {
    setTestSharedPreferences({});
    expect(await prefs.lastSyncedAt(), isNull);

    final at = DateTime(2026, 12, 10, 14, 5);
    await prefs.setLastSyncedAt(at);

    expect(await prefs.lastSyncedAt(), at);
  });

  group('recordUploads (SY-2)', () {
    setUp(() => setTestSharedPreferences({}));

    test('putaran terputus menambah jumlah tanpa pesan', () async {
      expect(await prefs.recordUploads(2, completed: false), isNull);
      expect(await prefs.recordUploads(0, completed: false), isNull);
      expect(await prefs.recordUploads(3, completed: true), 5);
    });

    test('setelah putaran pertama yang tuntas tidak pernah lagi', () async {
      expect(await prefs.recordUploads(1, completed: true), 1);
      expect(await prefs.recordUploads(4, completed: true), isNull);
      expect(await prefs.recordUploads(4, completed: false), isNull);
    });

    test('tuntas tanpa unggahan → null, dan penanda tetap diisi', () async {
      expect(await prefs.recordUploads(0, completed: true), isNull);
      expect(await prefs.recordUploads(3, completed: true), isNull);
    });

    test('kunci yang dipakai (dikosongkan B.3.6 saat Keluar)', () async {
      await prefs.recordUploads(2, completed: false);
      await prefs.setLastSyncedAt(DateTime(2026, 12, 10));
      setTestSharedPreferences({
        SyncPrefs.initialUploadDoneKey: true,
        SyncPrefs.initialUploadCountKey: 9,
      });

      expect(await prefs.recordUploads(1, completed: true), isNull);
      expect(await prefs.lastSyncedAt(), isNull);
    });
  });
}
