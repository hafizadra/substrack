import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/app_router.dart';
import '../../../utils/auth_validators.dart';
import '../view_models/register_view_model.dart';
import 'account_switch_dialog.dart';
import 'auth_form_fields.dart';
import 'auth_prefill.dart';

/// Layar Daftar (US-01, tugas B.2.6). Tanpa kolom "Ulangi password" (K6).
///
/// Dibuka dari tautan di layar Masuk; email yang sudah diketik di sana ikut
/// terisi lewat [prefill].
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key, this.prefill});

  final AuthPrefill? prefill;

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _emailController = TextEditingController(
    text: widget.prefill?.email,
  );
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(registerViewModelProvider);
    final viewModel = ref.read(registerViewModelProvider.notifier);

    final banner = state.bannerMessage;
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: AutofillGroup(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  'Buat akun SubsTrack',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 24),
                EmailField(
                  controller: _emailController,
                  validator: validateRegisterEmail,
                  enabled: !state.isSubmitting,
                  errorText: state.errorFor(RegisterField.email),
                  onChanged: (_) =>
                      viewModel.clearFieldError(RegisterField.email),
                ),
                const SizedBox(height: 16),
                PasswordField(
                  controller: _passwordController,
                  validator: validateRegisterPassword,
                  enabled: !state.isSubmitting,
                  errorText: state.errorFor(RegisterField.password),
                  onChanged: (_) =>
                      viewModel.clearFieldError(RegisterField.password),
                  onSubmitted: () => _submit(viewModel),
                  autofillHints: const [AutofillHints.newPassword],
                ),
                const SizedBox(height: 24),
                if (banner != null) ...[
                  Text(
                    banner,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                FilledButton(
                  onPressed: state.isSubmitting
                      ? null
                      : () => _submit(viewModel),
                  child: state.isSubmitting
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator.adaptive(
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('Daftar'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: state.isSubmitting ? null : _openLogin,
                  child: const Text('Sudah punya akun? Masuk'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Ke layar Masuk dengan email yang sudah diketik. `pushReplacement`:
  /// layar ini diganti, jadi bolak-balik Masuk ⇄ Daftar tidak menumpuk.
  void _openLogin({String? notice}) => context.pushReplacement(
    AppRoutes.login,
    extra: AuthPrefill(email: _emailController.text, notice: notice),
  );

  Future<void> _submit(RegisterViewModel viewModel) async {
    // Kolom kosong, email tanpa "@", atau password di luar aturan server
    // ditandai tanpa request.
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    final result = await viewModel.submit(
      email: _emailController.text,
      password: _passwordController.text,
      confirmDiscard: (unsent) => confirmAccountSwitch(context, unsent),
    );
    if (!mounted) return;
    switch (result) {
      case RegisterResult.ignored || RegisterResult.failed:
        return;
      case RegisterResult.signedIn:
        // Menawarkan penyimpanan email dan password ke pengelola password HP.
        // Pindah ke Dashboard dilakukan redirect router setelah sesi masuk.
        TextInput.finishAutofillContext();
      case RegisterResult.accountCreated:
        TextInput.finishAutofillContext();
        _openLogin(notice: 'Akun berhasil dibuat. Silakan masuk.');
      case RegisterResult.switchCancelled:
        // Akun sudah dibuat; pemberitahuan Batal tampil di layar Masuk
        // (sessionNoticeProvider).
        TextInput.finishAutofillContext();
        _openLogin();
    }
  }
}
