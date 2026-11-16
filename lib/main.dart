import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'app.dart';

Future<void> main() async {
  // Format angka dan tanggal (intl) memakai bahasa Indonesia secara bawaan (BR-12).
  Intl.defaultLocale = 'id_ID';
  await initializeDateFormatting('id_ID');

  runApp(const ProviderScope(child: SubscriptionTrackerApp()));
}
