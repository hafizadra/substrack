import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../view_models/change_email_view_model.dart';
import '../view_models/profile_form_state.dart';
import 'profile_widgets.dart';

/// Pesan SnackBar di Profil setelah email diganti.
const emailChangedMessage = 'Email diganti.';

/// Layar ganti email (US-17 PR-3, PR-4, tugas P.1.4): email baru dan
/// password saat ini.
class ChangeEmailScreen extends ConsumerStatefulWidget {
  const ChangeEmailScreen({super.key});

  @override
  ConsumerState<ChangeEmailScreen> createState() => _ChangeEmailScreenState();
}

class _ChangeEmailScreenState extends ConsumerState<ChangeEmailScreen> {
  late final _emailController = TextEditingController(
    text: ref.read(changeEmailViewModelProvider.notifier).initialEmail,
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
    final state = ref.watch(changeEmailViewModelProvider);
    final viewModel = ref.read(changeEmailViewModelProvider.notifier);
    return ProfileFormLayout(
      title: 'Ganti email',
      fields: [
        ProfileTextField(
          key: const Key('emailField'),
          controller: _emailController,
          label: 'Email baru',
          errorText: state.errorFor(ProfileField.email),
          enabled: !state.isSubmitting,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          isEmail: true,
          onChanged: viewModel.emailChanged,
        ),
        ProfilePasswordField(
          key: const Key('currentPasswordField'),
          controller: _passwordController,
          label: 'Password saat ini',
          errorText: state.errorFor(ProfileField.currentPassword),
          enabled: !state.isSubmitting,
          autofillHints: const [AutofillHints.password],
          onChanged: viewModel.currentPasswordChanged,
          onSubmitted: () => _save(viewModel),
        ),
      ],
      formError: state.formError,
      saveButton: ProfileSaveButton(
        enabled: state.canSubmit,
        isSubmitting: state.isSubmitting,
        onPressed: () => _save(viewModel),
      ),
    );
  }

  Future<void> _save(ChangeEmailViewModel viewModel) async {
    final result = await viewModel.submit();
    if (!mounted || result != ProfileSubmitResult.saved) return;
    // Menawarkan pembaruan email di pengelola password HP.
    TextInput.finishAutofillContext();
    context.pop(emailChangedMessage);
  }
}
