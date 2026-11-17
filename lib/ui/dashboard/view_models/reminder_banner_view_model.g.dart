// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reminder_banner_view_model.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// ViewModel banner "Pengingat tidak aktif" di dashboard (US-04 AC5).
///
/// State: `true` bila banner perlu tampil, yaitu izin notifikasi tidak
/// aktif **dan** ada langganan yang mendapat pengingat
/// ([ReminderPlanner.hasReminders]). Selama status izin belum terbaca,
/// banner tidak tampil. Stream dari `watchAll()`, jadi banner ikut muncul
/// atau hilang saat langganan ditambah, diubah, atau dihapus.

@ProviderFor(ReminderBannerViewModel)
final reminderBannerViewModelProvider = ReminderBannerViewModelProvider._();

/// ViewModel banner "Pengingat tidak aktif" di dashboard (US-04 AC5).
///
/// State: `true` bila banner perlu tampil, yaitu izin notifikasi tidak
/// aktif **dan** ada langganan yang mendapat pengingat
/// ([ReminderPlanner.hasReminders]). Selama status izin belum terbaca,
/// banner tidak tampil. Stream dari `watchAll()`, jadi banner ikut muncul
/// atau hilang saat langganan ditambah, diubah, atau dihapus.
final class ReminderBannerViewModelProvider
    extends $StreamNotifierProvider<ReminderBannerViewModel, bool> {
  /// ViewModel banner "Pengingat tidak aktif" di dashboard (US-04 AC5).
  ///
  /// State: `true` bila banner perlu tampil, yaitu izin notifikasi tidak
  /// aktif **dan** ada langganan yang mendapat pengingat
  /// ([ReminderPlanner.hasReminders]). Selama status izin belum terbaca,
  /// banner tidak tampil. Stream dari `watchAll()`, jadi banner ikut muncul
  /// atau hilang saat langganan ditambah, diubah, atau dihapus.
  ReminderBannerViewModelProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reminderBannerViewModelProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reminderBannerViewModelHash();

  @$internal
  @override
  ReminderBannerViewModel create() => ReminderBannerViewModel();
}

String _$reminderBannerViewModelHash() =>
    r'163a65931955e35883b05b81735af6452afb884f';

/// ViewModel banner "Pengingat tidak aktif" di dashboard (US-04 AC5).
///
/// State: `true` bila banner perlu tampil, yaitu izin notifikasi tidak
/// aktif **dan** ada langganan yang mendapat pengingat
/// ([ReminderPlanner.hasReminders]). Selama status izin belum terbaca,
/// banner tidak tampil. Stream dari `watchAll()`, jadi banner ikut muncul
/// atau hilang saat langganan ditambah, diubah, atau dihapus.

abstract class _$ReminderBannerViewModel extends $StreamNotifier<bool> {
  Stream<bool> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<bool>, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<bool>, bool>,
              AsyncValue<bool>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
