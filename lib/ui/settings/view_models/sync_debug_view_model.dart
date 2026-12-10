import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../data/providers.dart';
import '../../../data/services/subscription_sync_service.dart';

part 'sync_debug_view_model.g.dart';

/// Keadaan baris debug "Sinkronkan (debug)".
class SyncDebugState {
  const SyncDebugState({this.isSyncing = false, this.message});

  /// `true` selama putaran berjalan.
  final bool isSyncing;

  /// Ringkasan putaran terakhir; `null` bila belum pernah dijalankan.
  final String? message;
}

/// ViewModel tombol debug "Sinkronkan" (tugas B.3.3, B.3.4): menjalankan
/// satu putaran lengkap (push lalu pull) sebelum ada pemicu otomatis
/// (B.3.5). Hanya tampil di mode debug.
@riverpod
class SyncDebugViewModel extends _$SyncDebugViewModel {
  @override
  SyncDebugState build() => const SyncDebugState();

  /// Menjalankan [SubscriptionSyncService.syncAndPull] dan merangkum hasilnya,
  /// termasuk pemberitahuan "… dari perangkat lain" selama putaran itu.
  Future<void> sync() async {
    if (state.isSyncing) return;
    state = const SyncDebugState(isSyncing: true);
    final service = ref.read(subscriptionSyncServiceProvider);
    final notices = <SyncNotice>[];
    final subscription = service.notices.listen(notices.add);
    final SyncReport report;
    try {
      report = await service.syncAndPull();
    } finally {
      await subscription.cancel();
    }
    if (!ref.mounted) return;
    state = SyncDebugState(message: syncDebugMessage(report, notices));
  }
}

/// Teks hasil untuk baris debug.
///
/// "konflik" = 409 dengan isi beda yang diselesaikan dengan isi server
/// ([SyncReport.updatedElsewhere]); baris itu tidak dihitung "terkirim".
/// 409 dengan isi sama dihitung "terkirim" karena isi HP diterima server.
/// "ditarik"/"dihapus" (pull, B.3.4) hanya ditulis bila salah satunya
/// lebih dari 0.
String syncDebugMessage(SyncReport report, List<SyncNotice> notices) {
  final stop = switch (report.stoppedBy) {
    null => null,
    SyncStop.notSignedIn => 'Belum masuk, tidak ada yang dikirim.',
    SyncStop.unreachable || SyncStop.serverError =>
      'Server tidak dapat dihubungi. Periksa koneksi lalu coba lagi.',
    SyncStop.sessionExpired =>
      'Sesi berakhir. Perubahan yang belum terkirim tetap tersimpan.',
    SyncStop.unexpected => 'Jawaban server tidak terduga (lihat log).',
    SyncStop.paused => 'Sinkronisasi sedang ditahan (Keluar atau ganti akun).',
  };
  final pulled = report.pulled > 0 || report.removedByPull > 0
      ? ' · ditarik ${report.pulled} · dihapus ${report.removedByPull}'
      : '';
  return [
    'Terkirim ${report.pushed} · gagal ${report.failed} · '
        'konflik ${report.updatedElsewhere}$pulled',
    ?stop,
    for (final notice in notices) notice.message,
  ].join('\n');
}
