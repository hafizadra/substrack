import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../view_models/edit_display_name_view_model.dart';
import '../view_models/profile_form_state.dart';
import 'profile_widgets.dart';

/// Pesan SnackBar di Profil setelah nama disimpan.
const displayNameSavedMessage = 'Nama disimpan.';

/// Layar ubah nama tampilan (US-17 PR-2, tugas P.1.4).
class EditDisplayNameScreen extends ConsumerStatefulWidget {
  const EditDisplayNameScreen({super.key});

  @override
  ConsumerState<EditDisplayNameScreen> createState() =>
      _EditDisplayNameScreenState();
}

class _EditDisplayNameScreenState extends ConsumerState<EditDisplayNameScreen> {
  late final _nameController = TextEditingController(
    text: ref.read(editDisplayNameViewModelProvider.notifier).initialName,
  );

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(editDisplayNameViewModelProvider);
    final viewModel = ref.read(editDisplayNameViewModelProvider.notifier);
    return ProfileFormLayout(
      title: 'Nama tampilan',
      fields: [
        ProfileTextField(
          key: const Key('displayNameField'),
          controller: _nameController,
          label: 'Nama tampilan',
          helperText: 'Kosongkan untuk menghapus nama.',
          errorText: state.errorFor(ProfileField.displayName),
          enabled: !state.isSubmitting,
          keyboardType: TextInputType.name,
          autofillHints: const [AutofillHints.name],
          onChanged: viewModel.nameChanged,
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

  Future<void> _save(EditDisplayNameViewModel viewModel) async {
    final result = await viewModel.submit();
    if (!mounted || result != ProfileSubmitResult.saved) return;
    context.pop(displayNameSavedMessage);
  }
}
