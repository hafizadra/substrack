import 'dart:async';

import 'package:intl/intl.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../data/providers.dart';
import '../../../data/repositories/sync_status_store.dart';
import '../../../data/services/subscription_sync_service.dart';
import '../../../domain/date_only.dart';
import '../../../domain/models/auth_failure.dart';
import '../../core/today_provider.dart';

part 'sync_status_view_model.g.dart';

/// Isi baris "Sinkronkan sekarang" di bagian Akun (tugas B.3.5, SY-8,
/// SY-10).
class SyncStatus {
  const SyncStatus({
    required this.counts,
    required this.lastSyncedAt,
    required this.today,
  });

  final SyncCounts counts;

  /// Waktu lokal putaran tuntas terakhir; `null` bila belum pernah.
  final DateTime? lastSyncedAt;

  /// Tanggal hari ini tanpa jam, untuk "hari ini" dan "kemarin".
  final DateTime today;

  String get lastSyncedText => lastSyncedLabel(lastSyncedAt, today: today);

  /// `null` bila tidak ada perubahan yang belum terkirim.
  String? get pendingText =>
      counts.pending > 0 ? '${counts.pending} perubahan belum terkirim' : null;

  /// `null` bila tidak ada langganan yang ditolak server.
  String? get failedText => counts.failed > 0
      ? '${counts.failed} langganan gagal disinkronkan'
      : null;
}

/// Status sinkron untuk bagian Akun: jumlah belum terkirim dan gagal (terus
/// dipantau dari database) dan waktu sinkron terakhir (dari shared_preferences,
/// lalu dari setiap putaran tuntas).
///
/// `StreamNotifier`, karena isinya terus berubah selama layar terbuka.
@riverpod
class SyncStatusViewModel extends _$SyncStatusViewModel {
  @override
  Stream<SyncStatus> build() {
    final store = ref.watch(syncStatusStoreProvider);
    final trigger = ref.watch(syncTriggerProvider);
    final today = ref.watch(todayProvider);
    final controller = StreamController<SyncStatus>();

    SyncCounts? counts;
    DateTime? lastSyncedAt;
    var lastSyncedLoaded = false;
    void emit() {
      final current = counts;
      if (current == null || !lastSyncedLoaded || controller.isClosed) return;
      controller.add(
        SyncStatus(counts: current, lastSyncedAt: lastSyncedAt, today: today),
      );
    }

    final countsSubscription = store.watchSyncCounts().listen((value) {
      counts = value;
      emit();
    }, onError: controller.addError);
    final completionsSubscription = trigger.completions.listen((at) {
      lastSyncedAt = at;
      lastSyncedLoaded = true;
      emit();
    });
    unawaited(
      trigger.lastSyncedAt().then((stored) {
        // Putaran yang selesai selama pembacaan ini lebih baru.
        if (lastSyncedLoaded) return;
        lastSyncedAt = stored;
        lastSyncedLoaded = true;
        emit();
      }, onError: controller.addError),
    );
    ref.onDispose(() async {
      await countsSubscription.cancel();
      await completionsSubscription.cancel();
      await controller.close();
    });
    return controller.stream;
  }
}

/// Keadaan tombol "Sinkronkan sekarang".
class SyncNowState {
  const SyncNowState({this.isSyncing = false, this.message});

  /// `true` selama putaran dari tombol ini berjalan.
  final bool isSyncing;

  /// Hasil untuk SnackBar; `null` bila tidak ada yang perlu ditampilkan.
  final String? message;
}

/// ViewModel tombol "Sinkronkan sekarang" (SY-10). `Notifier` biasa: tidak
/// memuat data saat dibuka, proses kirim dicatat di [SyncNowState.isSyncing].
@riverpod
class SyncNowViewModel extends _$SyncNowViewModel {
  @override
  SyncNowState build() => const SyncNowState();

  Future<void> sync() async {
    if (state.isSyncing) return;
    state = const SyncNowState(isSyncing: true);
    final report = await ref.read(syncTriggerProvider).syncNow();
    if (!ref.mounted) return;
    state = SyncNowState(message: syncNowMessage(report));
  }
}

/// Pesan tombol manual. Sinkron otomatis yang gagal tidak memakai pesan
/// ini (SY-10). 401 ditangani router dan pemberitahuan sesi (B.2.8), jadi
/// tanpa pesan di sini. Putaran yang ditahan (B.3.6) hanya terjadi selama
/// Keluar atau penjaga ganti akun, saat tombol tidak bisa diketuk.
String? syncNowMessage(SyncReport? report) {
  if (report == null) return null;
  return switch (report.stoppedBy) {
    null => 'Sinkronisasi selesai.',
    SyncStop.unreachable ||
    SyncStop.serverError => const ServerUnreachable().message,
    SyncStop.unexpected => 'Sinkronisasi gagal. Coba lagi nanti.',
    SyncStop.sessionExpired || SyncStop.notSignedIn || SyncStop.paused => null,
  };
}

/// "Terakhir disinkronkan hari ini, 14.05", "… kemarin, 14.05",
/// "… 8 Des, 14.05", "… 8 Des 2025, 14.05", atau "Belum pernah
/// disinkronkan". [at] waktu lokal; [today] tanggal tanpa jam.
String lastSyncedLabel(DateTime? at, {required DateTime today}) {
  if (at == null) return 'Belum pernah disinkronkan';
  final time = DateFormat('HH.mm', 'id_ID').format(at);
  final day = dateOnly(at);
  final daysAgo = today.difference(day).inDays;
  final date = switch (daysAgo) {
    0 => 'hari ini',
    1 => 'kemarin',
    _ when at.year == today.year => DateFormat('d MMM', 'id_ID').format(at),
    _ => DateFormat('d MMM y', 'id_ID').format(at),
  };
  return 'Terakhir disinkronkan $date, $time';
}
