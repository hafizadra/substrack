import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/services/subscription_sync_service.dart';
import 'package:subscription_tracker/data/services/sync_prefs.dart';
import 'package:subscription_tracker/data/services/sync_trigger.dart';

import '../../helpers/test_providers.dart';

// Tugas B.3.5: pemicu sinkronisasi (architecture.md 7.4.3), SY-2, SY-10.
//
// Semua test memakai `testWidgets`, karena setiap test di dalamnya berjalan
// dengan waktu palsu (FakeAsync): `tester.pump(durasi)` memajukan jam dan
// menjalankan timer yang jatuh tempo, tanpa menunggu sungguhan. Jam
// `SyncTrigger` diisi `tester.binding.clock`, yang ikut maju.

/// `syncAndPull` palsu. Seperti service asli, panggilan selama putaran
/// berjalan mendapat Future yang sama (B.3.3).
class _FakeSync {
  int calls = 0;

  /// Hasil putaran berikutnya.
  SyncReport next = const SyncReport();

  /// Bila diisi, putaran menunggu completer ini.
  Completer<void>? gate;

  Future<SyncReport>? _running;

  Future<SyncReport> call() {
    calls++;
    return _running ??= _round().whenComplete(() => _running = null);
  }

  Future<SyncReport> _round() async {
    await gate?.future;
    return next;
  }
}

