import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/ui/premium/widgets/premium_screen.dart';
import 'package:subscription_tracker/ui/settings/widgets/account_card.dart';
import 'package:subscription_tracker/ui/settings/widgets/premium_tile.dart';

import '../helpers/app_scenarios.dart';

// Temuan P.1.5, diperbaiki di tugas F.1: geser-balik dari tepi kiri di iOS.
// Dengan `builder:`, go_router 18 mencari `MaterialApp` dari package
// `material_ui` (bukan `flutter/material.dart` yang dipakai aplikasi), tidak
// menemukannya, lalu membungkus setiap rute dengan `NoTransitionPage`: tanpa
// animasi dan tanpa geser-balik. Sejak F.1 rute yang ditumpuk memakai
// `pageBuilder` → `MaterialPage` → `CupertinoPageTransitionsBuilder` bawaan
// tema untuk iOS, baik Profil (navigator tab Pengaturan) maupun detail
// langganan (navigator utama). Uji dengan jari di iPhone asli (P.1.H).
//
// Hanya iOS: Android tidak punya geser-balik di dalam aplikasi (kembali
// lewat tombol atau gestur sistem).
void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  final iosOnly = TargetPlatformVariant.only(TargetPlatform.iOS);

  AppScenario scenario(String name) =>
      appScenarios.singleWhere((s) => s.name == name);

  /// Frame demi frame, bukan pumpAndSettle: indikator loading di layar lain
  /// bisa berputar terus.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Geser ke kanan sejauh 60% lebar layar, mulai dari x = [startX].
  Future<void> swipeRight(WidgetTester tester, {required double startX}) async {
    final size = tester.view.physicalSize / tester.view.devicePixelRatio;
    await tester.timedDragFrom(
      Offset(startX, size.height / 2),
      Offset(size.width * 0.6, 0),
      const Duration(milliseconds: 300),
    );
    await settle(tester);
  }

  Future<void> openProfile(WidgetTester tester) async {
    setPhoneSize(tester);
    await pumpScenario(tester, scenario('Pengaturan'));
    await tester.tap(find.byKey(AccountCard.cardKey));
    await settle(tester);
    expect(find.text('Ubah password'), findsOneWidget);
  }

  final profile = find.text('Ubah password');
  final tabBar = find.byType(NavigationBar);

  testWidgets('Profil: geser dari tepi kiri → kembali ke Pengaturan, tab '
      'bawah tetap', (tester) async {
    await openProfile(tester);

    await swipeRight(tester, startX: 5);

    expect(profile, findsNothing);
    expect(find.byKey(AccountCard.cardKey), findsOneWidget);
    expect(tabBar, findsOneWidget);
  }, variant: iosOnly);

  testWidgets('layar Nama: geser dari tepi kiri → kembali ke Profil, bukan '
      'langsung ke Pengaturan', (tester) async {
    await openProfile(tester);
    await tester.tap(find.text('Nama'));
    await settle(tester);
    expect(find.text('Simpan'), findsOneWidget);

    await swipeRight(tester, startX: 5);

    expect(find.text('Simpan'), findsNothing);
    expect(profile, findsOneWidget);
  }, variant: iosOnly);

  // Tugas P.2: halaman Premium memakai `_page` seperti Profil (F.1).
  testWidgets('Premium: geser dari tepi kiri → kembali ke Pengaturan, tab '
      'bawah tetap', (tester) async {
    setPhoneSize(tester);
    await pumpScenario(tester, scenario('Pengaturan'));
    await tester.tap(find.byKey(PremiumTile.tileKey));
    await settle(tester);
    final premium = find.byType(PremiumScreen);
    expect(premium, findsOneWidget);

    await swipeRight(tester, startX: 5);

    expect(premium, findsNothing);
    expect(find.byKey(PremiumTile.tileKey), findsOneWidget);
    expect(tabBar, findsOneWidget);
  }, variant: iosOnly);

  // Pembanding: rute di navigator utama berperilaku sama.
  testWidgets('pembanding: detail langganan, geser dari tepi kiri → kembali '
      'ke daftar', (tester) async {
    setPhoneSize(tester);
    await pumpScenario(tester, scenario('Detail aktif'));
    final detail = find.byTooltip('Hapus');
    expect(detail, findsOneWidget);

    await swipeRight(tester, startX: 5);

    expect(detail, findsNothing);
    expect(tabBar, findsOneWidget);
  }, variant: iosOnly);

  // Pengaman: memastikan test di atas benar-benar menguji geser dari tepi,
  // bukan sembarang tarikan ke kanan.
  testWidgets('geser dari tengah layar tidak menutup Profil', (tester) async {
    await openProfile(tester);

    await swipeRight(tester, startX: 200);

    expect(profile, findsOneWidget);
  }, variant: iosOnly);
}
