import 'package:flutter/material.dart';

import '../../../data/services/notification_service.dart';
import '../../core/widgets/adaptive_dialog_action.dart';

/// Menampilkan [notifications] yang menunggu jadwal (alat debug, tugas 6.2).
Future<void> showPendingNotificationsDialog(
  BuildContext context,
  List<PendingNotification> notifications,
) {
  return showAdaptiveDialog<void>(
    context: context,
    builder: (context) => _PendingNotificationsDialog(notifications),
  );
}

class _PendingNotificationsDialog extends StatelessWidget {
  const _PendingNotificationsDialog(this.notifications);

  final List<PendingNotification> notifications;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AlertDialog.adaptive(
      title: Text('Notifikasi terjadwal (${notifications.length})'),
      content: notifications.isEmpty
          ? const Text('Tidak ada notifikasi terjadwal')
          // Material agar teks memakai tema Material juga di dialog
          // Cupertino; SingleChildScrollView karena daftarnya bisa panjang.
          : Material(
              type: MaterialType.transparency,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final notification in notifications)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ID ${notification.id} · '
                              '${notification.title ?? '(tanpa judul)'}',
                              style: textTheme.titleSmall,
                            ),
                            Text(
                              notification.body ?? '(tanpa isi)',
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
      actions: [
        AdaptiveDialogAction(
          label: 'Tutup',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
