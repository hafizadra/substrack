import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/domain/date_only.dart';
import 'package:subscription_tracker/ui/core/today_provider.dart';

void main() {
  test('todayProvider memberi tanggal lokal hari ini tanpa jam', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final before = dateOnly(DateTime.now());
    final today = container.read(todayProvider);
    final after = dateOnly(DateTime.now());

    expect(isDateOnly(today), isTrue);
    // Bisa berbeda satu hari bila test berjalan tepat saat tengah malam.
    expect(today == before || today == after, isTrue);
  });
}
