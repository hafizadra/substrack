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
import 'package:subscription_tracker/domain/models/auth_failure.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';
import 'package:subscription_tracker/ui/core/widgets/adaptive_dialog_action.dart';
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

      await tester.scrollUntilVisible(
        find.text('Lihat notifikasi terjadwal'),
        100,
      );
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

    await tester.scrollUntilVisible(
      find.text('Lihat notifikasi terjadwal'),
      100,
    );
    await tester.tap(find.text('Lihat notifikasi terjadwal'));
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada notifikasi terjadwal'), findsOneWidget);
  });

  testWidgets('plugin gagal → pesan gagal, tanpa dialog', (tester) async {
    final notifications = FakeNotificationService()
      ..pendingError = StateError('plugin');
    await _pump(tester, notifications, showDebugTools: true);

    await tester.scrollUntilVisible(
      find.text('Lihat notifikasi terjadwal'),
      100,
    );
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
      // Tugas B.2.8: `GET /auth/me` saat start memang berjalan (helper sudah
      // masuk); yang diperiksa hanya cek server.
      expect(
        adapter.requests.where((r) => r.uri.path == '/actuator/health'),
        isEmpty,
      );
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

  // US-01, tugas B.2.7: bagian Akun (menggantikan baris debug "Layar Masuk
  // (sementara)" dari B.2.5, yang dihapus bersama fiturnya).
  group('bagian Akun (B.2.7)', () {
    const session = AuthSession(
      accessToken: 'token-rahasia',
      userId: 7,
      email: 'budi@mail.com',
    );

    Future<FakeAuthRepository> pumpAccount(
      WidgetTester tester, {
      AuthSession? stored = session,
      bool showDebugTools = false,
    }) async {
      final repository = FakeAuthRepository(storedSession: stored);
      await tester.pumpWidget(
        testProviderScope(
          authRepository: repository,
          child: MaterialApp(
            theme: ThemeData(platform: defaultTargetPlatform),
            home: SettingsScreen(showDebugTools: showDebugTools),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return repository;
    }

    Future<void> tapSignOut(WidgetTester tester) async {
      final tile = find.widgetWithText(ListTile, 'Keluar');
      await tester.scrollUntilVisible(tile, 100);
      await tester.tap(tile);
      await tester.pumpAndSettle();
    }

    testWidgets('menampilkan email dan Keluar, juga di luar mode debug; '
        'belum ada baris Profil', (tester) async {
      await pumpAccount(tester);

      await tester.scrollUntilVisible(find.text('budi@mail.com'), 100);
      expect(find.byKey(const Key('accountCard')), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Keluar'), findsOneWidget);
      expect(find.text('Profil'), findsNothing);
      expect(find.textContaining('Premium'), findsOneWidget);
      expect(find.text('Layar Masuk (sementara)'), findsNothing);
    });

    testWidgets('tidak ada baris debug login di mode debug', (tester) async {
      await pumpAccount(tester, showDebugTools: true);

      expect(find.text('Layar Masuk (sementara)'), findsNothing);
    });

    // B.3.7: baris "Sinkronkan (debug)" dihapus; sinkronisasi manual hanya
    // lewat "Sinkronkan sekarang" di bagian Akun.
    testWidgets('mode debug: "Sinkronkan sekarang" tepat sekali, tanpa baris '
        '"Sinkronkan (debug)"', (tester) async {
      await pumpAccount(tester, showDebugTools: true);

      await tester.scrollUntilVisible(find.text('Sinkronkan sekarang'), 100);
      expect(find.text('Sinkronkan sekarang'), findsOneWidget);

      // Gulir sampai ujung daftar supaya baris debug terakhir ikut dibangun.
      await tester.scrollUntilVisible(find.text('Cek server'), 100);
      await tester.drag(find.byType(ListView), const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(find.text('Cek server'), findsOneWidget);
      expect(find.text('Sinkronkan (debug)'), findsNothing);
      expect(find.textContaining('(debug)'), findsNothing);
    });

    testWidgets('belum masuk → kartu akun tidak tampil', (tester) async {
      await pumpAccount(tester, stored: null);

      expect(find.byKey(const Key('accountCard')), findsNothing);
      expect(find.widgetWithText(ListTile, 'Keluar'), findsNothing);
    });

    testWidgets(
      'Keluar → dialog konfirmasi; Batal → tetap masuk, sesi tidak dihapus',
      (tester) async {
        final repository = await pumpAccount(tester);

        await tapSignOut(tester);
        expect(find.text('Keluar dari akun?'), findsOneWidget);
        // B.3.6 (S7 menggantikan K3): teks dialog diganti.
        expect(
          find.text(
            'Data langganan akan dihapus dari HP ini. '
            'Data tetap tersimpan di akunmu.',
          ),
          findsOneWidget,
        );
        await tester.tap(find.text('Batal'));
        await tester.pumpAndSettle();

        expect(find.text('Keluar dari akun?'), findsNothing);
        expect(repository.logoutCount, 0);
        expect(repository.storedSession, session);
        expect(find.text('budi@mail.com'), findsOneWidget);
      },
      variant: TargetPlatformVariant(const {
        TargetPlatform.android,
        TargetPlatform.iOS,
      }),
    );

    testWidgets('konfirmasi Keluar → sesi di HP dihapus', (tester) async {
      final repository = await pumpAccount(tester);

      await tapSignOut(tester);
      await tester.tap(find.widgetWithText(AdaptiveDialogAction, 'Keluar'));
      await tester.pumpAndSettle();

      expect(repository.logoutCount, 1);
      expect(repository.storedSession, isNull);
      // Tanpa router, bagian Akun hilang karena sudah belum masuk.
      expect(find.text('budi@mail.com'), findsNothing);
    });

    testWidgets('sesi gagal dihapus → pesan, tetap masuk', (tester) async {
      final repository = await pumpAccount(tester);
      repository.logoutError = const UnexpectedFailure();

      await tapSignOut(tester);
      await tester.tap(find.widgetWithText(AdaptiveDialogAction, 'Keluar'));
      await tester.pumpAndSettle();

      expect(find.text('Gagal keluar. Coba lagi.'), findsOneWidget);
      expect(repository.storedSession, session);
      expect(find.text('budi@mail.com'), findsOneWidget);
    });
  });
}
