import 'dart:async';
import 'dart:developer';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../data/providers.dart';
import '../../../data/services/subscription_sync_service.dart';
import '../../auth/view_models/auth_session_view_model.dart';
import '../../auth/view_models/guarded_sign_in.dart';

part 'sign_out_view_model.g.dart';

/// Hasil [SignOutViewModel.signOut]; layar memilih tindakan lewat `switch`.
enum SignOutResult {
  /// Keluar sedang berjalan; panggilan kedua tidak melakukan apa pun.
  ignored,

  /// Data di HP dihapus dan sesi berakhir; router membawa ke layar Masuk.
  signedOut,

  /// Pengguna memilih Batal di dialog perubahan belum terkirim; tidak ada
  /// yang dihapus.
  cancelled,

  /// Server menjawab 401 selama putaran: pengguna sudah dikeluarkan oleh
  /// jalur sesi berakhir, dan data tetap di HP (SY-13).
  sessionExpired,

  /// Data atau sesi gagal dihapus; pengguna tetap masuk.
  failed,
}

/// Batas waktu putaran sinkronisasi sebelum Keluar (tugas B.3.6). Setelah
/// itu putaran ditahan; request yang sedang berjalan masih ditunggu (paling
/// lama `ApiClient.receiveTimeout`). Test meng-override provider ini.
@Riverpod(keepAlive: true)
Duration signOutSyncTimeout(Ref ref) => const Duration(seconds: 15);

/// Keluar atas kemauan sendiri (tugas B.3.6, S7 menggantikan K3, SY-11,
/// SY-12, architecture.md 7.4.6).
///
/// State `true` selama Keluar berjalan. `keepAlive`, karena layar Pengaturan
/// hilang (redirect ke Masuk) sebelum proses ini selesai.
@Riverpod(keepAlive: true)
class SignOutViewModel extends _$SignOutViewModel {
  @override
  bool build() => false;

  /// Urutan:
  /// 1. Debounce yang menunggu dibatalkan; satu putaran `syncAndPull`
  ///    dengan batas [signOutSyncTimeoutProvider].
  /// 2. Sinkronisasi ditahan (`pause`): putaran yang melewati batas berhenti
  ///    setelah request yang sedang berjalan, dan pemicu lain tidak
  ///    menjalankan putaran sampai proses ini selesai.
  /// 3. 401 selama putaran → berhenti tanpa menghapus (SY-13).
  /// 4. Masih ada perubahan belum terkirim (termasuk yang gagal
  ///    disinkronkan) → [confirmDiscard]; Batal → tidak ada yang dihapus.
  /// 5. `LocalAccountData.erase` (pengingat, langganan, status sinkron),
  ///    lalu sesi dihapus.
  /// 6. Tahanan dilepas. Token sudah kosong, jadi pemicu berikutnya tidak
  ///    menjalankan putaran setelah data dihapus.
  Future<SignOutResult> signOut({
    required ConfirmDiscard confirmDiscard,
  }) async {
    if (state) return SignOutResult.ignored;
    state = true;
    final sync = ref.read(subscriptionSyncServiceProvider);
    final trigger = ref.read(syncTriggerProvider);
    final accountData = ref.read(localAccountDataProvider);
    final session = ref.read(authSessionProvider.notifier);
    final timeout = ref.read(signOutSyncTimeoutProvider);
    try {
      trigger.cancelPending();
      SyncReport? report;
      final round = sync.syncAndPull().then<void>(
        (value) => report = value,
        // Keputusan berikutnya diambil dari jumlah yang belum terkirim di
        // database, bukan dari putaran ini.
        onError: (Object error, StackTrace stackTrace) => log(
          'Putaran sebelum Keluar gagal',
          name: 'SignOut',
          error: error,
          stackTrace: stackTrace,
        ),
      );
      await _within(round, timeout);
      await sync.pause();
      try {
        await round;
        if (report?.stoppedBy == SyncStop.sessionExpired ||
            ref.read(authSessionProvider).value == null) {
          return SignOutResult.sessionExpired;
        }
        final unsent = await accountData.unsentCount();
        if (unsent > 0 && !await confirmDiscard(unsent)) {
          return SignOutResult.cancelled;
        }
        await accountData.erase();
        return await session.signOut()
            ? SignOutResult.signedOut
            : SignOutResult.failed;
      } on Exception catch (error, stackTrace) {
        // Database, plugin notifikasi, atau shared_preferences. Urutan di
        // `LocalAccountData.erase` menjamin keadaan yang aman; pengguna
        // tetap masuk dan bisa mencoba lagi.
        log(
          'Keluar gagal',
          name: 'SignOut',
          error: error,
          stackTrace: stackTrace,
        );
        return SignOutResult.failed;
      } finally {
        sync.resume();
      }
    } finally {
      if (ref.mounted) state = false;
    }
  }

  /// Menunggu [future] paling lama [limit]. Timer dibatalkan begitu [future]
  /// selesai, supaya tidak ada timer yang tertinggal.
  static Future<void> _within(Future<void> future, Duration limit) {
    final done = Completer<void>();
    void finish() {
      if (!done.isCompleted) done.complete();
    }

    final timer = Timer(limit, finish);
    unawaited(future.whenComplete(finish));
    return done.future.whenComplete(timer.cancel);
  }
}
