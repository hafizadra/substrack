// Contoh body langganan dari `substrack-api`, disalin persis (tugas B.3.2).
//
// Sumber: substrack-api commit 8a3779d997b522c63a9c5c495e6421ace0a89ce3,
// src/main/java/com/hafizadra/substrack/api/subscription/SubscriptionExamples.java
// (konstanta BULANAN, TRIAL, TAHUNAN, UBAH). Di server, OpenApiDocsTest
// mengirim setiap contoh ke server dan memastikan semuanya diterima. Bila
// file itu berubah, salin ulang dan perbarui hash di atas.

/// ACTIVE bulanan. Tanpa clientRef.
const exampleBulanan = '''
{
  "name": "Netflix",
  "priceIdr": 54990,
  "billingPeriod": "MONTHLY",
  "billingDay": 12,
  "nextPaymentDate": "2026-12-12",
  "status": "ACTIVE",
  "statusChangedAt": "2026-12-08",
  "categoryId": 1,
  "catalogServiceId": 1,
  "reminderDaysBefore": 3
}''';

/// BR-06: TRIAL wajib ketiga kolom trial, dan priceIdr = priceAfterTrialIdr.
const exampleTrial = '''
{
  "name": "Spotify",
  "priceIdr": 59990,
  "billingPeriod": "MONTHLY",
  "billingDay": 31,
  "nextPaymentDate": "2026-12-31",
  "status": "TRIAL",
  "statusChangedAt": "2026-12-01",
  "categoryId": 2,
  "catalogServiceId": 9,
  "reminderDaysBefore": 3,
  "trialStartDate": "2026-12-01",
  "trialEndDate": "2026-12-31",
  "priceAfterTrialIdr": 59990
}''';

/// BR-03: YEARLY wajib billingMonth. Pengingat 7 hari boleh karena bukan
/// WEEKLY (BR-04).
const exampleTahunan = '''
{
  "name": "Google One",
  "priceIdr": 269000,
  "billingPeriod": "YEARLY",
  "billingDay": 15,
  "billingMonth": 3,
  "nextPaymentDate": "2027-03-15",
  "status": "ACTIVE",
  "statusChangedAt": "2026-12-08",
  "categoryId": 4,
  "catalogServiceId": 19,
  "reminderDaysBefore": 7
}''';

/// Body lengkap PUT: harga Netflix naik.
const exampleUbah = '''
{
  "name": "Netflix",
  "priceIdr": 65990,
  "billingPeriod": "MONTHLY",
  "billingDay": 12,
  "nextPaymentDate": "2026-12-12",
  "status": "ACTIVE",
  "statusChangedAt": "2026-12-08",
  "categoryId": 1,
  "catalogServiceId": 1,
  "reminderDaysBefore": 3,
  "version": 0
}''';

/// Tiga contoh body POST.
const createExamples = {
  'BULANAN': exampleBulanan,
  'TRIAL': exampleTrial,
  'TAHUNAN': exampleTahunan,
};
