import 'package:flutter/material.dart';

import '../../../utils/date_format.dart';
import '../../../utils/display_labels.dart';
import '../../core/widgets/adaptive_date_picker.dart';
import '../view_models/subscription_form_view_model.dart';
import 'date_quick_picks.dart';

/// Kolom tanggal mulai dan berakhir free trial di form (US-12 AC1, BR-06).
///
/// Nilai dan batas tanggal dibaca dari [form]; pilihan pengguna diteruskan
/// lewat [onStartChanged] dan [onEndChanged].
class TrialPeriodFields extends StatelessWidget {
  const TrialPeriodFields({
    super.key,
    required this.form,
    required this.onStartChanged,
    required this.onEndChanged,
  });

  final SubscriptionFormState form;
  final ValueChanged<DateTime> onStartChanged;
  final ValueChanged<DateTime> onEndChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _TrialDateField(
          label: 'Trial mulai',
          helperText:
              'Hari pertama trial, paling awal '
              '${formatDate(form.firstTrialStartDate)}.',
          value: form.trialStartDate,
          firstDate: form.firstTrialStartDate,
          lastDate: form.lastTrialStartDate,
          isValid: true,
          onChanged: onStartChanged,
        ),
        const SizedBox(height: 16),
        _TrialDateField(
          label: 'Trial berakhir',
          helperText:
              'Hari terakhir sebelum tertagih, paling lambat '
              '${formatDate(form.lastTrialEndDate)}.',
          value: form.trialEndDate,
          firstDate: form.firstTrialEndDate,
          lastDate: form.lastTrialEndDate,
          // US-12 AC5: tanggal berakhir tidak boleh sebelum tanggal mulai.
          isValid: form.isTrialPeriodValid,
          invalidText: 'Tanggal berakhir tidak boleh sebelum tanggal mulai',
          onChanged: onEndChanged,
        ),
        // Tugas 7.5 R2: dihitung dari tanggal mulai, bukan dari hari ini.
        DateQuickPicks(
          picks: form.trialEndQuickPicks,
          label: (days) => '$days hari',
          onSelected: onEndChanged,
        ),
      ],
    );
  }
}

/// Pengganti pilihan pengingat untuk trial: pengingat trial selalu H-2 dan
/// H-0 pukul 09.00 (BR-06), jadi tidak ada yang perlu dipilih.
class TrialReminderNote extends StatelessWidget {
  const TrialReminderNote({super.key, required this.reminderDaysBefore});

  /// Pengingat tagihan yang berlaku setelah trial dikonversi (BR-04).
  final int? reminderDaysBefore;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: const InputDecoration(
        labelText: 'Pengingat',
        prefixIcon: Icon(Icons.notifications_outlined),
      ),
      child: Text(
        'Otomatis 2 hari sebelum dan pada hari terakhir trial, pukul 09.00, '
        'berisi harga setelah trial. Setelah trial berakhir, pengingat '
        'tagihan: ${reminderLabel(reminderDaysBefore).toLowerCase()}.',
      ),
    );
  }
}

/// Kolom tanggal trial; ketuk untuk membuka date picker adaptif.
class _TrialDateField extends StatelessWidget {
  const _TrialDateField({
    required this.label,
    required this.helperText,
    required this.value,
    required this.firstDate,
    required this.lastDate,
    required this.isValid,
    required this.onChanged,
    this.invalidText,
  });

  final String label;
  final String helperText;
  final DateTime? value;
  final DateTime firstDate;
  final DateTime lastDate;

  /// `false` bila [value] bertentangan dengan kolom lain; [invalidText]
  /// tampil saat Form divalidasi.
  final bool isValid;
  final String? invalidText;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    final value = this.value;

    // Seperti kolom tanggal tagihan: FormField dipakai supaya kolom ikut
    // ditandai saat Form divalidasi, nilainya dibaca dari ViewModel.
    return FormField<DateTime>(
      validator: (_) {
        if (value == null) return 'Tanggal wajib dipilih';
        return isValid ? null : invalidText;
      },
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
            labelText: label,
            helperText: helperText,
            helperMaxLines: 2,
            suffixIcon: const Icon(Icons.event_outlined),
            // Pesan lama disembunyikan begitu masalahnya sudah diperbaiki.
            errorText: value != null && isValid ? null : field.errorText,
          ),
          isEmpty: value == null,
          child: Text(value == null ? '' : formatDate(value)),
        ),
      ),
    );
  }
}
