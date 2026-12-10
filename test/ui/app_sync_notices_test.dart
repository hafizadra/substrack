import 'dart:async';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/app.dart';
import 'package:subscription_tracker/data/database/app_database.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/services/subscription_sync_service.dart';
import 'package:subscription_tracker/data/services/sync_prefs.dart';
import 'package:subscription_tracker/data/services/sync_trigger.dart';

import '../helpers/test_providers.dart';

// Tugas B.3.5: pemberitahuan sinkronisasi tampil sebagai SnackBar di layar
// mana pun lewat scaffoldMessengerKey MaterialApp.router, tanpa layar baru
// (SY-2, SY-6, SY-7). Tugas B.3.7: pemberitahuan juga tetap tampil bila
// putarannya dipicu tombol "Sinkronkan sekarang" (temuan MTS-06).

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  late StreamController<SyncNotice> notices;
  late SyncTrigger trigger;
  late SyncReport nextReport;

  /// Satu putaran palsu; bawaan: langsung selesai dengan [nextReport].
  late Future<SyncReport> Function() round;

  Future<void> pumpApp(WidgetTester tester) async {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);
    notices = StreamController<SyncNotice>.broadcast();
    addTearDown(notices.close);
    nextReport = const SyncReport();
    round = () async => nextReport;

    await tester.pumpWidget(
      testProviderScope(
        database: db,
        overrides: [
          syncTriggerProvider.overrideWith((ref) {
            trigger = SyncTrigger(
              syncAndPull: () => round(),
              isSignedIn: () async => true,
              prefs: SyncPrefs(),
              notices: notices.stream,
              automatic: false,
            );
            ref.onDispose(trigger.dispose);
            return trigger;
          }),
        ],
        child: const SubscriptionTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openSubscriptionsTab(WidgetTester tester) async {
    await tester.tap(find.text('Langganan').last);
    await tester.pumpAndSettle();
  }

  testWidgets('"… diperbarui/dihapus dari perangkat lain" tampil di tab '
      'Langganan, bergantian', (tester) async {
    await pumpApp(tester);
    await openSubscriptionsTab(tester);

    notices
      ..add(const SyncUpdatedElsewhere('Netflix'))
      ..add(const SyncDeletedElsewhere('Spotify'));
    await tester.pumpAndSettle();

    expect(
      find.text('Netflix diperbarui dari perangkat lain.'),
      findsOneWidget,
    );
    expect(find.text('Spotify sudah dihapus di perangkat lain.'), findsNothing);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    expect(find.text('Netflix diperbarui dari perangkat lain.'), findsNothing);
    expect(
      find.text('Spotify sudah dihapus di perangkat lain.'),
      findsOneWidget,
    );
  });

  testWidgets('dua pemberitahuan dengan teks sama tetap tampil dua kali', (
    tester,
  ) async {
    await pumpApp(tester);

    notices
      ..add(const SyncUpdatedElsewhere('Netflix'))
      ..add(const SyncUpdatedElsewhere('Netflix'));
    await tester.pumpAndSettle();
    expect(
      find.text('Netflix diperbarui dari perangkat lain.'),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(
      find.text('Netflix diperbarui dari perangkat lain.'),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Netflix diperbarui dari perangkat lain.'), findsNothing);
  });

  testWidgets('unggah pertama (SY-2): satu kali', (tester) async {
    await pumpApp(tester);
    await openSubscriptionsTab(tester);

    nextReport = const SyncReport(pushed: 3, uploaded: 3);
    await tester.runAsync(trigger.syncNow);
    await tester.pumpAndSettle();
    expect(
      find.text('3 langganan di HP ini disimpan ke akunmu.'),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.runAsync(trigger.syncNow);
    await tester.pumpAndSettle();
    expect(
      find.text('3 langganan di HP ini disimpan ke akunmu.'),
      findsNothing,
    );
  });

  // Temuan MTS-06 (SY-6, SY-7): baris "Sinkronkan sekarang" dulu memanggil
  // hideCurrentSnackBar saat menampilkan pesannya, sehingga pemberitahuan
  // yang muncul selama putaran langsung hilang. Pesan tombol harus antre
  // setelahnya, seperti aturan SnackBar global di app.dart.
  testWidgets(
    'tombol "Sinkronkan sekarang": pemberitahuan dari putaran itu tetap '
    'tampil, lalu "Sinkronisasi selesai." (SY-6)',
    (tester) async {
      await pumpApp(tester);
      final release = Completer<void>();
      round = () async {
        notices.add(const SyncUpdatedElsewhere('Netflix'));
        await release.future;
        return const SyncReport(updatedElsewhere: 1);
      };
      final notice = find.text('Netflix diperbarui dari perangkat lain.');
      final done = find.text('Sinkronisasi selesai.');

      await tester.tap(find.text('Pengaturan').last);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Sinkronkan sekarang'), 100);
      await tester.tap(find.text('Sinkronkan sekarang'));
      // Selama putaran indikator berputar terus, jadi bukan pumpAndSettle;
      // 500 ms cukup untuk animasi masuk SnackBar.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(notice, findsOneWidget, reason: 'tampil selama putaran');

      release.complete();
      for (var i = 0; i < 5; i++) {
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(notice, findsOneWidget, reason: 'tidak disingkirkan pesan tombol');
      expect(done, findsNothing, reason: 'pesan tombol antre di belakang');

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(notice, findsNothing);
      expect(done, findsOneWidget);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );
}
