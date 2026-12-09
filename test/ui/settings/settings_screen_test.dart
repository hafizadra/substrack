import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/api/api_client.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/ui/settings/widgets/settings_screen.dart';
import 'package:subscription_tracker/data/services/notification_permission_service.dart';
import 'package:subscription_tracker/data/services/settings_service.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';
import 'package:subscription_tracker/ui/core/widgets/state_views.dart';

import '../../fakes/fake_auth_repository.dart';
import '../../fakes/fake_http_adapter.dart';
import '../../fakes/fake_notification_service.dart';
import '../../fakes/fake_settings_service.dart';
import '../../helpers/test_providers.dart';

Future<void> _pump(
  WidgetTester tester,
  FakeNotificationService notifications, {
  required bool showDebugTools,
  Map<String, Object> sharedPreferences = const {},
}) async {
  await tester.pumpWidget(
    testProviderScope(
      notifications: notifications,
      sharedPreferences: sharedPreferences,
      // Izin lewat NotificationPermissionService asli (BR-07), yang membaca
      // penandanya dari shared_preferences (bawaan helper: kosong).
      permission: NotificationPermissionService(notifications),
      child: MaterialApp(home: SettingsScreen(showDebugTools: showDebugTools)),
    ),
  );
  // Pengingat bawaan dibaca asinkron dari shared_preferences.
  await tester.pumpAndSettle();
}

