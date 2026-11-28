import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/billing_period.dart';
import '../../../utils/currency_format.dart';
import '../../../utils/date_format.dart';
import '../../../utils/thousands_separator_input_formatter.dart';
import '../../../utils/display_labels.dart';
import '../../core/widgets/adaptive_date_picker.dart';
import '../../core/widgets/state_views.dart';
import '../view_models/subscription_form_view_model.dart';
import 'subscription_not_found_view.dart';
import 'date_quick_picks.dart';
import 'trial_period_fields.dart';
import 'trial_toggle_row.dart';

/// Form tambah langganan (US-02), dibuka dari tombol + di daftar, atau form
/// ubah (US-05 AC1) bila [id] diisi, dibuka dari tombol Ubah di detail.
class SubscriptionFormScreen extends ConsumerStatefulWidget {
  const SubscriptionFormScreen({super.key, this.id});

  /// `null` = tambah langganan baru.
  final int? id;

  @override
  ConsumerState<SubscriptionFormScreen> createState() =>
      _SubscriptionFormScreenState();
}

class _SubscriptionFormScreenState
    extends ConsumerState<SubscriptionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();

  /// `true` setelah controller diisi dari data lama (mode ubah).
  var _filled = false;

  @override
  void initState() {
    super.initState();
    // Controller diisi sekali saat data pertama tiba. listenManual tidak
    // membangun ulang widget, jadi teks yang sedang diketik tidak tertimpa
    // saat state berubah lagi (misalnya ganti siklus atau sedang menyimpan).
    ref.listenManual(subscriptionFormViewModelProvider(widget.id), (_, next) {
      final form = next.value;
      if (_filled || form == null) return;
      _nameController.text = form.initialName;
      _priceController.text = form.initialPriceText;
      _filled = true;
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = subscriptionFormViewModelProvider(widget.id);
    final form = ref.watch(provider);
    final viewModel = ref.read(provider.notifier);
    final isEditing = widget.id != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Ubah langganan' : 'Tambah langganan'),
      ),
      body: form.when(
        data: (form) => switch (form) {
          null => const SubscriptionNotFoundView(),
          SubscriptionFormState(isInactiveLocked: true) => const EmptyView(
            icon: Icons.edit_off_outlined,
            title: 'Langganan tidak aktif tidak bisa diubah',
          ),
          _ => _buildForm(form, viewModel),
        },
        error: (_, _) => ErrorView(
          message: isEditing
              ? 'Gagal memuat langganan'
              : 'Gagal memuat kategori',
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
          // US-12 AC1, tugas 7.5 R1: elemen pertama form supaya terbaca
          // sebagai jenis langganan. Di mode ubah terkunci mengikuti status
          // asli: ACTIVE ↔ TRIAL tidak diganti lewat form.
          TrialToggleRow(
            isTrial: form.isTrial,
            onChanged: form.isEditing ? null : viewModel.setTrial,
          ),
          gap,
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: 'Nama langganan'),
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            validator: validateSubscriptionName,
          ),
          TextFormField(
            controller: _priceController,
            // "Rp" tetap di dalam field; parseIdr menolak awalan "Rp".
            // Untuk trial, harga ini juga disimpan sebagai priceIdr (BR-06).
            decoration: InputDecoration(
              labelText: form.isTrial
                  ? 'Harga setelah trial'
                  : 'Biaya per siklus',
              prefixText: 'Rp',
              hintText: '54.990',
            ),
            keyboardType: TextInputType.number,
            // Titik ribuan dipasang saat mengetik: 400000 → 400.000.
            inputFormatters: const [ThousandsSeparatorInputFormatter()],
            validator: validateIdr,
          ),
          if (form.isTrial) ...[
            gap,
            TrialPeriodFields(
              form: form,
              onStartChanged: viewModel.setTrialStartDate,
              onEndChanged: viewModel.setTrialEndDate,
            ),
          ],
          gap,
          // isExpanded: pilihan panjang terpotong, tidak meluber, saat ukuran
          // huruf sistem dibesarkan. Berlaku untuk ketiga dropdown di form.
          DropdownButtonFormField<BillingPeriod>(
            isExpanded: true,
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
          // Trial: tanggal tagihan diturunkan dari tanggal berakhir (BR-06).
          if (!form.isTrial) ...[
            gap,
            _PaymentDateField(
              value: form.nextPaymentDate,
              firstDate: form.firstPaymentDate,
              lastDate: form.lastPaymentDate,
              needsRepick: form.paymentDateNeedsRepick,
              onChanged: viewModel.setNextPaymentDate,
            ),
            DateQuickPicks(
              picks: form.paymentQuickPicks,
              label: (days) => '$days hari lagi',
              onSelected: viewModel.setNextPaymentDate,
            ),
          ],
          gap,
          DropdownButtonFormField<int?>(
            isExpanded: true,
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
          // BR-06: pengingat trial selalu aktif, jadi dijelaskan, bukan dipilih.
          if (form.isTrial)
            TrialReminderNote(reminderDaysBefore: form.reminderDaysBefore)
          else
            DropdownButtonFormField<int?>(
              isExpanded: true,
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
                    child: Text(reminderLabel(days)),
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
      // Daftar dan detail memakai Stream dari repository, jadi langganan
      // baru atau perubahannya langsung tampil tanpa perlu dimuat ulang.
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
    required this.needsRepick,
    required this.onChanged,
  });

  final DateTime? value;
  final DateTime firstDate;
  final DateTime lastDate;

  /// `true` bila tanggal dikosongkan karena siklus diganti (BR-13).
  final bool needsRepick;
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
            // Batas akhir mengikuti siklus (BR-13).
            helperText:
                'Paling lambat ${formatDate(lastDate)}. Bisa dilihat di email '
                'tagihan atau menu langganan di aplikasi layanannya.',
            helperMaxLines: 3,
            suffixIcon: const Icon(Icons.calendar_today_outlined),
            // Pesan lama disembunyikan begitu tanggal sudah dipilih.
            errorText: switch (value) {
              // Teks bantuan tertutup error, jadi batasnya disebut di sini.
              null when needsRepick =>
                'Siklus diganti. Pilih ulang tanggal, paling lambat '
                    '${formatDate(lastDate)}.',
              null => field.errorText,
              _ => null,
            },
          ),
          isEmpty: value == null,
          child: Text(value == null ? '' : formatDate(value)),
        ),
      ),
    );
  }
}
