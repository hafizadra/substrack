import 'dart:async';
import 'dart:developer';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/providers.dart';
import '../../data/services/sync_trigger.dart';
import '../auth/view_models/auth_session_view_model.dart';
import 'daily_maintenance_provider.dart';

part 'auto_sync_provider.g.dart';

/// Pemicu sinkronisasi yang bergantung pada sesi dan siklus hidup aplikasi
/// (tugas B.3.5, architecture.md 7.4.3). Dinyalakan oleh
/// `SubscriptionTrackerApp`; tidak melakukan apa pun bila
/// [syncTriggersEnabledProvider] `false`.
///
/// - **Saat dibuka** (sesi dipulihkan dari HP) dan **setelah masuk atau
///   daftar**: keduanya terlihat sebagai sesi yang berganti dari kosong
///   menjadi ada. Rutinitas harian ditunggu dulu, supaya hasilnya ikut
///   terkirim.
/// - **Keluar** (tombol atau 401): sinkronisasi yang masih menunggu
///   debounce dibatalkan.
/// - **Kembali dari latar belakang**: [resumed].
@Riverpod(keepAlive: true)
class AutoSync extends _$AutoSync {
  @override
  void build() {
    if (!ref.watch(syncTriggersEnabledProvider)) return;
    final trigger = ref.watch(syncTriggerProvider);
    ref.listen(authSessionProvider, (previous, next) {
      final wasSignedIn = previous?.value != null;
      final isSignedIn = next.value != null;
      if (!wasSignedIn && isSignedIn) {
        unawaited(_syncAfterMaintenance(trigger.syncNow));
      } else if (wasSignedIn && !isSignedIn) {
        trigger.cancelPending();
      }
    }, fireImmediately: true);
  }

  /// Dipanggil saat aplikasi kembali dari latar belakang, **setelah**
  /// `todayProvider` di-invalidate: bila tanggal berganti, rutinitas harian
  /// berjalan dulu. Batas sekali per menit ada di [SyncTrigger.resumed].
  Future<void> resumed() async {
    if (!ref.read(syncTriggersEnabledProvider)) return;
    await _syncAfterMaintenance(ref.read(syncTriggerProvider).resumed);
  }

  Future<void> _syncAfterMaintenance(
    Future<Object?> Function() startSync,
  ) async {
    await _maintenanceFinished();
    if (!ref.mounted) return;
    await startSync();
  }

  /// Menunggu rutinitas harian selesai, berhasil atau gagal. Kegagalannya
  /// sudah dicatat `SubscriptionTrackerApp`; sinkronisasi tetap berjalan,
  /// karena data di database tidak berubah oleh rutinitas yang gagal.
  Future<void> _maintenanceFinished() => ref
      .read(dailyMaintenanceProvider.future)
      .then<void>(
        (_) {},
        onError: (Object error) => log(
          'Rutinitas harian gagal; sinkronisasi tetap dijalankan',
          name: 'AutoSync',
          error: error,
        ),
      );
}

/// Pemberitahuan sinkronisasi untuk SnackBar global di `SubscriptionTrackerApp`
/// (tugas B.3.5): "… dari perangkat lain" dan unggah pertama (SY-2).
@Riverpod(keepAlive: true)
Stream<SyncMessage> syncMessages(Ref ref) =>
    ref.watch(syncTriggerProvider).messages;
