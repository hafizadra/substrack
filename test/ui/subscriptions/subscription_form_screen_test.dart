import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';

import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/app.dart';
import 'package:subscription_tracker/data/database/app_database.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/repositories/local_subscription_repository.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';
import 'package:subscription_tracker/ui/core/daily_maintenance_provider.dart';
import 'package:subscription_tracker/ui/core/today_provider.dart';
import 'package:subscription_tracker/ui/core/widgets/state_views.dart';
import 'package:subscription_tracker/ui/dashboard/widgets/dashboard_totals_card.dart';
import 'package:subscription_tracker/ui/subscriptions/widgets/subscription_card.dart';
import 'package:subscription_tracker/ui/subscriptions/widgets/subscription_detail_screen.dart';
import 'package:subscription_tracker/ui/subscriptions/widgets/subscription_form_screen.dart';
import 'package:subscription_tracker/ui/subscriptions/widgets/trial_toggle_row.dart';
import 'package:subscription_tracker/data/services/notification_permission_service.dart';
import 'package:subscription_tracker/data/services/settings_service.dart';

import '../../fakes/fake_category_repository.dart';
import '../../fakes/fake_notification_service.dart';
import '../../fakes/fake_settings_service.dart';
import '../../fakes/fake_subscription_repository.dart';
import '../../helpers/test_providers.dart';

final _today = DateTime.utc(2026, 11, 17);

Finder _field(String label) => find.widgetWithText(TextFormField, label).first;

/// Isi kolom berlabel [label]. `find.text` tidak cukup untuk kolom biaya,
/// karena hint "54.990" ikut ada di pohon widget walaupun tidak terlihat.
String _textOf(WidgetTester tester, String label) => tester
    .widget<EditableText>(
      find.descendant(of: _field(label), matching: find.byType(EditableText)),
    )
    .controller
    .text;

/// Memilih [item] dari dropdown berlabel [label].
Future<void> _choose(WidgetTester tester, String label, String item) async {
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
  // Menu terbuka di atas form; item paling akhir adalah yang di menu.
  await tester.tap(find.text(item).last);
  await tester.pumpAndSettle();
}

/// Elemen pertama di daftar form.
Widget _firstFormChild(WidgetTester tester) {
  final list = tester.widget<ListView>(find.byType(ListView));
  return (list.childrenDelegate as SliverChildListDelegate).children.first;
}

/// Chip pilihan cepat tanggal berlabel [label] (tugas 7.5 R2).
Finder _chip(String label) => find.widgetWithText(ActionChip, label);

