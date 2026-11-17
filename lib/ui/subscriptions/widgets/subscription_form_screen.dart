import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/billing_period.dart';
import '../../../utils/currency_format.dart';
import '../../../utils/date_format.dart';
import '../../../utils/thousands_separator_input_formatter.dart';
import '../../core/display_labels.dart';
import '../../core/widgets/adaptive_date_picker.dart';
import '../../core/widgets/state_views.dart';
import '../view_models/subscription_form_view_model.dart';

/// Form tambah langganan (US-02), dibuka dari tombol + di daftar.
class SubscriptionFormScreen extends ConsumerStatefulWidget {
  const SubscriptionFormScreen({super.key});

  @override
  ConsumerState<SubscriptionFormScreen> createState() =>
      _SubscriptionFormScreenState();
}

class _SubscriptionFormScreenState
    extends ConsumerState<SubscriptionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final form = ref.watch(subscriptionFormViewModelProvider);
    final viewModel = ref.read(subscriptionFormViewModelProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Tambah langganan')),
      body: form.when(
        data: (form) => _buildForm(form, viewModel),
        error: (_, _) => ErrorView(
          message: 'Gagal memuat kategori',
          onRetry: viewModel.retry,
        ),
        loading: () => const LoadingView(),
      ),
    );
  }

  Widget _buildForm(
    SubscriptionFormState form,
    SubscriptionFormViewModel viewModel,
  ) {
    const gap = SizedBox(height: 16);

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: 'Nama langganan'),
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            validator: validateSubscriptionName,
          ),
          gap,
          TextFormField(
            controller: _priceController,
            // "Rp" tetap di dalam field; parseIdr menolak awalan "Rp".
            decoration: const InputDecoration(
              labelText: 'Biaya per siklus',
              prefixText: 'Rp',
              hintText: '54.990',
            ),
            keyboardType: TextInputType.number,
            // Titik ribuan dipasang saat mengetik: 400000 → 400.000.
            inputFormatters: const [ThousandsSeparatorInputFormatter()],
            validator: validateIdr,
          ),
          // Tugas 5.1: toggle "Free trial" dan kolom trial masuk di sini.
          gap,
          DropdownButtonFormField<BillingPeriod>(
            initialValue: form.billingPeriod,
            decoration: const InputDecoration(labelText: 'Siklus tagihan'),
            items: [
              for (final period in BillingPeriod.values)
                DropdownMenuItem(value: period, child: Text(period.label)),
            ],
            onChanged: (period) {
              if (period != null) viewModel.setBillingPeriod(period);
            },
          ),
          gap,
          _PaymentDateField(
            value: form.nextPaymentDate,
            firstDate: form.firstPaymentDate,
            lastDate: form.lastPaymentDate,
            onChanged: viewModel.setNextPaymentDate,
          ),
          gap,
          DropdownButtonFormField<int?>(
            initialValue: form.categoryId,
            decoration: const InputDecoration(labelText: 'Kategori'),
            items: [
              const DropdownMenuItem(
                value: null,
                child: Text('Tanpa Kategori'),
              ),
              for (final category in form.categories)
                DropdownMenuItem(
                  value: category.id,
                  child: Text(category.name),
                ),
            ],
            onChanged: viewModel.setCategory,
          ),
          gap,
          DropdownButtonFormField<int?>(
            // Ikut berubah saat siklus diganti (misalnya 7 → 3 untuk mingguan).
            initialValue: form.reminderDaysBefore,
            decoration: InputDecoration(
              labelText: 'Pengingat',
              helperText: form.billingPeriod == BillingPeriod.weekly
                  ? 'Siklus mingguan: paling lama 3 hari sebelum'
                  : null,
            ),
            items: [
              for (final days in form.reminderOptions)
                DropdownMenuItem(
                  value: days,
                  child: Text(days == null ? 'Mati' : '$days hari sebelum'),
                ),
            ],
            onChanged: viewModel.setReminderDays,
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: form.isSaving ? null : () => _save(viewModel),
            child: form.isSaving
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator.adaptive(strokeWidth: 2),
                  )
                : const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _save(SubscriptionFormViewModel viewModel) async {
    // US-02 AC1 dan AC3: kolom yang salah ditandai, data tidak disimpan.
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    final saved = await viewModel.save(
      name: _nameController.text,
      priceText: _priceController.text,
    );
    if (!mounted) return;
    if (saved) {
      // Daftar memakai Stream dari repository, jadi langganan baru langsung
      // tampil tanpa perlu dimuat ulang.
      context.pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menyimpan. Coba lagi.')),
      );
    }
  }
}

/// Kolom tanggal tagihan berikutnya; ketuk untuk membuka date picker adaptif.
class _PaymentDateField extends StatelessWidget {
  const _PaymentDateField({
    required this.value,
    required this.firstDate,
    required this.lastDate,
    required this.onChanged,
  });

  final DateTime? value;
  final DateTime firstDate;
  final DateTime lastDate;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    final value = this.value;

    // FormField dipakai supaya kolom ini ikut ditandai saat Form divalidasi.
    // Nilainya dibaca dari ViewModel, bukan dari state FormField.
    return FormField<DateTime>(
      validator: (_) => value == null ? 'Tanggal wajib dipilih' : null,
      builder: (field) => InkWell(
        onTap: () async {
          final picked = await showAdaptiveDatePicker(
            context: context,
            initialDate: value ?? firstDate,
            firstDate: firstDate,
            lastDate: lastDate,
          );
          if (picked != null) onChanged(picked);
        },
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: 'Ditagih berikutnya pada',
            helperText:
                'Tanggal tagihan berikutnya. Bisa dilihat di email tagihan '
                'atau menu langganan di aplikasi layanannya.',
            helperMaxLines: 3,
            suffixIcon: const Icon(Icons.calendar_today_outlined),
            // Pesan lama disembunyikan begitu tanggal sudah dipilih.
            errorText: value == null ? field.errorText : null,
          ),
          isEmpty: value == null,
          child: Text(value == null ? '' : formatDate(value)),
        ),
      ),
    );
  }
}
