import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:subscription_tracker/data/services/reminder_messages.dart';
import 'package:subscription_tracker/domain/logic/reminder_planner.dart';
import 'package:subscription_tracker/domain/models/billing_period.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';

import '../../fakes/fake_subscription_repository.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  PlannedReminder reminder(ReminderSlot slot, DateTime date, int amountIdr) =>
      PlannedReminder(
        subscriptionId: 1,
        slot: slot,
        date: date,
        amountIdr: amountIdr,
      );

  group('pengingat tagihan', () {
    final netflix = testSubscription(
      name: 'Netflix',
      priceIdr: 54990,
      nextPaymentDate: DateTime.utc(2026, 12, 12),
    );

    test('H-3: nama, sisa hari, nominal, dan tanggal tagihan', () {
      // US-04 AC1, BR-12.
      final message = reminderMessage(
        netflix,
        reminder(ReminderSlot.billing, DateTime.utc(2026, 12, 9), 54990),
      );

      expect(message.title, 'Tagihan Netflix 3 hari lagi');
      expect(message.body, 'Rp54.990 akan ditagih pada 12 Des 2026.');
    });

    test('H-7: sisa hari mengikuti tanggal pengingat', () {
      // BR-04.
      final message = reminderMessage(
        netflix,
        reminder(ReminderSlot.billing, DateTime.utc(2026, 12, 5), 54990),
      );

      expect(message.title, 'Tagihan Netflix 7 hari lagi');
    });

    test('H-1: "besok"', () {
      // BR-04.
      final message = reminderMessage(
        netflix,
        reminder(ReminderSlot.billing, DateTime.utc(2026, 12, 11), 54990),
      );

      expect(message.title, 'Tagihan Netflix besok');
      expect(message.body, 'Rp54.990 akan ditagih pada 12 Des 2026.');
    });
  });

  group('pengingat trial', () {
    final trial = testSubscription(
      name: 'Netflix',
      status: SubscriptionStatus.trial,
      billingPeriod: BillingPeriod.yearly,
      nextPaymentDate: DateTime.utc(2026, 12, 14),
      trialStartDate: DateTime.utc(2026, 11, 14),
      trialEndDate: DateTime.utc(2026, 12, 14),
      priceAfterTrialIdr: 549000,
    );

    test('H-2: tanggal berakhir dan harga setelah trial per siklus', () {
      // US-12 AC2, BR-06.
      final message = reminderMessage(
        trial,
        reminder(
          ReminderSlot.trialTwoDaysBefore,
          DateTime.utc(2026, 12, 12),
          549000,
        ),
      );

      expect(message.title, 'Trial Netflix berakhir 2 hari lagi');
      expect(
        message.body,
        'Mulai 14 Des 2026 ditagih Rp549.000 / tahun. '
        'Batalkan sebelum itu bila tidak ingin lanjut.',
      );
    });

    test('H-0: hari terakhir dengan harga setelah trial per siklus', () {
      // US-12 AC2, BR-06.
      final message = reminderMessage(
        trial,
        reminder(ReminderSlot.trialLastDay, DateTime.utc(2026, 12, 14), 549000),
      );

      expect(message.title, 'Trial Netflix berakhir hari ini');
      expect(
        message.body,
        'Batalkan hari ini bila tidak ingin ditagih Rp549.000 / tahun.',
      );
    });
  });
}
