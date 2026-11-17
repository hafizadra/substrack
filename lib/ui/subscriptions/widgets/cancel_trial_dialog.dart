import 'package:flutter/material.dart';

import '../../core/widgets/adaptive_dialog_action.dart';

/// Dialog konfirmasi tombol "Saya sudah membatalkan trial ini" (US-12 AC4);
/// bergaya iOS di iPhone dan Material di Android. Ditutup dengan `true` bila
/// pengguna menekan "Ya, sudah dibatalkan".
class CancelTrialDialog extends StatelessWidget {
  const CancelTrialDialog({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return AlertDialog.adaptive(
      title: const Text('Tandai trial sudah dibatalkan?'),
      content: Text(
        'Status $name akan menjadi Dibatalkan dan pengingat trial-nya '
        'tidak dikirim lagi.',
      ),
      actions: [
        AdaptiveDialogAction(
          label: 'Batal',
          onPressed: () => Navigator.of(context).pop(false),
        ),
        AdaptiveDialogAction(
          label: 'Ya, sudah dibatalkan',
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    );
  }
}
