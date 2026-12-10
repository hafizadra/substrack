import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/auth_failure.dart';
import '../../../routing/app_router.dart';
import '../../../utils/auth_validators.dart';
import '../view_models/auth_session_view_model.dart';
import '../view_models/login_view_model.dart';
import 'account_switch_dialog.dart';
import 'auth_form_fields.dart';
import 'auth_prefill.dart';

/// Layar Masuk (US-01, tugas B.2.5).
///
/// Dibuka oleh redirect bagi yang belum masuk (B.2.7). [prefill] mengisi
/// email dan pemberitahuan saat datang dari layar Daftar (tugas B.2.6).
/// Setelah sesi berakhir, pemberitahuan dari `sessionNoticeProvider` tampil
/// di tempat yang sama (tugas B.2.8), juga setelah Batal di dialog penjaga
/// ganti akun (B.3.6).
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.prefill});

  final AuthPrefill? prefill;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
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
    final state = ref.watch(loginViewModelProvider);
    final viewModel = ref.read(loginViewModelProvider.notifier);

    // Password salah: hanya password yang dikosongkan, email tetap terisi.
    ref.listen(loginViewModelProvider.select((s) => s.failure), (_, failure) {
      if (failure is InvalidCredentials) _passwordController.clear();
    });

    final banner = state.bannerMessage;
    // Pemberitahuan sesi berakhir (tugas B.2.8) atau dari layar Daftar;
    // keduanya hilang setelah percobaan masuk yang gagal.
    final sessionNotice = ref.watch(sessionNoticeProvider);
    final notice = state.failure == null
        ? sessionNotice ?? widget.prefill?.notice
        : null;
    return Scaffold(
      appBar: AppBar(title: const Text('Masuk')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: AutofillGroup(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  'Masuk ke akun SubsTrack',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 24),
                EmailField(
                  controller: _emailController,
                  validator: validateEmail,
                  enabled: !state.isSubmitting,
                  errorText: state.errorFor(LoginField.email),
                  onChanged: (_) => viewModel.clearFieldError(LoginField.email),
                ),
                const SizedBox(height: 16),
                PasswordField(
                  controller: _passwordController,
                  validator: validateLoginPassword,
                  enabled: !state.isSubmitting,
                  errorText: state.errorFor(LoginField.password),
                  onChanged: (_) =>
                      viewModel.clearFieldError(LoginField.password),
                  onSubmitted: () => _submit(viewModel),
                ),
                const SizedBox(height: 24),
                if (notice != null) ...[
                  Text(
                    notice,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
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
                      : const Text('Masuk'),
                ),
                const SizedBox(height: 8),
                // pushReplacement: layar ini diganti, jadi bolak-balik
                // Masuk ⇄ Daftar tidak menumpuk (tugas B.2.6).
                TextButton(
                  onPressed: state.isSubmitting
                      ? null
                      : () => context.pushReplacement(
                          AppRoutes.register,
                          extra: AuthPrefill(email: _emailController.text),
                        ),
                  child: const Text('Belum punya akun? Daftar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit(LoginViewModel viewModel) async {
    // Kolom kosong atau email tanpa "@" ditandai tanpa request ke server.
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    final success = await viewModel.submit(
      email: _emailController.text,
      password: _passwordController.text,
      confirmDiscard: (unsent) => confirmAccountSwitch(context, unsent),
    );
    if (!success || !mounted) return;
    // Menawarkan penyimpanan email dan password ke pengelola password HP.
    // Pindah ke Dashboard dilakukan redirect router setelah sesi masuk.
    TextInput.finishAutofillContext();
  }
}
