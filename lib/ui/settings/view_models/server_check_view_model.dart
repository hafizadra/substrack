import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../data/providers.dart';
import '../../../data/services/server_health_service.dart';

part 'server_check_view_model.g.dart';

/// Keadaan baris "Server" di alat debug Pengaturan.
class ServerCheckState {
  const ServerCheckState({
    required this.baseUrl,
    this.isChecking = false,
    this.result,
  });

  /// Alamat server yang tertanam di build ini.
  final String baseUrl;

  /// `true` selama pemeriksaan berjalan.
  final bool isChecking;

  /// Hasil pemeriksaan terakhir; `null` bila belum pernah dicek.
  final ServerHealth? result;

  ServerCheckState copyWith({bool? isChecking, ServerHealth? result}) =>
      ServerCheckState(
        baseUrl: baseUrl,
        isChecking: isChecking ?? this.isChecking,
        result: result ?? this.result,
      );
}

/// ViewModel tombol debug "Cek server" (tugas B.2.1). Gunanya saat demo
/// lewat hotspot: langsung terlihat apakah alamat yang tertanam masih benar.
@riverpod
class ServerCheckViewModel extends _$ServerCheckViewModel {
  @override
  ServerCheckState build() =>
      ServerCheckState(baseUrl: ref.watch(apiBaseUrlProvider));

  /// Memanggil `/actuator/health`. Tidak melempar error: kegagalan jaringan
  /// sudah diterjemahkan [ServerHealthService] menjadi [ServerHealth].
  Future<void> check() async {
    if (state.isChecking) return;
    state = state.copyWith(isChecking: true);
    final result = await ref.read(serverHealthServiceProvider).check();
    if (!ref.mounted) return;
    state = state.copyWith(isChecking: false, result: result);
  }
}
