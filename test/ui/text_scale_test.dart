import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../helpers/app_scenarios.dart';
import '../helpers/test_fonts.dart';

// NFR-04 (tugas 7.1): teks tidak meluber saat ukuran huruf sistem dibesarkan
// menjadi 130% dan 200%. Overflow (garis kuning-hitam) dilaporkan Flutter
// sebagai error, jadi test gagal sendiri bila ada.
//
// Memakai Roboto asli, bukan Ahem: huruf kotak Ahem jauh lebih lebar dan
// melaporkan overflow yang tidak terjadi di HP (lihat test_fonts.dart).
void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
    await loadRealFonts();
  });

  // Layar setinggi 3000 dp supaya isi daftar yang panjang ikut dibangun dan
  // diperiksa; lebarnya tetap selebar HP. Huruf 200% juga diuji setinggi HP
  // asli (852 dp) supaya overflow ke bawah di bagian yang tidak bisa
  // di-scroll ikut tertangkap. Lebar 360 dp (HP Android kecil) dengan huruf
  // 130% adalah kriteria tugas 7.5 R3 untuk kartu total.
  final cases = [
    (scale: 1.3, widthDp: 393.0, heightDp: 3000.0),
    (scale: 1.3, widthDp: 360.0, heightDp: 3000.0),
    (scale: 2.0, widthDp: 393.0, heightDp: 3000.0),
    (scale: 2.0, widthDp: 393.0, heightDp: 852.0),
  ];

  for (final (:scale, :widthDp, :heightDp) in cases) {
    group('ukuran huruf ${(scale * 100).round()}%, lebar ${widthDp.round()} '
        'dp, tinggi ${heightDp.round()} dp', () {
      for (final scenario in appScenarios) {
        testWidgets(
          scenario.name,
          (tester) async {
            setPhoneSize(tester, widthDp: widthDp, heightDp: heightDp);
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(tester.platformDispatcher.clearAllTestValues);

            await pumpScenario(tester, scenario);

            expect(tester.takeException(), isNull);
          },
          variant: const TargetPlatformVariant({
            TargetPlatform.android,
            TargetPlatform.iOS,
          }),
        );
      }
    });
  }
}
