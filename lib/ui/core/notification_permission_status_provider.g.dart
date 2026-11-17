// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notification_permission_status_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// `true` bila notifikasi aplikasi ini diizinkan. Dibaca banner izin di
/// dashboard (US-04 AC5).
///
/// Nilai awal dibaca saat provider pertama dipakai. `SubscriptionTrackerApp`
/// memanggil [refresh] setiap kali aplikasi kembali dari latar belakang,
/// misalnya dari pengaturan HP, supaya banner hilang sendiri setelah izin
/// dinyalakan. `keepAlive` agar nilai sebelumnya tetap ada untuk mendeteksi
/// perubahan izin.

@ProviderFor(NotificationPermissionStatus)
final notificationPermissionStatusProvider =
    NotificationPermissionStatusProvider._();

/// `true` bila notifikasi aplikasi ini diizinkan. Dibaca banner izin di
/// dashboard (US-04 AC5).
///
/// Nilai awal dibaca saat provider pertama dipakai. `SubscriptionTrackerApp`
/// memanggil [refresh] setiap kali aplikasi kembali dari latar belakang,
/// misalnya dari pengaturan HP, supaya banner hilang sendiri setelah izin
/// dinyalakan. `keepAlive` agar nilai sebelumnya tetap ada untuk mendeteksi
/// perubahan izin.
final class NotificationPermissionStatusProvider
    extends $AsyncNotifierProvider<NotificationPermissionStatus, bool> {
  /// `true` bila notifikasi aplikasi ini diizinkan. Dibaca banner izin di
  /// dashboard (US-04 AC5).
  ///
  /// Nilai awal dibaca saat provider pertama dipakai. `SubscriptionTrackerApp`
  /// memanggil [refresh] setiap kali aplikasi kembali dari latar belakang,
  /// misalnya dari pengaturan HP, supaya banner hilang sendiri setelah izin
  /// dinyalakan. `keepAlive` agar nilai sebelumnya tetap ada untuk mendeteksi
  /// perubahan izin.
  NotificationPermissionStatusProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationPermissionStatusProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationPermissionStatusHash();

  @$internal
  @override
  NotificationPermissionStatus create() => NotificationPermissionStatus();
}

String _$notificationPermissionStatusHash() =>
    r'be300d965ef56f5e51bbfa777969c872e3cbd8f1';

/// `true` bila notifikasi aplikasi ini diizinkan. Dibaca banner izin di
/// dashboard (US-04 AC5).
///
/// Nilai awal dibaca saat provider pertama dipakai. `SubscriptionTrackerApp`
/// memanggil [refresh] setiap kali aplikasi kembali dari latar belakang,
/// misalnya dari pengaturan HP, supaya banner hilang sendiri setelah izin
/// dinyalakan. `keepAlive` agar nilai sebelumnya tetap ada untuk mendeteksi
/// perubahan izin.

abstract class _$NotificationPermissionStatus extends $AsyncNotifier<bool> {
  FutureOr<bool> build();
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
