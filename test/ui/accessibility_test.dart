import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../helpers/app_scenarios.dart';

// NFR-04 (tugas 7.1): setiap layar, mode terang dan gelap, Android dan iOS:
// - area sentuh minimal 48 dp di kedua platform (androidTapTargetGuideline),
//   ditambah 44 dp standar Apple di iOS (iOSTapTargetGuideline);
// - setiap elemen yang bisa diketuk punya label untuk pembaca layar;
// - kontras teks minimal 4,5:1 (3:1 untuk teks besar).
void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  for (final brightness in Brightness.values) {
    final mode = brightness == Brightness.dark ? 'gelap' : 'terang';

    group('mode $mode', () {
      for (final scenario in appScenarios) {
        testWidgets(
          scenario.name,
          (tester) async {
            // meetsGuideline membaca semantics tree (yang dibaca pembaca
            // layar), jadi semantics dinyalakan selama test. Dimatikan di
            // finally: Flutter memeriksanya sebelum addTearDown dijalankan.
            final semantics = tester.ensureSemantics();
            try {
              setPhoneSize(tester);
              tester.platformDispatcher.platformBrightnessTestValue =
                  brightness;
              addTearDown(tester.platformDispatcher.clearAllTestValues);

              await pumpScenario(tester, scenario);

              await expectLater(
                tester,
                meetsGuideline(androidTapTargetGuideline),
              );
              await expectLater(
                tester,
                meetsGuideline(labeledTapTargetGuideline),
              );
              final isIOS = defaultTargetPlatform == TargetPlatform.iOS;
              if (isIOS) {
                await expectLater(
                  tester,
                  meetsGuideline(iOSTapTargetGuideline),
                );
              }
              // Dikecualikan: dialog iOS (CupertinoAlertDialog). Tombol
              // "Hapus" memakai merah sistem Apple (systemRed) di atas latar
              // dialog bawaan iOS; warnanya ditentukan iOS, bukan tema
              // aplikasi. Di test, latar blur-nya juga tidak digambar.
              if (!(isIOS && scenario.isDialog)) {
                await expectLater(
                  tester,
                  meetsGuideline(textContrastGuideline),
                );
              }
            } finally {
              semantics.dispose();
            }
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
