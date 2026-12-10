import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Tombol di [AlertDialog.adaptive]: `CupertinoDialogAction` di iOS,
/// `TextButton` di platform lain. [isDestructive] diberi warna merah.
///
/// [isDefault] (tugas B.3.6) menyorot pilihan bawaan yang aman, misalnya
/// Batal sebelum data dihapus: tebal di iOS (`isDefaultAction`), tebal dan
/// mendapat fokus awal di Android (Enter/tombol keyboard memilihnya).
class AdaptiveDialogAction extends StatelessWidget {
  const AdaptiveDialogAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.isDestructive = false,
    this.isDefault = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool isDestructive;
  final bool isDefault;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return switch (theme.platform) {
      TargetPlatform.iOS || TargetPlatform.macOS => CupertinoDialogAction(
        onPressed: onPressed,
        isDestructiveAction: isDestructive,
        isDefaultAction: isDefault,
        child: Text(label),
      ),
      _ => TextButton(
        onPressed: onPressed,
        autofocus: isDefault,
        style: isDestructive
            ? TextButton.styleFrom(foregroundColor: theme.colorScheme.error)
            : null,
        child: isDefault
            ? Text(label, style: const TextStyle(fontWeight: FontWeight.bold))
            : Text(label),
      ),
    };
  }
}
