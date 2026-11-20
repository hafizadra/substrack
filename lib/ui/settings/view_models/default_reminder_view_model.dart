import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../data/providers.dart';

part 'default_reminder_view_model.g.dart';

/// ViewModel pilihan "Pengingat bawaan" di layar Pengaturan (tugas 6.4b).
///
/// State: jarak pengingat bawaan untuk langganan baru; `null` = mati
/// (BR-04). Mengubahnya tidak menyentuh langganan yang sudah ada.
@riverpod
class DefaultReminderViewModel extends _$DefaultReminderViewModel {
  @override
  Future<int?> build() =>
      ref.read(settingsServiceProvider).defaultReminderDays();

  /// Menyimpan [days] sebagai bawaan baru. Pilihan langsung tampil; bila
  /// shared_preferences gagal menyimpan, pilihan lama dikembalikan dan
  /// hasilnya `false` supaya layar bisa menampilkan pesan.
  Future<bool> select(int? days) async {
    final previous = state;
    if (!previous.hasValue) return false;
    state = AsyncData(days);
    final result = await AsyncValue.guard(
      () => ref.read(settingsServiceProvider).setDefaultReminderDays(days),
    );
    if (result.hasError && ref.mounted) state = previous;
    return !result.hasError;
  }

  /// Membaca ulang pengingat bawaan setelah gagal dimuat.
  void retry() => ref.invalidateSelf();
}
