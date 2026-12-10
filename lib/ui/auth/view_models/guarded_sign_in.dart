import 'dart:developer';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../data/providers.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/services/local_account_data.dart';
import '../../../data/services/subscription_sync_service.dart';
import '../../../domain/models/auth_failure.dart';
import '../../../domain/models/auth_session.dart';

/// Ditanyakan ke pengguna sebelum menghapus [unsent] perubahan yang belum
/// terkirim (dialog di layar). `true` = hapus, `false` = Batal.
typedef ConfirmDiscard = Future<bool> Function(int unsent);

/// Pemberitahuan di layar Masuk setelah Batal di dialog penjaga.
const switchCancelledMessage =
    'Masuk dibatalkan. Data akun sebelumnya tetap di HP ini.';

/// Penjaga ganti akun untuk layar Masuk dan Daftar (tugas B.3.6, SY-14,
/// architecture.md 7.4.6).
///
/// Urutan [signIn]:
/// 1. Sinkronisasi ditahan **sebelum** login, karena repository langsung
///    menyimpan token di HP. Tanpa ini, pemicu resume saat dialog terbuka
///    bisa mengunggah data akun sebelumnya ke akun baru.
/// 2. Login.
/// 3. Pemeriksaan `last_user_id`: akun yang sama atau belum ada pemilik →
///    lolos; akun lain → data dan status sinkron dihapus dulu, dengan
///    [ConfirmDiscard] bila ada perubahan yang belum terkirim.
/// 4. Akun dicatat sebagai pemilik, lalu tahanan dilepas. Pemanggil
///    kemudian memanggil `signedIn`, sehingga redirect dan putaran pertama
///    (`AutoSync`) baru berjalan setelah data bersih.
class GuardedSignIn {
  GuardedSignIn({
    required this._sync,
    required this._accountData,
    required this._repository,
  });

  /// Mengambil semua dependensi sekarang, sebelum `await` pertama di
  /// ViewModel (layar bisa ditutup selama request berjalan).
  factory GuardedSignIn.read(Ref ref) => GuardedSignIn(
    sync: ref.read(subscriptionSyncServiceProvider),
    accountData: ref.read(localAccountDataProvider),
    repository: ref.read(authRepositoryProvider),
  );

  final SubscriptionSyncService _sync;
  final LocalAccountData _accountData;
  final AuthRepository _repository;

  /// Menjalankan [login] di balik penjaga. Mengembalikan sesi yang boleh
  /// dicatat, atau `null` bila pengguna memilih Batal (sesi sudah dihapus
  /// dari HP; data akun sebelumnya utuh). Tanpa [confirmDiscard], perubahan
  /// yang belum terkirim tidak pernah dihapus (dianggap Batal).
  ///
  /// Melempar [AuthFailure] dari [login], atau [UnexpectedFailure] bila data
  /// gagal dihapus (sesi baru juga dihapus, jadi tetap belum masuk).
  Future<AuthSession?> signIn(
    Future<AuthSession> Function() login, {
    ConfirmDiscard? confirmDiscard,
  }) async {
    await _sync.pause();
    try {
      final session = await login();
      if (await _admit(session, confirmDiscard)) return session;
      await _discardSession();
      return null;
    } finally {
      _sync.resume();
    }
  }

  Future<bool> _admit(AuthSession session, ConfirmDiscard? confirm) async {
    switch (await _accountData.checkSignIn(session.userId)) {
      case SignInAllowed():
        break;
      case PreviousAccountData(:final unsent):
        if (unsent > 0 && !(await confirm?.call(unsent) ?? false)) {
          return false;
        }
        await _erase();
    }
    await _accountData.rememberOwner(session.userId);
    return true;
  }

  /// Data akun sebelumnya gagal dihapus: sesi baru juga dihapus, supaya
  /// tidak ada putaran yang mengunggah data itu ke akun baru.
  Future<void> _erase() async {
    try {
      await _accountData.erase();
    } on Exception catch (error, stackTrace) {
      log(
        'Data akun sebelumnya gagal dihapus; masuk dibatalkan',
        name: 'GuardedSignIn',
        error: error,
        stackTrace: stackTrace,
      );
      await _discardSession();
      throw const UnexpectedFailure();
    }
  }

  /// Menghapus sesi yang baru disimpan login. Kegagalannya hanya dicatat:
  /// sesi yang tertinggal ditolak saat dipulihkan, karena pemiliknya bukan
  /// `last_user_id` (`AuthSessionNotifier`).
  Future<void> _discardSession() async {
    try {
      await _repository.logout();
    } on AuthFailure catch (failure) {
      log('Sesi baru gagal dihapus: $failure', name: 'GuardedSignIn');
    }
  }
}
