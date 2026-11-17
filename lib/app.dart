import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'routing/app_router.dart';
import 'ui/core/daily_maintenance_provider.dart';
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
    // Saat kembali dari latar belakang, hitung ulang "hari ini". Bila
    // tanggalnya berganti, rutinitas harian dan label sisa hari ikut
    // diperbarui (keterbatasan tengah malam, tugas 3.1).
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.invalidate(todayProvider),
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
      title: 'Subscription Tracker',
      debugShowCheckedModeBanner: false,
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
