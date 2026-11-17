import 'package:subscription_tracker/data/services/notification_permission_service.dart';

/// [NotificationPermissionService] palsu untuk test ViewModel: mencatat
/// panggilan tanpa notifikasi dan shared_preferences.
class FakeNotificationPermissionService
    implements NotificationPermissionService {
  FakeNotificationPermissionService({
    this.result = PermissionRequestResult.granted,
  });

  /// Jawaban [requestPermissionOnce].
  PermissionRequestResult result;

  /// Dipanggil di dalam [requestPermissionOnce], supaya test bisa memeriksa
  /// keadaan lain (misalnya repository) saat izin diminta.
  void Function()? onRequest;

  var requests = 0;

  @override
  Future<PermissionRequestResult> requestPermissionOnce() async {
    requests++;
    onRequest?.call();
    return result;
  }
}
