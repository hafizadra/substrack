import '../../domain/logic/reminder_planner.dart';
import '../../domain/models/subscription.dart';
import '../../utils/currency_format.dart';
import '../../utils/date_format.dart';
import '../../utils/display_labels.dart';

/// Judul dan isi notifikasi untuk [reminder] milik [subscription]
/// (US-04 AC1, US-12 AC2). Nominal diambil dari `reminder.amountIdr`, jadi
/// pengingat trial memakai harga setelah trial.
({String title, String body}) reminderMessage(
  Subscription subscription,
  PlannedReminder reminder,
) {
  final name = subscription.name;
  final price = formatIdr(reminder.amountIdr);
  final perPeriod = '$price ${subscription.billingPeriod.perLabel}';
  switch (reminder.slot) {
    case ReminderSlot.billing:
      final dueDate = subscription.nextPaymentDate;
      // Selisih dihitung dari tanggal, bukan reminderDaysBefore, supaya teks
      // selalu cocok dengan tanggal notifikasinya. Keduanya UTC dateOnly.
      final days = dueDate.difference(reminder.date).inDays;
      final when = days == 1 ? 'besok' : '$days hari lagi';
      return (
        title: 'Tagihan $name $when',
        body: '$price akan ditagih pada ${formatDate(dueDate)}.',
      );
    case ReminderSlot.trialTwoDaysBefore:
      final endDate = formatDate(reminder.date.add(const Duration(days: 2)));
      return (
        title: 'Trial $name berakhir 2 hari lagi',
        body:
            'Mulai $endDate ditagih $perPeriod. '
            'Batalkan sebelum itu bila tidak ingin lanjut.',
      );
    case ReminderSlot.trialLastDay:
      return (
        title: 'Trial $name berakhir hari ini',
        body: 'Batalkan hari ini bila tidak ingin ditagih $perPeriod.',
      );
  }
}
