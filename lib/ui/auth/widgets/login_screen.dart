import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/auth_failure.dart';
import '../../../routing/app_router.dart';
import '../../../utils/auth_validators.dart';
import '../view_models/login_view_model.dart';
import 'auth_form_fields.dart';

/// Layar Masuk (US-01, tugas B.2.5).
///
/// Sebelum ada redirect (B.2.7), layar ini dibuka dari alat debug di
/// Pengaturan.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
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
    );
    if (!success || !mounted) return;
    // Menawarkan penyimpanan email dan password ke pengelola password HP.
    TextInput.finishAutofillContext();
    // Sementara sampai redirect B.2.7 yang memindahkan pengguna.
    context.go(AppRoutes.dashboard);
  }
}
