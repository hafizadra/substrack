import '../api/subscription_dto.dart';

/// `true` bila isi data [a] dan [b] sama (tugas B.3.3, architecture.md
/// 7.4.4 no. 2): 15 kolom [SubscriptionDto.dataKeys], tanpa `remoteId`,
/// `clientRef`, `version`, dan timestamp. Operator `==` DTO tidak bisa
/// dipakai, karena ikut membandingkan `version`.
///
/// Nama dibandingkan setelah [javaTrim], seperti server menyimpannya (R4
/// no. 7). Tanpa ini, nama yang hanya beda karakter kontrol di ujungnya
/// dianggap konflik dan memunculkan pemberitahuan palsu.
///
/// [exact] = `true` membandingkan nama apa adanya; dipakai untuk menentukan
/// apakah isi jawaban server mengubah baris lokal (pengingat perlu
/// dijadwalkan ulang karena nama ikut tampil di notifikasi).
bool hasSameContent(
  SubscriptionDto a,
  SubscriptionDto b, {
  bool exact = false,
}) =>
    (exact ? a.name == b.name : javaTrim(a.name) == javaTrim(b.name)) &&
    a.priceIdr == b.priceIdr &&
    a.billingPeriod == b.billingPeriod &&
    a.billingDay == b.billingDay &&
    a.billingMonth == b.billingMonth &&
    a.nextPaymentDate == b.nextPaymentDate &&
    a.status == b.status &&
    a.statusChangedAt == b.statusChangedAt &&
    a.categoryId == b.categoryId &&
    a.catalogServiceId == b.catalogServiceId &&
    a.reminderDaysBefore == b.reminderDaysBefore &&
    a.trialStartDate == b.trialStartDate &&
    a.trialEndDate == b.trialEndDate &&
    a.priceAfterTrialIdr == b.priceAfterTrialIdr &&
    a.isConverted == b.isConverted;

/// `String.trim()` Java: membuang karakter ≤ U+0020 di kedua ujung. Berbeda
/// dengan `trim()` Dart, yang membuang spasi Unicode tetapi tidak semua
/// karakter kontrol.
String javaTrim(String value) {
  var start = 0;
  var end = value.length;
  while (start < end && value.codeUnitAt(start) <= 0x20) {
    start++;
  }
  while (end > start && value.codeUnitAt(end - 1) <= 0x20) {
    end--;
  }
  return value.substring(start, end);
}
