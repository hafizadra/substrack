import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/domain/date_only.dart';
import 'package:subscription_tracker/ui/core/today_provider.dart';

import '../../helpers/test_providers.dart';

void main() {
  test('todayProvider memberi tanggal lokal hari ini tanpa jam', () {
    final container = createTestContainer();
    addTearDown(container.dispose);

    final before = dateOnly(DateTime.now());
    final today = container.read(todayProvider);
    final after = dateOnly(DateTime.now());

    expect(isDateOnly(today), isTrue);
    // Bisa berbeda satu hari bila test berjalan tepat saat tengah malam.
    expect(today == before || today == after, isTrue);
  });
}
