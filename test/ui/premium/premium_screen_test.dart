import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';
import 'package:subscription_tracker/domain/models/premium_plan.dart';
import 'package:subscription_tracker/ui/auth/view_models/auth_session_view_model.dart';
import 'package:subscription_tracker/ui/premium/widgets/premium_demo_dialog.dart';
import 'package:subscription_tracker/ui/premium/widgets/premium_screen.dart';

import '../../fakes/fake_auth_repository.dart';
import '../../helpers/test_providers.dart';

// Tugas P.2 (requirements.md bagian 6): halaman Upgrade berisi keunggulan
// Premium, keterangan paket Gratis (hanya informasi, pilihan A), pilihan
// harga bulanan/tahunan, dan tombol "Upgrade" yang hanya membuka dialog.
// Android dan iOS. Ukuran huruf besar, kontras, dan area sentuh diuji lewat
// skenario "Premium" di text_scale_test dan accessibility_test.
void main() {
  const platforms = TargetPlatformVariant({
    TargetPlatform.android,
    TargetPlatform.iOS,
  });
  const session = AuthSession(
    accessToken: 'token-a',
    userId: 7,
    email: 'budi@mail.com',
  );
  const features = [
    'Sinkronisasi aktif di beberapa perangkat sekaligus',
    'Ekspor PDF/CSV',
    'Analisis per kategori',
  ];
  final upgrade = find.widgetWithText(FilledButton, 'Upgrade');

  Future<ProviderContainer> pumpPremium(WidgetTester tester) async {
    await tester.pumpWidget(
      testProviderScope(
        authRepository: FakeAuthRepository(storedSession: session),
        child: MaterialApp(
          theme: ThemeData(platform: defaultTargetPlatform),
          home: const PremiumScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(
      tester.element(find.byType(PremiumScreen)),
    );
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(finder.hitTestable(), 100);
    await tester.tap(finder.hitTestable());
    await tester.pumpAndSettle();
  }

  test('harga contoh dalam rupiah int sesuai requirements.md bagian 6', () {
    expect(PremiumPlan.monthly.priceIdr, 12900);
    expect(PremiumPlan.yearly.priceIdr, 99000);
    expect(premiumPriceText(PremiumPlan.monthly), 'Rp12.900 per bulan');
    expect(premiumPriceText(PremiumPlan.yearly), 'Rp99.000 per tahun');
  });

  testWidgets('isi: tiga keunggulan, keterangan paket Gratis, pilihan paket, '
      'bawaan Bulanan, tombol Upgrade; tanpa "Segera hadir"', (tester) async {
    await pumpPremium(tester);

    expect(find.text('SubsTrack Premium'), findsOneWidget);
    for (final feature in features) {
      expect(find.text(feature), findsOneWidget, reason: feature);
    }
    expect(find.textContaining('Paket Gratis tetap berisi'), findsOneWidget);
    expect(find.text('Bulanan'), findsOneWidget);
    expect(find.text('Tahunan'), findsOneWidget);
    expect(find.text('Rp12.900 per bulan'), findsOneWidget);
    expect(find.text('Rp99.000 per tahun'), findsNothing);
    expect(upgrade, findsOneWidget);
    expect(find.textContaining('Segera hadir'), findsNothing);
  }, variant: platforms);

  testWidgets('pilih Tahunan → Rp99.000 per tahun; kembali Bulanan → '
      'Rp12.900 per bulan', (tester) async {
    await pumpPremium(tester);

    await tapVisible(tester, find.text('Tahunan'));
    expect(find.text('Rp99.000 per tahun'), findsOneWidget);
    expect(find.text('Rp12.900 per bulan'), findsNothing);

    await tapVisible(tester, find.text('Bulanan'));
    expect(find.text('Rp12.900 per bulan'), findsOneWidget);
    expect(find.text('Rp99.000 per tahun'), findsNothing);
  }, variant: platforms);

  testWidgets('Upgrade → dialog demo; Mengerti → tetap di Premium, pilihan '
      'paket dan sesi tidak berubah', (tester) async {
    final container = await pumpPremium(tester);
    // Layar Premium tidak membaca sesi; didengarkan di sini supaya sesi
    // termuat dan bisa dibandingkan sebelum dan sesudah dialog.
    container.listen(authSessionProvider, (_, _) {});
    await tester.pumpAndSettle();
    expect(container.read(authSessionProvider).value, session);
    await tapVisible(tester, find.text('Tahunan'));

    await tapVisible(tester, upgrade);

    expect(find.text(PremiumDemoDialog.title), findsOneWidget);
    expect(find.byType(PremiumDemoDialog), findsOneWidget);

    await tester.tap(find.text('Mengerti'));
    await tester.pumpAndSettle();

    expect(find.text(PremiumDemoDialog.title), findsNothing);
    expect(find.byType(PremiumScreen), findsOneWidget);
    expect(find.text('Rp99.000 per tahun'), findsOneWidget);
    // Tidak mengubah status akun: sesi tetap sama persis.
    expect(container.read(authSessionProvider).value, session);
  }, variant: platforms);

  testWidgets('pembaca layar: Upgrade tombol, keunggulan terbaca, ikon '
      'tidak dibacakan', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      await pumpPremium(tester);

      final button = tester.getSemantics(upgrade).getSemanticsData();
      expect(button.label, 'Upgrade');
      expect(button.flagsCollection.isButton, isTrue);
      expect(button.hasAction(SemanticsAction.tap), isTrue);
      for (final feature in features) {
        expect(
          tester.getSemantics(find.text(feature)).getSemanticsData().label,
          feature,
        );
      }
      // Ikon keunggulan dibungkus ExcludeSemantics.
      for (final icon in [
        Icons.devices_outlined,
        Icons.file_download_outlined,
        Icons.pie_chart_outline,
      ]) {
        expect(
          find.ancestor(
            of: find.byIcon(icon),
            matching: find.byType(ExcludeSemantics),
          ),
          findsWidgets,
        );
      }
    } finally {
      semantics.dispose();
    }
  }, variant: platforms);
}