void main() {
  group('pengingat bawaan (tugas 6.4b)', () {
    // BR-04: pilihan 1, 3, 7, atau mati; bawaan 3.
    testWidgets(
      'tampil juga di luar mode debug; bawaan 3 hari terpilih',
      (tester) async {
        await _pump(tester, FakeNotificationService(), showDebugTools: false);

        expect(find.text('Pengingat bawaan'), findsOneWidget);
        for (final label in ['1 hari', '3 hari', '7 hari', 'Mati']) {
          expect(find.text(label), findsOneWidget);
        }
        // Android: SegmentedButton Material; iOS: segmen Cupertino.
        if (defaultTargetPlatform == TargetPlatform.iOS) {
          final control = tester.widget<CupertinoSlidingSegmentedControl<int>>(
            find.byType(CupertinoSlidingSegmentedControl<int>),
          );
          expect(control.groupValue, 3);
        } else {
          final button = tester.widget<SegmentedButton<int>>(
            find.byType(SegmentedButton<int>),
          );
          expect(button.selected, {3});
        }
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.iOS,
      }),
    );

    testWidgets(
      'memilih segmen menyimpan nilai bawaan; Mati disimpan sebagai 0',
      (tester) async {
        await _pump(tester, FakeNotificationService(), showDebugTools: false);
        final settings = ProviderScope.containerOf(
          tester.element(find.byType(SettingsScreen)),
        ).read(settingsServiceProvider);

        await tester.tap(find.text('7 hari'));
        await tester.pumpAndSettle();
        expect(await settings.defaultReminderDays(), 7);

        await tester.tap(find.text('Mati'));
        await tester.pumpAndSettle();
        expect(await settings.defaultReminderDays(), isNull);
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.iOS,
      }),
    );

    testWidgets('nilai tersimpan terpilih saat layar dibuka', (tester) async {
      await _pump(
        tester,
        FakeNotificationService(),
        showDebugTools: false,
        sharedPreferences: {SettingsService.defaultReminderDaysKey: 0},
      );

      final button = tester.widget<SegmentedButton<int>>(
        find.byType(SegmentedButton<int>),
      );
      // Segmen "Mati" bernilai 0 di widget.
      expect(button.selected, {0});
    });

    // Tugas 7.1: error memakai ErrorView bersama, dengan "Coba lagi".
    testWidgets('gagal dimuat → pesan error, lalu "Coba lagi" memuat ulang', (
      tester,
    ) async {
      final settings = FakeSettingsService(days: 7)
        ..readError = StateError('shared_preferences rusak');
      await tester.pumpWidget(
        testProviderScope(
          overrides: [settingsServiceProvider.overrideWithValue(settings)],
          // Matikan retry otomatis Riverpod agar error tidak meninggalkan timer.
          retry: (_, _) => null,
          child: const MaterialApp(home: SettingsScreen(showDebugTools: false)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ErrorView), findsOneWidget);
      expect(find.text('Gagal memuat pengingat bawaan'), findsOneWidget);

      settings.readError = null;
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();

      expect(find.byType(ErrorView), findsNothing);
      final button = tester.widget<SegmentedButton<int>>(
        find.byType(SegmentedButton<int>),
      );
      expect(button.selected, {7});
    });
  });

  testWidgets('tombol uji tidak tampil di luar mode debug', (tester) async {
    await _pump(tester, FakeNotificationService(), showDebugTools: false);

    expect(find.text('Kirim notifikasi uji'), findsNothing);
    expect(find.text('Lihat notifikasi terjadwal'), findsNothing);
  });

  testWidgets('ketuk tombol uji → dijadwalkan dan muncul pesan', (
    tester,
  ) async {
    final notifications = FakeNotificationService();
    await _pump(tester, notifications, showDebugTools: true);

    await tester.tap(find.text('Kirim notifikasi uji'));
    await tester.pumpAndSettle();

    expect(notifications.testDelays, hasLength(1));
    expect(
      find.text('Notifikasi uji dijadwalkan. Keluar dari aplikasi dan tunggu.'),
      findsOneWidget,
    );
  });

  testWidgets('BR-07: izin ditolak → pesan izin ditolak', (tester) async {
    final notifications = FakeNotificationService(permissionGranted: false);
    await _pump(tester, notifications, showDebugTools: true);

    await tester.tap(find.text('Kirim notifikasi uji'));
    await tester.pumpAndSettle();

    expect(
      find.text('Izin notifikasi ditolak. Aktifkan di Pengaturan HP.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'lihat notifikasi terjadwal → dialog berisi ID, judul, isi',
    (tester) async {
      final notifications = FakeNotificationService();
      await notifications.scheduleReminder(
        id: 10,
        date: DateTime.utc(2026, 12, 1),
        title: 'Tagihan Spotify 3 hari lagi',
        body: 'Rp54.990 akan ditagih pada 4 Des 2026.',
      );
      await _pump(tester, notifications, showDebugTools: true);

      await tester.tap(find.text('Lihat notifikasi terjadwal'));
      await tester.pumpAndSettle();

      expect(find.text('Notifikasi terjadwal (1)'), findsOneWidget);
      expect(find.text('ID 10 · Tagihan Spotify 3 hari lagi'), findsOneWidget);
      expect(
        find.text('Rp54.990 akan ditagih pada 4 Des 2026.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();
      expect(find.text('Notifikasi terjadwal (1)'), findsNothing);
      // Android: AlertDialog Material; iOS: CupertinoAlertDialog.
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('tidak ada jadwal → "Tidak ada notifikasi terjadwal"', (
    tester,
  ) async {
    await _pump(tester, FakeNotificationService(), showDebugTools: true);

    await tester.tap(find.text('Lihat notifikasi terjadwal'));
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada notifikasi terjadwal'), findsOneWidget);
  });

  testWidgets('plugin gagal → pesan gagal, tanpa dialog', (tester) async {
    final notifications = FakeNotificationService()
      ..pendingError = StateError('plugin');
    await _pump(tester, notifications, showDebugTools: true);

    await tester.tap(find.text('Lihat notifikasi terjadwal'));
    await tester.pumpAndSettle();

    expect(find.text('Gagal memuat notifikasi terjadwal.'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
  });

  // Tugas B.2.1: baris "Server … [Cek server]" di alat debug.
  group('cek server (B.2.1)', () {
    const baseUrl = 'http://server.test:8080';

    Future<FakeHttpAdapter> pumpWithServer(
      WidgetTester tester, {
      required bool showDebugTools,
    }) async {
      final adapter = FakeHttpAdapter(
        (_) => const FakeHttpResponse(200, {'status': 'UP'}),
      );
      await tester.pumpWidget(
        testProviderScope(
          overrides: [
            apiBaseUrlProvider.overrideWithValue(baseUrl),
            apiClientProvider.overrideWithValue(
              ApiClient(baseUrl, adapter: adapter),
            ),
          ],
          child: MaterialApp(
            home: SettingsScreen(showDebugTools: showDebugTools),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return adapter;
    }

    testWidgets('tidak tampil di luar mode debug', (tester) async {
      await pumpWithServer(tester, showDebugTools: false);

      expect(find.text('Server: $baseUrl'), findsNothing);
      expect(find.text('Cek server'), findsNothing);
    });

    testWidgets('menampilkan alamat; tanpa request sebelum diketuk', (
      tester,
    ) async {
      final adapter = await pumpWithServer(tester, showDebugTools: true);

      await tester.scrollUntilVisible(find.text('Cek server'), 100);
      expect(find.text('Server: $baseUrl'), findsOneWidget);
      expect(adapter.requests, isEmpty);
    });

    testWidgets('server menyala → "Server terhubung"', (tester) async {
      await pumpWithServer(tester, showDebugTools: true);

      await tester.scrollUntilVisible(find.text('Cek server'), 100);
      await tester.tap(find.text('Cek server'));
      await tester.pumpAndSettle();

      expect(find.text('Server terhubung'), findsOneWidget);
    });

    testWidgets('server mati → "Server tidak dapat dihubungi"', (tester) async {
      final adapter = await pumpWithServer(tester, showDebugTools: true);
      adapter.handler = (options) => throw DioException.connectionError(
        requestOptions: options,
        reason: 'Connection refused',
      );

      await tester.scrollUntilVisible(find.text('Cek server'), 100);
      await tester.tap(find.text('Cek server'));
      await tester.pumpAndSettle();

      expect(find.text('Server tidak dapat dihubungi'), findsOneWidget);
    });
  });

  // Tugas B.2.5: pintu masuk sementara ke layar Masuk sebelum redirect B.2.7.
  group('layar Masuk sementara (B.2.5)', () {
    Future<void> pumpWithSession(
      WidgetTester tester, {
      required bool showDebugTools,
      AuthSession? session,
    }) async {
      await tester.pumpWidget(
        testProviderScope(
          authRepository: FakeAuthRepository(storedSession: session),
          child: MaterialApp(
            home: SettingsScreen(showDebugTools: showDebugTools),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('tidak tampil di luar mode debug', (tester) async {
      await pumpWithSession(tester, showDebugTools: false);

      expect(find.text('Layar Masuk (sementara)'), findsNothing);
    });

    testWidgets('belum masuk → "Belum masuk"', (tester) async {
      await pumpWithSession(tester, showDebugTools: true);

      await tester.scrollUntilVisible(
        find.text('Layar Masuk (sementara)'),
        100,
      );
      expect(find.text('Belum masuk'), findsOneWidget);
    });

    testWidgets('sesi tersimpan → "Masuk sebagai <email>"', (tester) async {
      await pumpWithSession(
        tester,
        showDebugTools: true,
        session: const AuthSession(
          accessToken: 'token-rahasia',
          userId: 7,
          email: 'budi@mail.com',
        ),
      );

      await tester.scrollUntilVisible(
        find.text('Layar Masuk (sementara)'),
        100,
      );
      expect(find.text('Masuk sebagai budi@mail.com'), findsOneWidget);
    });
  });
}
