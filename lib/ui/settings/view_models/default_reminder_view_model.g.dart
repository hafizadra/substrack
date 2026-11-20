// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'default_reminder_view_model.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// ViewModel pilihan "Pengingat bawaan" di layar Pengaturan (tugas 6.4b).
///
/// State: jarak pengingat bawaan untuk langganan baru; `null` = mati
/// (BR-04). Mengubahnya tidak menyentuh langganan yang sudah ada.

@ProviderFor(DefaultReminderViewModel)
final defaultReminderViewModelProvider = DefaultReminderViewModelProvider._();

/// ViewModel pilihan "Pengingat bawaan" di layar Pengaturan (tugas 6.4b).
///
/// State: jarak pengingat bawaan untuk langganan baru; `null` = mati
/// (BR-04). Mengubahnya tidak menyentuh langganan yang sudah ada.
final class DefaultReminderViewModelProvider
    extends $AsyncNotifierProvider<DefaultReminderViewModel, int?> {
  /// ViewModel pilihan "Pengingat bawaan" di layar Pengaturan (tugas 6.4b).
  ///
  /// State: jarak pengingat bawaan untuk langganan baru; `null` = mati
  /// (BR-04). Mengubahnya tidak menyentuh langganan yang sudah ada.
  DefaultReminderViewModelProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'defaultReminderViewModelProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$defaultReminderViewModelHash();

  @$internal
  @override
  DefaultReminderViewModel create() => DefaultReminderViewModel();
}

String _$defaultReminderViewModelHash() =>
    r'565f233ee117631ff99a690c6adfa028ea78262b';

/// ViewModel pilihan "Pengingat bawaan" di layar Pengaturan (tugas 6.4b).
///
/// State: jarak pengingat bawaan untuk langganan baru; `null` = mati
/// (BR-04). Mengubahnya tidak menyentuh langganan yang sudah ada.

abstract class _$DefaultReminderViewModel extends $AsyncNotifier<int?> {
  FutureOr<int?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<int?>, int?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<int?>, int?>,
              AsyncValue<int?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
