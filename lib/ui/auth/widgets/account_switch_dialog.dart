import 'package:flutter/material.dart';

import '../../core/widgets/adaptive_dialog_action.dart';

/// Peringatan penjaga ganti akun (tugas B.3.6, SY-14): HP masih menyimpan
/// [unsent] perubahan akun sebelumnya yang belum terkirim. Tampil di layar
/// Masuk atau Daftar, sebelum redirect ke Dashboard.
///
/// Hasil `true` bila pengguna memilih "Hapus dan masuk"; Batal adalah
/// pilihan bawaan yang disorot.
class AccountSwitchDialog extends StatelessWidget {
  const AccountSwitchDialog({super.key, required this.unsent});

  final int unsent;

  @override
  Widget build(BuildContext context) {
    return AlertDialog.adaptive(
      title: const Text('Masuk dengan akun lain?'),
      content: Text(
        'HP ini masih menyimpan data akun sebelumnya. $unsent perubahan '
        'belum terkirim dan akan hilang bila kamu masuk sekarang.',
      ),
      actions: [
        AdaptiveDialogAction(
          label: 'Batal',
          isDefault: true,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        AdaptiveDialogAction(
          label: 'Hapus dan masuk',
          isDestructive: true,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    );
  }
}

/// Menampilkan [AccountSwitchDialog] dari [context]. `false` bila layar
/// sudah ditutup atau pengguna memilih Batal.
Future<bool> confirmAccountSwitch(BuildContext context, int unsent) async {
  if (!context.mounted) return false;
  final confirmed = await showAdaptiveDialog<bool>(
    context: context,
    builder: (_) => AccountSwitchDialog(unsent: unsent),
  );
  return confirmed ?? false;
}
