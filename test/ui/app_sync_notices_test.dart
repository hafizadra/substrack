import 'dart:async';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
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
// (SY-2, SY-6, SY-7).

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  late StreamController<SyncNotice> notices;
  late SyncTrigger trigger;
  late SyncReport nextReport;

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

    await tester.pumpWidget(
      testProviderScope(
        database: db,
        overrides: [
          syncTriggerProvider.overrideWith((ref) {
            trigger = SyncTrigger(
              syncAndPull: () async => nextReport,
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
}
