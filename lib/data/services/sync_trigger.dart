import 'dart:async';

import 'subscription_sync_service.dart';
import 'sync_prefs.dart';

/// Satu-satunya pintu aplikasi ke sinkronisasi (tugas B.3.5,
/// architecture.md 7.4.3). Semua pemicu berakhir di
/// `SubscriptionSyncService.syncAndPull`:
///
/// - [syncNow]: saat aplikasi dibuka, setelah masuk, dan tombol "Sinkronkan
///   sekarang". Membatalkan [requestSoon] yang masih menunggu.
/// - [requestSoon]: setelah simpan/ubah/hapus, ditunda [debounce]. Perubahan
///   beruntun memulai ulang hitungannya, jadi dikirim dalam satu putaran.
/// - [resumed]: kembali dari latar belakang, dilewati hanya bila putaran
///   **terakhir** (oleh pemicu mana pun) selesai tanpa berhenti kurang dari
///   [resumeInterval] yang lalu. Putaran yang berhenti (offline, 5xx)
///   menghapus catatan itu, jadi resume berikutnya selalu berjalan dan
///   perubahan yang belum terkirim tidak tertahan oleh batas ini. Setelah
///   putaran tuntas, perubahan baru sudah ditangani [requestSoon].
///
/// Belum masuk → tidak ada putaran. Pemicu yang datang saat putaran berjalan
/// tetap memanggil `syncAndPull`, yang bergabung dengan putaran itu dan
/// mengulanginya sekali (B.3.3); tidak ada yang menumpuk.
///
/// Setelah setiap putaran: waktu sinkron terakhir disimpan bila tuntas, dan
/// unggah pertama dicatat (SY-2). Pemberitahuan untuk pengguna keluar lewat
/// [messages].
class SyncTrigger {
  /// [automatic] `false` mematikan [requestSoon] dan [resumed] (helper test
  /// mematikannya secara bawaan); [syncNow] tetap berjalan. [clock] memberi
  /// waktu sekarang; test memakai jam palsu.
  SyncTrigger({
    required this._syncAndPull,
    required this._isSignedIn,
    required this._prefs,
    Stream<SyncNotice>? notices,
    Stream<void>? localChanges,
    this.automatic = true,
    DateTime Function()? clock,
    this.debounce = const Duration(seconds: 2),
    this.resumeInterval = const Duration(minutes: 1),
  }) : _clock = clock ?? DateTime.now {
    _noticeSubscription = notices?.listen(
      (notice) => _emit(SyncMessage(notice.message)),
    );
    if (automatic) {
      _changeSubscription = localChanges?.listen((_) => requestSoon());
    }
  }

  final bool automatic;

  /// Jeda setelah perubahan terakhir sebelum putaran dimulai.
  final Duration debounce;

  /// Jarak minimum antara putaran tuntas terakhir dan putaran karena resume.
  final Duration resumeInterval;

  final Future<SyncReport> Function() _syncAndPull;
  final Future<bool> Function() _isSignedIn;
  final SyncPrefs _prefs;
  final DateTime Function() _clock;

  StreamSubscription<SyncNotice>? _noticeSubscription;
  StreamSubscription<void>? _changeSubscription;
  final _messages = StreamController<SyncMessage>.broadcast();
  final _completions = StreamController<DateTime>.broadcast();

  Timer? _debounceTimer;
  DateTime? _lastCompletedAt;
  Future<SyncReport>? _recording;
  bool _disposed = false;

  /// Pemberitahuan untuk SnackBar di layar mana pun: "… dari perangkat
  /// lain" (B.3.3) dan unggah pertama (SY-2).
  Stream<SyncMessage> get messages => _messages.stream;

  /// Waktu setiap putaran yang selesai tanpa berhenti, untuk bagian Akun.
  Stream<DateTime> get completions => _completions.stream;

  /// `true` selama [requestSoon] masih menunggu [debounce].
  bool get hasPendingRequest => _debounceTimer?.isActive ?? false;

  /// Waktu sinkron terakhir yang tersimpan; `null` bila belum pernah.
  Future<DateTime?> lastSyncedAt() => _prefs.lastSyncedAt();

  /// Sinkron sekarang. `null` bila belum masuk (tidak ada request).
  Future<SyncReport?> syncNow() async {
    cancelPending();
    if (_disposed || !await _isSignedIn()) return null;
    return _run();
  }

  /// Sinkron [debounce] setelah perubahan terakhir.
  void requestSoon() {
    if (!automatic || _disposed) return;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(debounce, () {
      _debounceTimer = null;
      unawaited(syncNow());
    });
  }

  /// Aplikasi kembali dari latar belakang. `null` bila dilewati.
  Future<SyncReport?> resumed() async {
    if (!automatic || _disposed) return null;
    final last = _lastCompletedAt;
    if (last != null && _clock().difference(last) < resumeInterval) {
      return null;
    }
    return syncNow();
  }

  /// Membatalkan [requestSoon] yang masih menunggu, misalnya saat keluar.
  void cancelPending() {
    _debounceTimer?.cancel();
    _debounceTimer = null;
  }

  /// Membatalkan timer dan berhenti mendengarkan. Sinkron: penutupan stream
  /// tidak perlu ditunggu, karena tidak ada yang bergantung padanya.
  void dispose() {
    _disposed = true;
    cancelPending();
    unawaited(_noticeSubscription?.cancel());
    unawaited(_changeSubscription?.cancel());
    unawaited(_messages.close());
    unawaited(_completions.close());
  }

  Future<SyncReport> _run() async {
    final round = _syncAndPull();
    // Pemicu yang bergabung dengan putaran yang sama mendapat Future yang
    // sama; hasilnya hanya dicatat sekali, supaya jumlah unggahan tidak
    // terhitung ganda.
    if (identical(round, _recording)) return round;
    _recording = round;
    try {
      final report = await round;
      if (!_disposed) await _record(report);
      return report;
    } finally {
      if (identical(_recording, round)) _recording = null;
    }
  }

  Future<void> _record(SyncReport report) async {
    final completed = report.stoppedBy == null;
    if (completed) {
      final now = _clock();
      _lastCompletedAt = now;
      await _prefs.setLastSyncedAt(now);
      if (!_completions.isClosed) _completions.add(now);
    } else {
      // Masih ada yang mungkin belum terkirim: resume berikutnya tidak
      // dibatasi.
      _lastCompletedAt = null;
    }
    final firstUpload = await _prefs.recordUploads(
      report.uploaded,
      completed: completed,
    );
    if (firstUpload != null) {
      _emit(
        SyncMessage('$firstUpload langganan di HP ini disimpan ke akunmu.'),
      );
    }
  }

  void _emit(SyncMessage message) {
    if (!_messages.isClosed) _messages.add(message);
  }
}

/// Satu pemberitahuan sinkronisasi untuk pengguna.
///
/// Sengaja tanpa `==` dan tanpa konstruktor `const`: dua pemberitahuan
/// dengan teks sama tetap dua objek berbeda, jadi Riverpod tidak
/// menganggapnya "tidak berubah" dan keduanya tampil.
class SyncMessage {
  SyncMessage(this.text);

  final String text;

  @override
  String toString() => 'SyncMessage($text)';
}
