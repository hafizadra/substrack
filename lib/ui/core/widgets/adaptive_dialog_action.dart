import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Tombol di [AlertDialog.adaptive]: `CupertinoDialogAction` di iOS,
/// `TextButton` di platform lain. [isDestructive] diberi warna merah.
class AdaptiveDialogAction extends StatelessWidget {
  const AdaptiveDialogAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.isDestructive = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return switch (theme.platform) {
      TargetPlatform.iOS || TargetPlatform.macOS => CupertinoDialogAction(
        onPressed: onPressed,
        isDestructiveAction: isDestructive,
        child: Text(label),
      ),
      _ => TextButton(
        onPressed: onPressed,
        style: isDestructive
            ? TextButton.styleFrom(foregroundColor: theme.colorScheme.error)
            : null,
        child: Text(label),
      ),
    };
  }
}
