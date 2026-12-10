import 'package:flutter/material.dart';

import '../../core/widgets/adaptive_dialog_action.dart';

/// Konfirmasi keluar (tugas B.2.7; teks B.3.6, S7). Hasil `true` bila
/// pengguna memilih "Keluar".
class SignOutConfirmDialog extends StatelessWidget {
  const SignOutConfirmDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog.adaptive(
      title: const Text('Keluar dari akun?'),
      content: const Text(
        'Data langganan akan dihapus dari HP ini. '
        'Data tetap tersimpan di akunmu.',
      ),
      actions: [
        AdaptiveDialogAction(
          label: 'Batal',
          onPressed: () => Navigator.of(context).pop(false),
        ),
        AdaptiveDialogAction(
          label: 'Keluar',
          isDestructive: true,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    );
  }
}

/// Dialog selama putaran sinkronisasi sebelum Keluar (tugas B.3.6). Tidak
/// bisa ditutup pengguna (barrier dan tombol kembali Android), supaya tidak
/// ada perubahan baru selama putaran yang ikut terhapus tanpa terhitung.
///
/// Menutup dirinya sendiri saat [done] selesai. Yang ditutup adalah route
/// dialog ini, bukan route teratas, jadi dialog lain yang sudah terbuka di
/// atasnya tidak ikut tertutup. Bila route-nya sudah dibuang (misalnya
/// redirect ke layar Masuk setelah 401), tidak ada yang dilakukan.
class SignOutProgressDialog extends StatefulWidget {
  const SignOutProgressDialog({super.key, required this.done});

  final Future<void> done;

  @override
  State<SignOutProgressDialog> createState() => _SignOutProgressDialogState();
}

class _SignOutProgressDialogState extends State<SignOutProgressDialog> {
  @override
  void initState() {
    super.initState();
    widget.done.then((_) {
      if (!mounted) return;
      final route = ModalRoute.of(context);
      if (route != null && route.isActive) {
        Navigator.of(context).removeRoute(route);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: AlertDialog.adaptive(
        content: Row(
          children: [
            const CircularProgressIndicator.adaptive(),
            const SizedBox(width: 20),
            Flexible(
              child: Text(
                'Mengirim perubahan…',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Peringatan sebelum menghapus perubahan yang belum terkirim (SY-12).
/// Hasil `true` bila pengguna memilih "Keluar dan hapus"; Batal adalah
/// pilihan bawaan yang disorot.
class UnsentChangesDialog extends StatelessWidget {
  const UnsentChangesDialog({super.key, required this.unsent});

  final int unsent;

  @override
  Widget build(BuildContext context) {
    return AlertDialog.adaptive(
      title: const Text('Perubahan belum terkirim'),
      content: Text(
        '$unsent perubahan belum terkirim dan akan hilang bila keluar '
        'sekarang.',
      ),
      actions: [
        AdaptiveDialogAction(
          label: 'Batal',
          isDefault: true,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        AdaptiveDialogAction(
          label: 'Keluar dan hapus',
          isDestructive: true,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    );
  }
}
