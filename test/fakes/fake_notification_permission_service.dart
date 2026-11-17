import 'package:subscription_tracker/data/services/notification_permission_service.dart';

/// [NotificationPermissionService] palsu untuk test ViewModel: mencatat
/// panggilan tanpa notifikasi dan shared_preferences.
class FakeNotificationPermissionService
    implements NotificationPermissionService {
  FakeNotificationPermissionService({this.granted = true});

  /// Jawaban [requestPermissionOnce].
  bool granted;

  /// Dipanggil di dalam [requestPermissionOnce], supaya test bisa memeriksa
  /// keadaan lain (misalnya repository) saat izin diminta.
  void Function()? onRequest;

  var requests = 0;

  @override
  Future<bool> requestPermissionOnce() async {
    requests++;
    onRequest?.call();
    return granted;
  }
}
