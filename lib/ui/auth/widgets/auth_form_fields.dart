import 'package:flutter/material.dart';

/// Kolom email untuk layar Masuk dan Daftar (US-01).
class EmailField extends StatelessWidget {
  const EmailField({
    super.key,
    required this.controller,
    required this.validator,
    this.errorText,
    this.enabled = true,
    this.onChanged,
  });

  final TextEditingController controller;
  final FormFieldValidator<String> validator;

  /// Pesan dari server untuk kolom ini (bila ada).
  final String? errorText;
  final bool enabled;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      decoration: InputDecoration(labelText: 'Email', errorText: errorText),
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: const [AutofillHints.email],
      validator: validator,
      onChanged: onChanged,
    );
  }
}

/// Kolom password dengan tombol mata untuk menampilkan atau menyembunyikan
/// isinya (keputusan K6, pengganti kolom "Ulangi password").
///
/// Tampil/sembunyi disimpan di widget ini, bukan di ViewModel, karena murni
/// urusan tampilan.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.validator,
    this.errorText,
    this.enabled = true,
    this.onChanged,
    this.onSubmitted,
    this.autofillHints = const [AutofillHints.password],
    this.labelText = 'Password',
  });

  final TextEditingController controller;
  final FormFieldValidator<String> validator;

  /// Pesan dari server untuk kolom ini (bila ada).
  final String? errorText;
  final bool enabled;
  final ValueChanged<String>? onChanged;

  /// Dipanggil saat tombol Enter/Selesai di keyboard ditekan.
  final VoidCallback? onSubmitted;

  /// `password` untuk Masuk; layar Daftar memberi `newPassword`.
  final List<String> autofillHints;

  /// Label kolom. Layar Masuk dan Daftar memakai bawaan "Password"; layar
  /// Profil memberi "Password saat ini" dan "Password baru" (tugas P.1.4).
  final String labelText;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _obscured = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      enabled: widget.enabled,
      obscureText: _obscured,
      decoration: InputDecoration(
        labelText: widget.labelText,
        errorText: widget.errorText,
        suffixIcon: IconButton(
          tooltip: _obscured ? 'Tampilkan password' : 'Sembunyikan password',
          icon: Icon(
            _obscured
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
          ),
          onPressed: () => setState(() => _obscured = !_obscured),
        ),
      ),
      keyboardType: TextInputType.visiblePassword,
      textInputAction: TextInputAction.done,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: widget.autofillHints,
      validator: widget.validator,
      onChanged: widget.onChanged,
      onFieldSubmitted: (_) => widget.onSubmitted?.call(),
    );
  }
}