/// Membuka date picker dan menerima tanggal awalnya (hari ini).
Future<void> _pickToday(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.calendar_today_outlined));
  await tester.pumpAndSettle();
  await tester.tap(find.text('OKE'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  group('dengan repository palsu', () {
    late FakeSubscriptionRepository repo;
    late DateTime today;

    setUp(() {
      repo = FakeSubscriptionRepository();
      today = _today;
    });
    tearDown(() => repo.close());

    /// [id] `null` = form tambah, angka = form ubah.
    Future<void> pumpForm(
      WidgetTester tester, {
      int? id,
      TargetPlatform platform = TargetPlatform.android,
      Map<String, Object> sharedPreferences = const {},
      SettingsService? settings,
      bool settle = true,
    }) async {
      // Layar tinggi supaya tombol Simpan ikut terlihat tanpa scroll, juga
      // di form trial yang memuat baris trial dan chip tanggal (tugas 7.5).
      await tester.binding.setSurfaceSize(const Size(400, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        testProviderScope(
          sharedPreferences: sharedPreferences,
          overrides: [
            if (settings != null)
              settingsServiceProvider.overrideWithValue(settings),
            subscriptionRepositoryProvider.overrideWithValue(repo),
            categoryRepositoryProvider.overrideWithValue(
              FakeCategoryRepository(),
            ),
            // Membaca variabel `today`, supaya test bisa mengganti hari lalu
            // meng-invalidate provider seperti saat aplikasi di-resume.
            todayProvider.overrideWith((ref) => today),
          ],
          retry: (_, _) => null,
          child: MaterialApp(
            theme: ThemeData(platform: platform),
            locale: appLocale,
            supportedLocales: const [appLocale],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: SubscriptionFormScreen(id: id),
          ),
        ),
      );
      if (settle) await tester.pumpAndSettle();
    }

    // US-02 AC1: kolom wajib ditandai, data tidak disimpan.
    testWidgets('field kosong ditandai saat Simpan', (tester) async {
      await pumpForm(tester);

      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Nama wajib diisi'), findsOneWidget);
      expect(find.text('Biaya wajib diisi'), findsOneWidget);
      expect(find.text('Tanggal wajib dipilih'), findsOneWidget);
      expect(repo.added, isEmpty);
    });

    // Tugas 5.3: resume di hari berbeda meng-invalidate todayProvider.
    testWidgets('isian tidak hilang saat todayProvider berganti', (
      tester,
    ) async {
      await pumpForm(tester);
      await tester.enterText(_field('Nama langganan'), 'Spotify');
      await tester.enterText(_field('Biaya per siklus'), '54990');
      await _choose(tester, 'Bulanan', 'Tahunan');

      today = DateTime.utc(2026, 11, 18);
      ProviderScope.containerOf(
        tester.element(find.byType(SubscriptionFormScreen)),
      ).invalidate(todayProvider);
      await tester.pumpAndSettle();

      expect(_textOf(tester, 'Nama langganan'), 'Spotify');
      expect(_textOf(tester, 'Biaya per siklus'), '54.990');
      expect(find.text('Tahunan'), findsOneWidget);
    });

    // US-02 AC3, BR-08.
    testWidgets('biaya tidak valid ditolak', (tester) async {
      await pumpForm(tester);
      await tester.enterText(_field('Nama langganan'), 'Spotify');
      await tester.enterText(_field('Biaya per siklus'), '0');
      await _pickToday(tester);

      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Minimal Rp1'), findsOneWidget);
      expect(repo.added, isEmpty);
    });

    testWidgets('kolom biaya memakai prefix "Rp" dan keyboard angka', (
      tester,
    ) async {
      await pumpForm(tester);

      final field = tester.widget<TextField>(
        find.descendant(
          of: _field('Biaya per siklus'),
          matching: find.byType(TextField),
        ),
      );
      expect(field.decoration?.prefixText, 'Rp');
      expect(field.keyboardType, TextInputType.number);
    });

    // BR-08: titik ribuan dipasang saat mengetik dan lolos validasi.
    // Konversi "400.000" → 400000 diuji di currency_format_test (parseIdr).
    testWidgets('biaya diberi titik ribuan saat mengetik', (tester) async {
      await pumpForm(tester);
      await tester.enterText(_field('Biaya per siklus'), '400000');
      await tester.pump();
      expect(find.text('400.000'), findsOneWidget);

      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      // Hanya kolom lain yang ditandai; biaya sudah valid.
      expect(find.text('Nama wajib diisi'), findsOneWidget);
      expect(find.text('Biaya wajib diisi'), findsNothing);
      expect(find.text('Masukkan angka bulat, contoh 54.990'), findsNothing);
    });

    // BR-08: angka di luar jangkauan int tetap diberi pesan maksimal.
    testWidgets('biaya sangat panjang ditolak dengan pesan maksimal', (
      tester,
    ) async {
      await pumpForm(tester);
      await tester.enterText(_field('Biaya per siklus'), '9' * 25);

      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Maksimal Rp100.000.000'), findsOneWidget);
      expect(find.text('Masukkan angka bulat, contoh 54.990'), findsNothing);
    });

    // BR-13: teks bantuan menyebut batas akhir sesuai siklus (bulanan).
    testWidgets('kolom tanggal memakai label dan teks bantuan', (tester) async {
      await pumpForm(tester);

      expect(find.text('Ditagih berikutnya pada'), findsOneWidget);
      expect(
        find.text(
          'Paling lambat 17 Des 2026. Bisa dilihat di email tagihan '
          'atau menu langganan di aplikasi layanannya.',
        ),
        findsOneWidget,
      );
    });

    // BR-13: ganti siklus → tanggal di luar rentang dikosongkan.
    testWidgets('siklus diganti: tanggal di luar rentang diminta pilih ulang', (
      tester,
    ) async {
      await pumpForm(tester);
      await tester.tap(find.byIcon(Icons.calendar_today_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.text('30'));
      await tester.tap(find.text('OKE'));
      await tester.pumpAndSettle();
      expect(find.text('30 Nov 2026'), findsOneWidget);

      await _choose(tester, 'Bulanan', 'Mingguan');

      expect(find.text('30 Nov 2026'), findsNothing);
      expect(
        find.text(
          'Siklus diganti. Pilih ulang tanggal, paling lambat 24 Nov 2026.',
        ),
        findsOneWidget,
      );

      await _pickToday(tester);

      expect(find.text('17 Nov 2026'), findsOneWidget);
      expect(find.textContaining('Siklus diganti.'), findsNothing);
      // Teks bantuan tertutup pesan error, jadi baru terlihat sekarang.
      expect(find.textContaining('Paling lambat 24 Nov 2026.'), findsOneWidget);
    });

    testWidgets('tanggal terpilih tampil dan pesan wajib hilang', (
      tester,
    ) async {
      await pumpForm(tester);
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(find.text('Tanggal wajib dipilih'), findsOneWidget);

      await _pickToday(tester);

      expect(find.text('17 Nov 2026'), findsOneWidget);
      expect(find.text('Tanggal wajib dipilih'), findsNothing);
    });

    // BR-04: 7 hari tidak tersedia untuk mingguan; pilihan ikut menyesuaikan.
    testWidgets('pilihan pengingat mengikuti siklus', (tester) async {
      await pumpForm(tester);
      expect(find.text('3 hari sebelum'), findsOneWidget);

      await _choose(tester, '3 hari sebelum', '7 hari sebelum');
      await _choose(tester, 'Bulanan', 'Mingguan');

      expect(find.text('3 hari sebelum'), findsOneWidget);
      expect(find.text('7 hari sebelum'), findsNothing);
      expect(
        find.text('Siklus mingguan: paling lama 3 hari sebelum'),
        findsOneWidget,
      );

      await tester.tap(find.text('3 hari sebelum'));
      await tester.pumpAndSettle();
      expect(find.text('7 hari sebelum'), findsNothing);
      expect(find.text('1 hari sebelum'), findsOneWidget);
      expect(find.text('Mati'), findsOneWidget);
    });

    group('pengingat bawaan (tugas 6.4b)', () {
      // BR-04: bawaan 7 tidak sah untuk mingguan, jadi tampil 3 tanpa
      // pesan error, lalu kembali 7 karena pengguna belum memilih sendiri.
      testWidgets('bawaan 7: mingguan tampil 3, bulanan kembali 7', (
        tester,
      ) async {
        await pumpForm(
          tester,
          sharedPreferences: {SettingsService.defaultReminderDaysKey: 7},
        );
        expect(find.text('7 hari sebelum'), findsOneWidget);

        await _choose(tester, 'Bulanan', 'Mingguan');
        expect(find.text('3 hari sebelum'), findsOneWidget);
        expect(find.text('7 hari sebelum'), findsNothing);
        expect(
          find.text('Siklus mingguan: paling lama 3 hari sebelum'),
          findsOneWidget,
        );

        await _choose(tester, 'Mingguan', 'Bulanan');
        expect(find.text('7 hari sebelum'), findsOneWidget);
      });

      testWidgets('form belum tampil sampai bawaan selesai dibaca', (
        tester,
      ) async {
        final gate = Completer<void>();
        await pumpForm(
          tester,
          settings: FakeSettingsService(days: 1)..readGate = gate,
          settle: false,
        );
        // Loading berputar terus, jadi pumpAndSettle tidak bisa dipakai.
        await tester.pump();
        expect(find.byType(LoadingView), findsOneWidget);
        expect(find.text('Nama langganan'), findsNothing);

        gate.complete();
        await tester.pumpAndSettle();
        expect(find.byType(LoadingView), findsNothing);
        expect(find.text('1 hari sebelum'), findsOneWidget);
      });

      testWidgets('mode ubah memakai pengingat langganan itu', (tester) async {
        repo.stored.add(
          testSubscription(
            id: 5,
            nextPaymentDate: DateTime.utc(2026, 12, 20),
          ).copyWith(reminderDaysBefore: () => 1),
        );
        await pumpForm(
          tester,
          id: 5,
          sharedPreferences: {SettingsService.defaultReminderDaysKey: 7},
        );

        expect(find.text('1 hari sebelum'), findsOneWidget);
        expect(find.text('7 hari sebelum'), findsNothing);
      });
    });

    testWidgets('kategori: "Tanpa Kategori" dan kategori dari repository', (
      tester,
    ) async {
      await pumpForm(tester);
      expect(find.text('Tanpa Kategori'), findsOneWidget);

      await tester.tap(find.text('Tanpa Kategori'));
      await tester.pumpAndSettle();

      expect(find.text('Hiburan'), findsOneWidget);
      expect(find.text('Musik'), findsOneWidget);
    });

    testWidgets('pesan gagal bila repository gagal menyimpan', (tester) async {
      repo.addError = StateError('database rusak');
      await pumpForm(tester);
      await tester.enterText(_field('Nama langganan'), 'Spotify');
      await tester.enterText(_field('Biaya per siklus'), '54.990');
      await _pickToday(tester);

      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Gagal menyimpan. Coba lagi.'), findsOneWidget);
      expect(find.byType(SubscriptionFormScreen), findsOneWidget);
    });

    group('mode ubah (US-05 AC1)', () {
      testWidgets('judul "Ubah langganan" dan kolom terisi data lama', (
        tester,
      ) async {
        repo.stored.add(
          testSubscription(billingPeriod: BillingPeriod.yearly)
              .copyWith(categoryId: () => 2, reminderDaysBefore: () => 7),
        );
        await pumpForm(tester, id: 1);

        expect(find.text('Ubah langganan'), findsOneWidget);
        expect(_textOf(tester, 'Nama langganan'), 'Spotify');
        // Sudah bertitik walaupun formatter hanya jalan saat mengetik.
        expect(_textOf(tester, 'Biaya per siklus'), '54.990');
        expect(find.text('Tahunan'), findsOneWidget);
        expect(find.text('20 Nov 2026'), findsOneWidget);
        expect(find.text('Musik'), findsOneWidget);
        expect(find.text('7 hari sebelum'), findsOneWidget);
      });

      testWidgets('form tambah tetap berjudul "Tambah langganan"', (
        tester,
      ) async {
        await pumpForm(tester);

        expect(find.text('Tambah langganan'), findsOneWidget);
        expect(find.text('Ubah langganan'), findsNothing);
      });

      testWidgets(
        'teks yang diketik tidak tertimpa saat pilihan lain diganti',
        (tester) async {
          repo.stored.add(testSubscription());
          await pumpForm(tester, id: 1);

          await tester.enterText(_field('Biaya per siklus'), '60000');
          await _choose(tester, 'Bulanan', 'Mingguan');

          expect(_textOf(tester, 'Biaya per siklus'), '60.000');
        },
      );

      testWidgets('id tidak ada: pesan tidak ditemukan tanpa form', (
        tester,
      ) async {
        await pumpForm(tester, id: 99);

        expect(find.text('Langganan tidak ditemukan'), findsOneWidget);
        expect(find.text('Simpan'), findsNothing);
      });

      // US-06, tugas 5.2c: alamat langsung ke form ubah langganan tidak
      // aktif menampilkan pesan, bukan form.
      testWidgets('tidak aktif: pesan tidak bisa diubah tanpa form', (
        tester,
      ) async {
        repo.stored.add(testSubscription(status: SubscriptionStatus.cancelled));
        await pumpForm(tester, id: 1);

        expect(
          find.text('Langganan tidak aktif tidak bisa diubah'),
          findsOneWidget,
        );
        expect(find.text('Simpan'), findsNothing);
        expect(find.byType(TextFormField), findsNothing);
      });

      // BR-06: form ubah TRIAL (juga lewat deep link) berisi kolom trial
      // dengan toggle terkunci. Simpannya diuji di alur penuh di bawah.
      testWidgets('TRIAL: kolom trial terisi dan toggle terkunci', (
        tester,
      ) async {
        repo.stored.add(
          testSubscription(
            status: SubscriptionStatus.trial,
            nextPaymentDate: DateTime.utc(2026, 11, 24),
            trialStartDate: DateTime.utc(2026, 11, 10),
            trialEndDate: DateTime.utc(2026, 11, 24),
            priceAfterTrialIdr: 54990,
          ),
        );
        await pumpForm(tester, id: 1);

        expect(_textOf(tester, 'Harga setelah trial'), '54.990');
        expect(find.text('10 Nov 2026'), findsOneWidget);
        expect(find.text('24 Nov 2026'), findsOneWidget);
        expect(find.text('Ditagih berikutnya pada'), findsNothing);
        // Tugas 7.5 R1 (pilihan A): status tanpa sakelar mati.
        expect(find.byType(Switch), findsNothing);
        expect(
          find.text(
            'Masih dalam masa free trial. Tidak bisa diganti saat mengubah.',
          ),
          findsOneWidget,
        );
      });

      testWidgets('ACTIVE: baris "Langganan berbayar" tanpa sakelar', (
        tester,
      ) async {
        repo.stored.add(testSubscription());
        await pumpForm(tester, id: 1);

        expect(find.byType(Switch), findsNothing);
        expect(find.text('Langganan berbayar'), findsOneWidget);
        expect(
          find.text('Bukan free trial. Tidak bisa diganti saat mengubah.'),
          findsOneWidget,
        );
        expect(_firstFormChild(tester), isA<TrialToggleRow>());
      });

      testWidgets('pesan gagal bila update gagal', (tester) async {
        repo
          ..stored.add(testSubscription())
          ..updateError = StateError('database rusak');
        await pumpForm(tester, id: 1);

        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();

        expect(find.text('Gagal menyimpan. Coba lagi.'), findsOneWidget);
        expect(find.byType(SubscriptionFormScreen), findsOneWidget);
      });
    });

    group('free trial (US-12)', () {
      Future<void> turnOnTrial(WidgetTester tester) async {
        await tester.tap(find.text('Free trial'));
        await tester.pumpAndSettle();
      }

      testWidgets('toggle mengganti kolom biaya, tanggal, dan pengingat', (
        tester,
      ) async {
        await pumpForm(tester);
        expect(find.text('Ditagih berikutnya pada'), findsOneWidget);
        expect(find.text('Trial berakhir'), findsNothing);

        await turnOnTrial(tester);

        expect(_field('Harga setelah trial'), findsOneWidget);
        expect(find.text('Biaya per siklus'), findsNothing);
        expect(find.text('Trial mulai'), findsOneWidget);
        // BR-06: tanggal mulai bawaan hari ini.
        expect(find.text('17 Nov 2026'), findsOneWidget);
        expect(find.text('Trial berakhir'), findsOneWidget);
        expect(
          find.text(
            'Hari terakhir sebelum tertagih, paling lambat 17 Nov 2027.',
          ),
          findsOneWidget,
        );
        expect(find.text('Ditagih berikutnya pada'), findsNothing);
        // BR-06: pengingat trial dijelaskan, tidak dipilih.
        expect(find.text('3 hari sebelum'), findsNothing);
        expect(
          find.textContaining('Otomatis 2 hari sebelum dan pada hari terakhir'),
          findsOneWidget,
        );
        expect(
          find.textContaining('pengingat tagihan: 3 hari sebelum.'),
          findsOneWidget,
        );
      });

      testWidgets('tanggal berakhir wajib dipilih', (tester) async {
        await pumpForm(tester);
        await turnOnTrial(tester);
        await tester.enterText(_field('Nama langganan'), 'Netflix');
        await tester.enterText(_field('Harga setelah trial'), '54990');

        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();

        expect(find.text('Tanggal wajib dipilih'), findsOneWidget);
        expect(repo.added, isEmpty);
      });

      // US-12 AC5: dari mode ubah, tanggal lama memperlebar rentang.
      testWidgets('tanggal berakhir sebelum tanggal mulai ditolak', (
        tester,
      ) async {
        repo.stored.add(
          testSubscription(
            status: SubscriptionStatus.trial,
            trialStartDate: DateTime.utc(2026, 11, 10),
            trialEndDate: DateTime.utc(2026, 11, 5),
            priceAfterTrialIdr: 54990,
          ),
        );
        await pumpForm(tester, id: 1);

        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();

        expect(
          find.text('Tanggal berakhir tidak boleh sebelum tanggal mulai'),
          findsOneWidget,
        );
        expect(repo.updated, isEmpty);
      });

      // Tugas 7.5 R2: trial mulai 17 Nov 2026 + 14 hari.
      testWidgets('chip "14 hari" mengisi tanggal berakhir', (tester) async {
        await pumpForm(tester);
        await turnOnTrial(tester);
        expect(_chip('7 hari'), findsOneWidget);
        expect(_chip('30 hari'), findsOneWidget);

        await tester.tap(_chip('14 hari'));
        await tester.pumpAndSettle();

        expect(find.text('1 Des 2026'), findsOneWidget);
      });

      // BR-06: trial lama (mulai 1 Jan 2025) + 30 hari sudah lewat batas.
      testWidgets('trial mulai jauh di masa lalu: chip tidak muncul', (
        tester,
      ) async {
        repo.stored.add(
          testSubscription(
            status: SubscriptionStatus.trial,
            trialStartDate: DateTime.utc(2025, 1, 1),
            trialEndDate: DateTime.utc(2026, 11, 5),
            priceAfterTrialIdr: 54990,
          ),
        );
        await pumpForm(tester, id: 1);

        expect(find.byType(ActionChip), findsNothing);
      });
    });

    group('baris Free trial (tugas 7.5 R1)', () {
      testWidgets('elemen pertama form, di atas nama', (tester) async {
        await pumpForm(tester);

        expect(_firstFormChild(tester), isA<TrialToggleRow>());
        expect(
          tester.getTopLeft(find.text('Free trial')).dy,
          lessThan(tester.getTopLeft(_field('Nama langganan')).dy),
        );
        expect(
          find.text('Nyalakan bila layanan ini masih dalam masa free trial'),
          findsOneWidget,
        );
      });

      testWidgets('nama tidak hilang saat sakelar dinyalakan dan dimatikan', (
        tester,
      ) async {
        await pumpForm(tester);
        await tester.enterText(_field('Nama langganan'), 'Netflix');

        await tester.tap(find.text('Free trial'));
        await tester.pumpAndSettle();
        expect(_textOf(tester, 'Nama langganan'), 'Netflix');
        expect(find.text('Trial berakhir'), findsOneWidget);

        await tester.tap(find.text('Free trial'));
        await tester.pumpAndSettle();
        expect(_textOf(tester, 'Nama langganan'), 'Netflix');
        expect(find.text('Ditagih berikutnya pada'), findsOneWidget);
      });
    });

    group('chip tanggal tagihan (tugas 7.5 R2, BR-13)', () {
      testWidgets('"7 hari lagi" mengisi hari ini + 7', (tester) async {
        await pumpForm(tester);

        await tester.tap(_chip('7 hari lagi'));
        await tester.pumpAndSettle();

        expect(find.text('24 Nov 2026'), findsOneWidget);
      });

      testWidgets('"30 hari lagi" mengisi hari ini + 30', (tester) async {
        await pumpForm(tester);

        await tester.tap(_chip('30 hari lagi'));
        await tester.pumpAndSettle();

        expect(find.text('17 Des 2026'), findsOneWidget);
      });

      testWidgets('mingguan: "30 hari lagi" tidak muncul', (tester) async {
        await pumpForm(tester);
        await _choose(tester, 'Bulanan', 'Mingguan');

        expect(_chip('7 hari lagi'), findsOneWidget);
        expect(_chip('30 hari lagi'), findsNothing);
      });
    });

    testWidgets('iPhone memakai date picker Cupertino', (tester) async {
      await pumpForm(tester, platform: TargetPlatform.iOS);

      await tester.tap(find.byIcon(Icons.calendar_today_outlined));
      await tester.pumpAndSettle();
      expect(find.byType(CupertinoDatePicker), findsOneWidget);

      await tester.tap(find.text('Selesai'));
      await tester.pumpAndSettle();
      expect(find.byType(CupertinoDatePicker), findsNothing);
      expect(find.text('17 Nov 2026'), findsOneWidget);
    });
  });

  // US-02 AC2: setelah disimpan, kembali ke daftar dan langganan tampil.
  testWidgets('tambah dari daftar lalu kembali dengan langganan baru', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);
    final notifications = FakeNotificationService();
    await tester.pumpWidget(
      testProviderScope(
        notifications: notifications,
        // Izin lewat NotificationPermissionService asli (BR-07).
        permission: NotificationPermissionService(notifications),
        database: db,
        overrides: [todayProvider.overrideWithValue(_today)],
        child: const SubscriptionTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
    await _finishDailyMaintenance(tester);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Langganan'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tambah langganan'));
    await tester.pumpAndSettle();
    expect(find.byType(SubscriptionFormScreen), findsOneWidget);

    await tester.enterText(_field('Nama langganan'), 'Spotify');
    await tester.enterText(_field('Biaya per siklus'), '54.990');
    await _pickToday(tester);
    // Kategori dari seed database.
    await _choose(tester, 'Tanpa Kategori', 'Musik');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.byType(SubscriptionFormScreen), findsNothing);
    expect(find.byType(SubscriptionCard), findsOneWidget);
    expect(find.text('Spotify'), findsOneWidget);
    expect(find.text('Rp54.990 / bulan'), findsOneWidget);
  });

  // BR-08: "400.000" dari formatter tersimpan sebagai int 400000.
  testWidgets('biaya bertitik ribuan tersimpan sebagai angka dan tampil', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);
    final notifications = FakeNotificationService();
    await tester.pumpWidget(
      testProviderScope(
        notifications: notifications,
        // Izin lewat NotificationPermissionService asli (BR-07).
        permission: NotificationPermissionService(notifications),
        database: db,
        overrides: [todayProvider.overrideWithValue(_today)],
        child: const SubscriptionTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
    await _finishDailyMaintenance(tester);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Langganan'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tambah langganan'));
    await tester.pumpAndSettle();

    await tester.enterText(_field('Nama langganan'), 'Netflix');
    await tester.enterText(_field('Biaya per siklus'), '400000');
    await tester.pump();
    expect(find.text('400.000'), findsOneWidget);
    await _pickToday(tester);
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.byType(SubscriptionFormScreen), findsNothing);
    expect(find.text('Rp400.000 / bulan'), findsOneWidget);

    final rows = await tester.runAsync(() => db.select(db.subscriptions).get());
    // `null` (runAsync gagal) juga membuat test ini gagal.
    expect(rows?.map((row) => row.priceIdr), [400000]);
  });

  // US-05 AC1 dengan router asli dan database in-memory.
  testWidgets('alur penuh: detail → Ubah → simpan → detail berubah', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);
    await tester.runAsync(
      () => LocalSubscriptionRepository(db).add(
        Subscription(
          name: 'Spotify',
          priceIdr: 54990,
          billingPeriod: BillingPeriod.monthly,
          billingDay: 20,
          nextPaymentDate: DateTime.utc(2026, 11, 20),
          status: SubscriptionStatus.active,
          statusChangedAt: _today,
          createdAt: DateTime(2026, 11, 17),
          updatedAt: DateTime(2026, 11, 17),
        ),
      ),
    );
    final notifications = FakeNotificationService();
    await tester.pumpWidget(
      testProviderScope(
        notifications: notifications,
        // Izin lewat NotificationPermissionService asli (BR-07).
        permission: NotificationPermissionService(notifications),
        database: db,
        overrides: [todayProvider.overrideWithValue(_today)],
        child: const SubscriptionTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
    await _finishDailyMaintenance(tester);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Langganan'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SubscriptionCard));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ubah'));
    await tester.pumpAndSettle();

    expect(find.byType(SubscriptionFormScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Ubah langganan'), findsOneWidget);

    await tester.enterText(_field('Nama langganan'), 'Spotify Family');
    await tester.enterText(_field('Biaya per siklus'), '86990');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    // Kembali ke detail, yang langsung menampilkan data baru.
    expect(find.byType(SubscriptionFormScreen), findsNothing);
    expect(find.byType(SubscriptionDetailScreen), findsOneWidget);
    expect(find.text('Spotify Family'), findsOneWidget);
    expect(find.text('Rp86.990 / bulan'), findsOneWidget);

    final rows = await tester.runAsync(() => db.select(db.subscriptions).get());
    // `null` (runAsync gagal) juga membuat test ini gagal.
    expect(rows?.map((row) => (row.name, row.priceIdr, row.billingDay)), [
      ('Spotify Family', 86990, 20),
    ]);
  });

  // US-05 AC1, US-07 AC3 dengan router asli dan database in-memory: biaya
  // baru tampil di daftar dan di total dashboard tanpa menutup aplikasi.
  testWidgets('alur penuh: ubah biaya → daftar dan dashboard menampilkan '
      'biaya baru', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);
    await tester.runAsync(
      () => LocalSubscriptionRepository(db).add(
        Subscription(
          name: 'Netflix',
          priceIdr: 54990,
          billingPeriod: BillingPeriod.monthly,
          billingDay: 20,
          nextPaymentDate: DateTime.utc(2026, 11, 20),
          status: SubscriptionStatus.active,
          statusChangedAt: _today,
          createdAt: DateTime(2026, 11, 17),
          updatedAt: DateTime(2026, 11, 17),
        ),
      ),
    );
    final notifications = FakeNotificationService();
    await tester.pumpWidget(
      testProviderScope(
        notifications: notifications,
        // Izin lewat NotificationPermissionService asli (BR-07).
        permission: NotificationPermissionService(notifications),
        database: db,
        overrides: [todayProvider.overrideWithValue(_today)],
        child: const SubscriptionTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
    await _finishDailyMaintenance(tester);

    Finder inTotals(String text) => find.descendant(
      of: find.byType(DashboardTotalsCard),
      matching: find.text(text),
    );
    Future<void> openTab(String label) async {
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(label),
        ),
      );
      await tester.pumpAndSettle();
    }

    // BR-01: Rp54.990 × 12 = Rp659.880 per tahun, Rp54.990 per bulan.
    expect(inTotals('Rp54.990'), findsOneWidget);
    expect(inTotals('setara Rp659.880 per tahun'), findsOneWidget);

    await openTab('Langganan');
    await tester.tap(find.byType(SubscriptionCard));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ubah'));
    await tester.pumpAndSettle();
    await tester.enterText(_field('Biaya per siklus'), '65000');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    // Kembali dari detail ke daftar. Bukan pageBack(): tooltip tombol
    // kembali berbahasa Indonesia.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Rp65.000 / bulan'), findsOneWidget);
    expect(find.text('Rp54.990 / bulan'), findsNothing);

    // BR-01: Rp65.000 × 12 = Rp780.000 per tahun, Rp65.000 per bulan.
    await openTab('Dashboard');
    expect(inTotals('Rp65.000'), findsOneWidget);
    expect(inTotals('setara Rp780.000 per tahun'), findsOneWidget);
    expect(inTotals('Rp54.990'), findsNothing);
  });

  // US-12 AC1, BR-06 dengan router asli dan database in-memory: tambah
  // TRIAL dari daftar, lalu ubah lewat tombol Ubah di detail.
  testWidgets('alur trial: tambah → detail → Ubah → simpan', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);
    final notifications = FakeNotificationService();
    await tester.pumpWidget(
      testProviderScope(
        notifications: notifications,
        // Izin lewat NotificationPermissionService asli (BR-07).
        permission: NotificationPermissionService(notifications),
        database: db,
        overrides: [todayProvider.overrideWithValue(_today)],
        child: const SubscriptionTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
    await _finishDailyMaintenance(tester);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Langganan'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tambah langganan'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Free trial'));
    await tester.pumpAndSettle();
    await tester.enterText(_field('Nama langganan'), 'Netflix');
    await tester.enterText(_field('Harga setelah trial'), '54990');
    // Kolom kedua = tanggal berakhir; date picker terbuka di hari ini.
    await tester.tap(find.byIcon(Icons.event_outlined).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OKE'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.byType(SubscriptionFormScreen), findsNothing);
    expect(find.text('Rp54.990 / bulan setelah trial'), findsOneWidget);
    final added = await tester.runAsync(
      () => db.select(db.subscriptions).getSingle(),
    );
    expect(added?.status, SubscriptionStatus.trial);
    expect(added?.priceIdr, 54990);
    expect(added?.priceAfterTrialIdr, 54990);
    expect(added?.trialStartDate, '2026-11-17');
    expect(added?.trialEndDate, '2026-11-17');
    expect(added?.nextPaymentDate, '2026-11-17');

    await tester.tap(find.byType(SubscriptionCard));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ubah'));
    await tester.pumpAndSettle();
    await tester.enterText(_field('Harga setelah trial'), '60000');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.byType(SubscriptionFormScreen), findsNothing);
    expect(find.text('Rp60.000 / bulan setelah trial'), findsOneWidget);
    final updated = await tester.runAsync(
      () => db.select(db.subscriptions).getSingle(),
    );
    expect(updated?.status, SubscriptionStatus.trial);
    expect(updated?.priceIdr, 60000);
    expect(updated?.priceAfterTrialIdr, 60000);
  });
}

/// Menunggu rutinitas harian aplikasi selesai.
///
/// Sejak tugas 6.3 rutinitas memakai antrean jadwal yang sama dengan simpan,
/// jadi simpan menunggu rutinitas. Query Drift di `testWidgets` baru selesai
/// saat waktu sungguhan berjalan (`runAsync`), sehingga tanpa langkah ini
/// rutinitas bisa tertahan dan simpan ikut menunggu.
Future<void> _finishDailyMaintenance(WidgetTester tester) async {
  final container = ProviderScope.containerOf(
    tester.element(find.byType(SubscriptionTrackerApp)),
  );
  for (var i = 0; container.read(dailyMaintenanceProvider).isLoading; i++) {
    expect(i, lessThan(100), reason: 'rutinitas harian tidak selesai');
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1)),
    );
    await tester.pump();
  }
  expect(container.read(dailyMaintenanceProvider).hasValue, isTrue);
}
