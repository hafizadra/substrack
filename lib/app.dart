import 'dart:async';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'routing/app_router.dart';
import 'ui/core/auto_sync_provider.dart';
import 'ui/core/daily_maintenance_provider.dart';
import 'ui/core/notification_permission_status_provider.dart';
import 'ui/core/themes/app_theme.dart';
import 'ui/core/today_provider.dart';

const appLocale = Locale('id', 'ID');

class SubscriptionTrackerApp extends ConsumerStatefulWidget {
  const SubscriptionTrackerApp({super.key});

  @override
  ConsumerState<SubscriptionTrackerApp> createState() =>
      _SubscriptionTrackerAppState();
}

class _SubscriptionTrackerAppState
    extends ConsumerState<SubscriptionTrackerApp> {
  late final AppLifecycleListener _lifecycle;

  /// ScaffoldMessenger milik [MaterialApp], supaya pemberitahuan
  /// sinkronisasi tampil di layar mana pun yang sedang terbuka (B.3.5).
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    // Menyalakan rutinitas harian saat aplikasi dimulai. Kegagalan seluruh
    // rutinitas (misalnya database tidak terbaca) hanya dicatat; layar yang
    // membaca data yang sama menampilkan error-nya sendiri.
    ref.listenManual(dailyMaintenanceProvider, (_, next) {
      if (next case AsyncError(:final error, :final stackTrace)) {
        log(
          'Rutinitas harian gagal',
          name: 'SubscriptionMaintenance',
          error: error,
          stackTrace: stackTrace,
        );
      }
    }, fireImmediately: true);
    // Pemicu sinkronisasi saat dibuka dan setelah masuk (tugas B.3.5).
    ref.read(autoSyncProvider);
    // "… dari perangkat lain" dan unggah pertama (SY-2), tanpa layar baru.
    // Tidak memanggil hideCurrentSnackBar: beberapa pemberitahuan tampil
    // bergantian.
    ref.listenManual(syncMessagesProvider, (_, next) {
      if (next case AsyncData(:final value)) {
        _messengerKey.currentState?.showSnackBar(
          SnackBar(content: Text(value.text)),
        );
      }
    });
    // Saat kembali dari latar belakang, hitung ulang "hari ini". Bila
    // tanggalnya berganti, rutinitas harian dan label sisa hari ikut
    // diperbarui (keterbatasan tengah malam, tugas 3.1). Izin notifikasi
    // juga dibaca ulang, misalnya setelah dinyalakan di pengaturan HP; bila
    // baru diizinkan, pengingat dijadwalkan ulang (tugas 6.4a). Sinkronisasi
    // berjalan setelah rutinitas harian, paling sering sekali per menit
    // (tugas B.3.5).
    _lifecycle = AppLifecycleListener(
      onResume: () {
        ref.invalidate(todayProvider);
        unawaited(
          ref.read(notificationPermissionStatusProvider.notifier).refresh(),
        );
        unawaited(ref.read(autoSyncProvider.notifier).resumed());
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'SubsTrack',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messengerKey,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      locale: appLocale,
      supportedLocales: const [appLocale],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
