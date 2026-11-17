import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../domain/date_only.dart';

part 'today_provider.g.dart';

/// Tanggal hari ini tanpa jam (lihat [dateOnly]), untuk menghitung sisa hari.
///
/// ViewModel membaca provider ini, bukan `DateTime.now()`, supaya test bisa
/// memakai tanggal tetap lewat `todayProvider.overrideWithValue(...)`.
///
/// Nilainya dihitung sekali selama provider hidup, jadi tidak berganti sendiri
/// saat lewat tengah malam (lihat docs/progress.md, tugas 3.1).
@riverpod
DateTime today(Ref ref) => dateOnly(DateTime.now());
