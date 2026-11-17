import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:subscription_tracker/data/services/notification_permission_service.dart';

import '../../fakes/fake_notification_service.dart';
import '../../helpers/test_providers.dart';

/// [FakeNotificationService] yang belum diizinkan sampai dialog dijawab, dan
/// bisa melempar error plugin saat dialog diminta.
class _DialogNotificationService extends FakeNotificationService {
  _DialogNotificationService({required this.answer})
    : super(permissionGranted: false);

  /// Jawaban pengguna di dialog.
  final bool answer;

  Exception? requestError;

  @override
  Future<bool> requestPermission() async {
    await super.requestPermission();
    if (requestError case final error?) throw error;
    permissionGranted = answer;
    return answer;
  }
}

void main() {
  const key = NotificationPermissionService.requestedKey;

  setUp(() => setTestSharedPreferences({}));

  Future<bool?> storedFlag() async =>
      (await SharedPreferences.getInstance()).getBool(key);

  group('requestPermissionOnce (BR-07)', () {
    test(
      'sudah diizinkan → dialog tidak tampil, penanda tidak ditulis',
      () async {
        final notifications = FakeNotificationService();
        final service = NotificationPermissionService(notifications);

        expect(
          await service.requestPermissionOnce(),
          PermissionRequestResult.granted,
        );
        expect(notifications.permissionRequests, 0);
        expect(await storedFlag(), isNull);
      },
    );

    test('dialog pertama diizinkan → granted, penanda ditulis', () async {
      final notifications = _DialogNotificationService(answer: true);
      final service = NotificationPermissionService(notifications);

      expect(
        await service.requestPermissionOnce(),
        PermissionRequestResult.granted,
      );
      expect(notifications.permissionRequests, 1);
      expect(await storedFlag(), isTrue);

      // Simpan berikutnya: sudah diizinkan, tidak ada dialog.
      expect(
        await service.requestPermissionOnce(),
        PermissionRequestResult.granted,
      );
      expect(notifications.permissionRequests, 1);
    });

    test(
      'dialog ditolak → denied, lalu previouslyDenied tanpa dialog',
      () async {
        final notifications = _DialogNotificationService(answer: false);
        final service = NotificationPermissionService(notifications);

        expect(
          await service.requestPermissionOnce(),
          PermissionRequestResult.denied,
        );
        expect(await storedFlag(), isTrue);

        // Android 13+ bisa menampilkan dialog lagi; BR-07 melarangnya.
        expect(
          await service.requestPermissionOnce(),
          PermissionRequestResult.previouslyDenied,
        );
        expect(notifications.permissionRequests, 1);
      },
    );

    test(
      'penanda dari sesi lalu → previouslyDenied, dialog tidak tampil',
      () async {
        setTestSharedPreferences({key: true});
        final notifications = _DialogNotificationService(answer: true);
        final service = NotificationPermissionService(notifications);

        expect(
          await service.requestPermissionOnce(),
          PermissionRequestResult.previouslyDenied,
        );
        expect(notifications.permissionRequests, 0);
      },
    );

    test('ditolak lalu diizinkan lewat pengaturan HP → granted', () async {
      setTestSharedPreferences({key: true});
      final notifications = FakeNotificationService();
      final service = NotificationPermissionService(notifications);

      expect(
        await service.requestPermissionOnce(),
        PermissionRequestResult.granted,
      );
      expect(notifications.permissionRequests, 0);
    });

    test('plugin gagal → failed, penanda tidak ditulis', () async {
      final notifications = _DialogNotificationService(answer: true)
        ..requestError = PlatformException(code: 'plugin');
      final service = NotificationPermissionService(notifications);

      expect(
        await service.requestPermissionOnce(),
        PermissionRequestResult.failed,
      );
      expect(await storedFlag(), isNull);

      // Simpan berikutnya mencoba lagi karena dialog belum dijawab.
      notifications.requestError = null;
      expect(
        await service.requestPermissionOnce(),
        PermissionRequestResult.granted,
      );
      expect(notifications.permissionRequests, 2);
    });
  });
}