void main() {
  late _FakeSync sync;
  late bool signedIn;
  late StreamController<void> changes;
  late StreamController<SyncNotice> notices;

  setUp(() {
    setTestSharedPreferences({});
    sync = _FakeSync();
    signedIn = true;
    changes = StreamController<void>.broadcast();
    notices = StreamController<SyncNotice>.broadcast();
  });

  SyncTrigger trigger(WidgetTester tester, {bool automatic = true}) {
    final created = SyncTrigger(
      syncAndPull: sync.call,
      isSignedIn: () async => signedIn,
      prefs: SyncPrefs(),
      notices: notices.stream,
      localChanges: changes.stream,
      automatic: automatic,
      clock: () => tester.binding.clock.now(),
    );
    addTearDown(created.dispose);
    return created;
  }

  group('debounce setelah perubahan', () {
    testWidgets('tiga perubahan dalam 2 detik → satu putaran, 2 detik setelah '
        'perubahan terakhir', (tester) async {
      final t = trigger(tester);

      t.requestSoon();
      await tester.pump(const Duration(milliseconds: 800));
      t.requestSoon();
      await tester.pump(const Duration(milliseconds: 800));
      t.requestSoon();
      await tester.pump(const Duration(milliseconds: 1900));
      expect(sync.calls, 0, reason: '1,9 detik setelah perubahan terakhir');
      expect(t.hasPendingRequest, isTrue);

      await tester.pump(const Duration(milliseconds: 100));
      expect(sync.calls, 1);
      expect(t.hasPendingRequest, isFalse);

      await tester.pump(const Duration(seconds: 10));
      expect(sync.calls, 1);
    });

    testWidgets('kabar dari LocalChangeSignal memicu debounce', (tester) async {
      trigger(tester);

      changes.add(null);
      await tester.pump();
      changes.add(null);
      await tester.pump(const Duration(seconds: 2));

      expect(sync.calls, 1);
    });

    testWidgets('syncNow membatalkan debounce yang menunggu', (tester) async {
      final t = trigger(tester);

      t.requestSoon();
      await t.syncNow();
      await tester.pump(const Duration(seconds: 5));

      expect(sync.calls, 1);
    });

    testWidgets('cancelPending (keluar) → tidak ada putaran', (tester) async {
      final t = trigger(tester);

      t.requestSoon();
      t.cancelPending();
      await tester.pump(const Duration(seconds: 5));

      expect(sync.calls, 0);
    });

    testWidgets('dispose membatalkan timer; tidak ada timer tertinggal', (
      tester,
    ) async {
      final t = trigger(tester);

      t.requestSoon();
      t.dispose();
      await tester.pump(const Duration(seconds: 5));

      expect(sync.calls, 0);
      // Timer yang masih menunggu di akhir testWidgets membuat test gagal
      // ("A Timer is still pending").
    });

    testWidgets('belum masuk saat timer berbunyi → tidak ada putaran', (
      tester,
    ) async {
      final t = trigger(tester);

      t.requestSoon();
      signedIn = false;
      await tester.pump(const Duration(seconds: 2));

      expect(sync.calls, 0);
    });
  });

  group('belum masuk', () {
    testWidgets('syncNow dan resumed tidak menjalankan putaran', (
      tester,
    ) async {
      signedIn = false;
      final t = trigger(tester);

      expect(await t.syncNow(), isNull);
      expect(await t.resumed(), isNull);
      expect(sync.calls, 0);
    });
  });

  group('pemicu otomatis dimatikan (bawaan helper test)', () {
    testWidgets('perubahan dan resume diabaikan; syncNow tetap berjalan', (
      tester,
    ) async {
      final t = trigger(tester, automatic: false);

      changes.add(null);
      t.requestSoon();
      expect(t.hasPendingRequest, isFalse);
      expect(await t.resumed(), isNull);
      await tester.pump(const Duration(seconds: 5));
      expect(sync.calls, 0);

      expect(await t.syncNow(), isNotNull);
      expect(sync.calls, 1);
    });
  });

  group('resume paling sering sekali per menit', () {
    testWidgets('resume sebelum pernah sinkron → berjalan', (tester) async {
      final t = trigger(tester);

      expect(await t.resumed(), isNotNull);
      expect(sync.calls, 1);
    });

    testWidgets('dihitung dari putaran tuntas terakhir oleh pemicu mana pun', (
      tester,
    ) async {
      final t = trigger(tester);
      await t.syncNow(); // misalnya saat dibuka

      await tester.pump(const Duration(seconds: 59));
      expect(await t.resumed(), isNull);
      expect(sync.calls, 1);

      await tester.pump(const Duration(seconds: 1));
      expect(await t.resumed(), isNotNull);
      expect(sync.calls, 2);

      await tester.pump(const Duration(seconds: 30));
      expect(await t.resumed(), isNull, reason: 'diukur dari resume tadi');
      expect(sync.calls, 2);
    });

    testWidgets('putaran terakhir berhenti (offline, 5xx) → resume tidak '
        'dibatasi, jadi perubahan belum terkirim tidak tertahan', (
      tester,
    ) async {
      for (final stop in [SyncStop.unreachable, SyncStop.serverError]) {
        final t = trigger(tester);
        sync.next = const SyncReport();
        await t.syncNow(); // tuntas, misalnya saat dibuka
        await tester.pump(const Duration(seconds: 10));
        sync.next = SyncReport(stoppedBy: stop);
        await t.syncNow(); // debounce setelah simpan, gagal
        final before = sync.calls;

        await tester.pump(const Duration(seconds: 10));
        expect(await t.resumed(), isNotNull, reason: stop.name);
        expect(sync.calls, before + 1, reason: stop.name);
        t.dispose();
      }
    });

    testWidgets('setelah resume yang tuntas, batas berlaku lagi', (
      tester,
    ) async {
      final t = trigger(tester);
      sync.next = const SyncReport(stoppedBy: SyncStop.unreachable);
      await t.syncNow();
      sync.next = const SyncReport();
      expect(await t.resumed(), isNotNull);

      await tester.pump(const Duration(seconds: 5));
      expect(await t.resumed(), isNull);
      expect(sync.calls, 2);
    });
  });

  group('pemicu tidak menumpuk', () {
    testWidgets('pemicu saat putaran berjalan bergabung dengan putaran itu; '
        'hasilnya dicatat sekali', (tester) async {
      final t = trigger(tester);
      final messages = <String>[];
      t.messages.listen((m) => messages.add(m.text));
      sync
        ..gate = Completer<void>()
        ..next = const SyncReport(pushed: 3, uploaded: 3);

      final first = t.syncNow();
      await tester.pump();
      final second = t.syncNow();
      final third = t.resumed();
      await tester.pump();
      sync.gate!.complete();

      final reports = await Future.wait([first, second, third]);
      await tester.pump();

      expect(reports.map((r) => r?.uploaded), [3, 3, 3]);
      expect(messages, ['3 langganan di HP ini disimpan ke akunmu.']);
    });
  });

  group('unggah pertama (SY-2)', () {
    testWidgets('jumlah dari putaran yang terputus ikut dihitung; pesan '
        'satu kali saat putaran pertama tuntas', (tester) async {
      final t = trigger(tester);
      final messages = <String>[];
      t.messages.listen((m) => messages.add(m.text));

      sync.next = const SyncReport(
        uploaded: 2,
        stoppedBy: SyncStop.unreachable,
      );
      await t.syncNow();
      await tester.pump();
      expect(messages, isEmpty);

      sync.next = const SyncReport(uploaded: 1);
      await t.syncNow();
      await tester.pump();
      expect(messages, ['3 langganan di HP ini disimpan ke akunmu.']);

      sync.next = const SyncReport(uploaded: 5);
      await t.syncNow();
      await tester.pump();
      expect(messages, hasLength(1), reason: 'hanya satu kali');
    });

    testWidgets('putaran pertama tuntas tanpa unggahan → diam, dan tidak '
        'pernah muncul lagi', (tester) async {
      final t = trigger(tester);
      final messages = <String>[];
      t.messages.listen((m) => messages.add(m.text));

      await t.syncNow();
      sync.next = const SyncReport(uploaded: 4);
      await t.syncNow();
      await tester.pump();

      expect(messages, isEmpty);
    });

    testWidgets('penanda bertahan setelah aplikasi dibuka ulang', (
      tester,
    ) async {
      sync.next = const SyncReport(uploaded: 2);
      await trigger(tester).syncNow();

      final reopened = trigger(tester);
      final messages = <String>[];
      reopened.messages.listen((m) => messages.add(m.text));
      await reopened.syncNow();
      await tester.pump();

      expect(messages, isEmpty);
    });
  });

  group('waktu sinkron terakhir (SY-10)', () {
    testWidgets('hanya disimpan untuk putaran yang tuntas', (tester) async {
      final t = trigger(tester);
      final completions = <DateTime>[];
      t.completions.listen(completions.add);
      expect(await t.lastSyncedAt(), isNull);

      sync.next = const SyncReport(stoppedBy: SyncStop.unreachable);
      await t.syncNow();
      await tester.pump();
      expect(await t.lastSyncedAt(), isNull);
      expect(completions, isEmpty);

      await tester.pump(const Duration(minutes: 3));
      sync.next = const SyncReport();
      await t.syncNow();
      await tester.pump();
      final now = tester.binding.clock.now();
      expect(completions, [now]);
      expect(
        (await t.lastSyncedAt())?.millisecondsSinceEpoch,
        now.millisecondsSinceEpoch,
      );
    });
  });

  testWidgets('pemberitahuan petugas sinkronisasi diteruskan ke messages', (
    tester,
  ) async {
    final t = trigger(tester);
    final messages = <String>[];
    t.messages.listen((m) => messages.add(m.text));

    notices
      ..add(const SyncUpdatedElsewhere('Netflix'))
      ..add(const SyncDeletedElsewhere('Spotify'));
    await tester.pump();

    expect(messages, [
      'Netflix diperbarui dari perangkat lain.',
      'Spotify sudah dihapus di perangkat lain.',
    ]);
  });
}
