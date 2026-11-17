import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../domain/date_only.dart';

part 'today_provider.g.dart';

/// Tanggal hari ini tanpa jam (lihat [dateOnly]), untuk menghitung sisa hari.
///
/// ViewModel membaca provider ini, bukan `DateTime.now()`, supaya test bisa
/// memakai tanggal tetap lewat `todayProvider.overrideWithValue(...)`.
///
/// Nilainya dihitung sekali selama provider hidup. `SubscriptionTrackerApp`
/// meng-invalidate provider ini saat aplikasi kembali dari latar belakang,
/// jadi tanggal baru terbaca setelah resume (tugas 5.3).
@riverpod
DateTime today(Ref ref) => dateOnly(DateTime.now());
