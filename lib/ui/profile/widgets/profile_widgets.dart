import 'package:flutter/material.dart';

import '../../auth/widgets/auth_form_fields.dart';

// Widget dasar layar Profil (US-17, tugas P.1.4). Ketiga layar ubah hanya
// menyusun widget di file ini, sehingga tahap UI iOS cukup mengganti isi
// widget-widget ini (misalnya `CupertinoListTile`), bukan tiap layar
// (architecture.md 7.5.7).

/// Satu baris di layar Profil: label, nilai (atau [placeholder] redup bila
/// kosong), dan chevron. Mengetuknya membuka layar ubah.
class ProfileRow extends StatelessWidget {
  const ProfileRow({
    super.key,
    required this.label,
    required this.onTap,
    this.value,
    this.placeholder,
  });

  final String label;
  final String? value;

  /// Teks redup saat [value] kosong, misalnya "Belum diisi".
  final String? placeholder;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final value = this.value;
    final placeholder = this.placeholder;
    return ListTile(
      title: Text(label),
      subtitle: value != null
          ? Text(value)
          : placeholder != null
          ? Text(
              placeholder,
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            )
          : null,
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}

/// Kerangka layar ubah: judul, kolom, pesan di atas tombol, lalu tombol
/// Simpan di bawah form (T1).
class ProfileFormLayout extends StatelessWidget {
  const ProfileFormLayout({
    super.key,
    required this.title,
    required this.fields,
    required this.formError,
    required this.saveButton,
  });

  final String title;
  final List<Widget> fields;

  /// Pesan di atas tombol; `null` = tidak ada.
  final String? formError;
  final Widget saveButton;

  @override
  Widget build(BuildContext context) {
    final formError = this.formError;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: AutofillGroup(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              for (final (index, field) in fields.indexed) ...[
                if (index > 0) const SizedBox(height: 16),
                field,
              ],
              const SizedBox(height: 24),
              if (formError != null) ...[
                Text(
                  formError,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                const SizedBox(height: 16),
              ],
              saveButton,
            ],
          ),
        ),
      ),
    );
  }
}

/// Kolom teks biasa di form Profil (nama tampilan, email baru).
///
/// Validasi ada di ViewModel (keputusan K3); kolom ini hanya menampilkan
/// [errorText] dari state.
class ProfileTextField extends StatelessWidget {
  const ProfileTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.onChanged,
    this.errorText,
    this.helperText,
    this.enabled = true,
    this.keyboardType,
    this.autofillHints,
    this.isEmail = false,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final ValueChanged<String> onChanged;
  final String? errorText;
  final String? helperText;
  final bool enabled;
  final TextInputType? keyboardType;
  final List<String>? autofillHints;

  /// Kolom email: tanpa koreksi otomatis dan saran kata.
  final bool isEmail;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: enabled,
      decoration: InputDecoration(
        labelText: label,
        helperText: helperText,
        errorText: errorText,
      ),
      keyboardType: keyboardType,
      textInputAction: onSubmitted != null
          ? TextInputAction.done
          : TextInputAction.next,
      autocorrect: !isEmail,
      enableSuggestions: !isEmail,
      autofillHints: autofillHints,
      onChanged: onChanged,
      onSubmitted: (_) => onSubmitted?.call(),
    );
  }
}

/// Kolom password di form Profil, dengan tombol mata (K6). Memakai
/// [PasswordField] dari layar Masuk/Daftar, supaya perilakunya sama.
class ProfilePasswordField extends StatelessWidget {
  const ProfilePasswordField({
    super.key,
    required this.controller,
    required this.label,
    required this.onChanged,
    required this.autofillHints,
    this.errorText,
    this.enabled = true,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final ValueChanged<String> onChanged;

  /// `password` untuk password saat ini, `newPassword` untuk password baru.
  final List<String> autofillHints;
  final String? errorText;
  final bool enabled;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return PasswordField(
      controller: controller,
      labelText: label,
      // Validasi ada di ViewModel (K3); pesannya datang lewat errorText.
      validator: (_) => null,
      errorText: errorText,
      enabled: enabled,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      autofillHints: autofillHints,
    );
  }
}

/// Tombol Simpan di bawah form (T1): nonaktif bila tidak ada perubahan,
/// berisi indikator loading selama mengirim.
class ProfileSaveButton extends StatelessWidget {
  const ProfileSaveButton({
    super.key,
    required this.enabled,
    required this.isSubmitting,
    required this.onPressed,
  });

  final bool enabled;
  final bool isSubmitting;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: enabled && !isSubmitting ? onPressed : null,
      child: isSubmitting
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator.adaptive(strokeWidth: 2),
            )
          : const Text('Simpan'),
    );
  }
}
