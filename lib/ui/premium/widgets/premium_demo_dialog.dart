import 'package:flutter/material.dart';

import '../../core/widgets/adaptive_dialog_action.dart';

/// Dialog setelah tombol "Upgrade" ditekan (tugas P.2, requirements.md
/// bagian 6): pembayaran tidak diproses dan status akun tidak berubah.
/// Material di Android, Cupertino di iOS, seperti dialog Keluar.
class PremiumDemoDialog extends StatelessWidget {
  const PremiumDemoDialog({super.key});

  static const title = 'Pembayaran tidak tersedia di versi demo';

  @override
  Widget build(BuildContext context) {
    return AlertDialog.adaptive(
      title: const Text(title),
      content: const Text(
        'Ini versi demo untuk presentasi. Tidak ada tagihan, '
        'dan status akun tidak berubah.',
      ),
      actions: [
        AdaptiveDialogAction(
          label: 'Mengerti',
          isDefault: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

/// Membuka [PremiumDemoDialog] dan menunggu sampai ditutup.
Future<void> showPremiumDemoDialog(BuildContext context) =>
    showAdaptiveDialog<void>(
      context: context,
      builder: (_) => const PremiumDemoDialog(),
    );
