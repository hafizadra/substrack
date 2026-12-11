import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../view_models/change_password_view_model.dart';
import '../view_models/profile_form_state.dart';
import 'profile_widgets.dart';

/// Pesan SnackBar di Profil setelah password diganti.
const passwordChangedMessage =
    'Password diganti. Perangkat lain perlu masuk lagi.';

/// Layar ganti password (US-17 PR-3, PR-6, PR-8, tugas P.1.4): password
/// saat ini dan password baru, keduanya dengan tombol mata. Tanpa kolom
/// "Ulangi password" (K6).
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _currentController = TextEditingController();
  final _newController = TextEditingController();

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(changePasswordViewModelProvider);
    final viewModel = ref.read(changePasswordViewModelProvider.notifier);
    return ProfileFormLayout(
      title: 'Ganti password',
      fields: [
        ProfilePasswordField(
          key: const Key('currentPasswordField'),
          controller: _currentController,
          label: 'Password saat ini',
          errorText: state.errorFor(ProfileField.currentPassword),
          enabled: !state.isSubmitting,
          autofillHints: const [AutofillHints.password],
          onChanged: viewModel.currentPasswordChanged,
        ),
        ProfilePasswordField(
          key: const Key('newPasswordField'),
          controller: _newController,
          label: 'Password baru',
          errorText: state.errorFor(ProfileField.newPassword),
          enabled: !state.isSubmitting,
          autofillHints: const [AutofillHints.newPassword],
          onChanged: viewModel.newPasswordChanged,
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

  Future<void> _save(ChangePasswordViewModel viewModel) async {
    final result = await viewModel.submit();
    if (!mounted || result != ProfileSubmitResult.saved) return;
    // Menawarkan penyimpanan password baru ke pengelola password HP.
    TextInput.finishAutofillContext();
    context.pop(passwordChangedMessage);
  }
}
