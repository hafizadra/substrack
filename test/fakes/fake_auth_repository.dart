import 'dart:async';

import 'package:subscription_tracker/data/repositories/auth_repository.dart';
import 'package:subscription_tracker/domain/models/auth_failure.dart';
import 'package:subscription_tracker/domain/models/auth_session.dart';

/// [AuthRepository] palsu untuk test ViewModel dan widget (tugas B.2.5).
///
/// Diberikan lewat parameter `authRepository` di helper test. Tanpa parameter
/// itu, helper tetap memakai `RemoteAuthRepository` dengan penyimpanan palsu
/// kosong dan jaringan palsu yang selalu mati.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    this.storedSession,
    this.loginResult,
    this.loginError,
    this.registerError,
  });

  /// Sesi di "HP"; dikembalikan [restoreSession], diisi [login] yang
  /// berhasil, dan dihapus [logout].
  AuthSession? storedSession;

  /// Sesi yang dikembalikan [login] bila [loginError] kosong.
  AuthSession? loginResult;

  /// Bila diisi, [login] melempar kegagalan ini.
  AuthFailure? loginError;

  /// Bila diisi, [login] menunggu completer ini selesai, supaya keadaan
  /// "sedang mengirim" bisa diperiksa.
  Completer<void>? loginGate;

  /// Bila diisi, [register] melempar kegagalan ini. Tanpa itu [register]
  /// berhasil tanpa mengubah apa pun (tugas B.2.6).
  AuthFailure? registerError;

  /// Bila diisi, [register] menunggu completer ini selesai.
  Completer<void>? registerGate;

  /// Bila diisi, [restoreSession] menunggu completer ini selesai.
  Completer<void>? restoreGate;

  /// Email dan password setiap panggilan [login], persis seperti diterima.
  final List<({String email, String password})> loginCalls = [];

  /// Email dan password setiap panggilan [register], persis seperti diterima.
  final List<({String email, String password})> registerCalls = [];

  @override
  Future<void> register({
    required String email,
    required String password,
  }) async {
    registerCalls.add((email: email, password: password));
    if (registerGate case final gate?) await gate.future;
    if (registerError case final error?) throw error;
  }

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    loginCalls.add((email: email, password: password));
    if (loginGate case final gate?) await gate.future;
    if (loginError case final error?) throw error;
    final session = loginResult;
    if (session == null) {
      throw StateError('FakeAuthRepository: loginResult belum diisi');
    }
    storedSession = session;
    return session;
  }

  @override
  Future<AuthSession?> restoreSession() async {
    if (restoreGate case final gate?) await gate.future;
    return storedSession;
  }

  /// Bila diisi, [logout] melempar kegagalan ini tanpa menghapus
  /// [storedSession] (tugas B.2.7).
  AuthFailure? logoutError;

  /// Jumlah panggilan [logout].
  int logoutCount = 0;

  @override
  Future<void> logout() async {
    logoutCount++;
    if (logoutGate case final gate?) await gate.future;
    if (logoutError case final error?) throw error;
    storedSession = null;
  }

  /// Sesi yang dikembalikan [fetchProfile]; bawaan: sesi yang diperiksa,
  /// tanpa perubahan (tugas B.2.8).
  AuthSession? profileResult;

  /// Bila diisi, [fetchProfile] melempar kegagalan ini.
  AuthFailure? profileError;

  /// Bila diisi, [fetchProfile] menunggu completer ini selesai.
  Completer<void>? profileGate;

  /// Sesi yang diperiksa setiap panggilan [fetchProfile].
  final List<AuthSession> profileCalls = [];

  /// Bila diisi, [logout] menunggu completer ini selesai (tugas B.2.8).
  Completer<void>? logoutGate;

  @override
  Future<AuthSession> fetchProfile(AuthSession session) async {
    profileCalls.add(session);
    if (profileGate case final gate?) await gate.future;
    if (profileError case final error?) throw error;
    return profileResult ?? session;
  }

  // Tugas P.1.3: tiga method profil (US-17). Bila berhasil, [storedSession]
  // diganti dengan hasilnya, seperti repository sungguhan.

  /// Sesi yang dikembalikan [updateDisplayName]; bawaan: [storedSession]
  /// dengan nama yang diminta.
  AuthSession? updateDisplayNameResult;
  AuthFailure? updateDisplayNameError;
  Completer<void>? updateDisplayNameGate;
  final List<String?> updateDisplayNameCalls = [];

  @override
  Future<AuthSession> updateDisplayName(String? displayName) async {
    updateDisplayNameCalls.add(displayName);
    if (updateDisplayNameGate case final gate?) await gate.future;
    if (updateDisplayNameError case final error?) throw error;
    return _stored(
      updateDisplayNameResult ??
          _requireStored().copyWith(displayName: () => displayName),
    );
  }

  /// Sesi yang dikembalikan [changeEmail]; bawaan: [storedSession] dengan
  /// email yang diminta (di-trim dan huruf kecil, seperti server).
  AuthSession? changeEmailResult;
  AuthFailure? changeEmailError;
  Completer<void>? changeEmailGate;
  final List<({String email, String currentPassword})> changeEmailCalls = [];

  @override
  Future<AuthSession> changeEmail({
    required String email,
    required String currentPassword,
  }) async {
    changeEmailCalls.add((email: email, currentPassword: currentPassword));
    if (changeEmailGate case final gate?) await gate.future;
    if (changeEmailError case final error?) throw error;
    return _stored(
      changeEmailResult ??
          _requireStored().copyWith(email: email.trim().toLowerCase()),
    );
  }

  /// Sesi yang dikembalikan [changePassword]; wajib diisi bila
  /// [changePasswordError] kosong (token baru ditentukan test).
  AuthSession? changePasswordResult;
  AuthFailure? changePasswordError;
  Completer<void>? changePasswordGate;
  final List<({String currentPassword, String newPassword})>
  changePasswordCalls = [];

  @override
  Future<AuthSession> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    changePasswordCalls.add((
      currentPassword: currentPassword,
      newPassword: newPassword,
    ));
    if (changePasswordGate case final gate?) await gate.future;
    if (changePasswordError case final error?) throw error;
    final session = changePasswordResult;
    if (session == null) {
      throw StateError('FakeAuthRepository: changePasswordResult belum diisi');
    }
    return _stored(session);
  }

  AuthSession _requireStored() =>
      storedSession ??
      (throw StateError('FakeAuthRepository: storedSession kosong'));

  AuthSession _stored(AuthSession session) => storedSession = session;
}
