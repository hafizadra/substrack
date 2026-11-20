import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/services/settings_service.dart';
import 'package:subscription_tracker/ui/settings/view_models/default_reminder_view_model.dart';

import '../../fakes/fake_settings_service.dart';
import '../../helpers/test_providers.dart';

void main() {
  late ProviderContainer container;

  tearDown(() => container.dispose());

  /// Container dengan shared_preferences palsu berisi [prefs].
  ProviderContainer createContainer({
    Map<String, Object> prefs = const {},
    SettingsService? settings,
  }) {
    container = createTestContainer(
      sharedPreferences: prefs,
      overrides: [
        if (settings != null)
          settingsServiceProvider.overrideWithValue(settings),
      ],
      retry: (_, _) => null,
    );
    // Menjaga provider autoDispose tetap hidup selama test.
    container.listen(defaultReminderViewModelProvider, (_, _) {});
    return container;
  }

  DefaultReminderViewModel viewModel() =>
      container.read(defaultReminderViewModelProvider.notifier);

  // BR-04: bawaan 3 hari bila belum pernah diatur.
  test('belum diatur → 3', () async {
    createContainer();

    expect(await container.read(defaultReminderViewModelProvider.future), 3);
  });

  test('memuat nilai tersimpan; 0 = mati', () async {
    createContainer(prefs: {SettingsService.defaultReminderDaysKey: 0});

    expect(
      await container.read(defaultReminderViewModelProvider.future),
      isNull,
    );
  });

  test('select menyimpan dan menjadi state baru', () async {
    createContainer();
    await container.read(defaultReminderViewModelProvider.future);

    expect(await viewModel().select(7), isTrue);
    expect(container.read(defaultReminderViewModelProvider).value, 7);
    expect(
      await container.read(settingsServiceProvider).defaultReminderDays(),
      7,
    );

    expect(await viewModel().select(null), isTrue);
    expect(container.read(defaultReminderViewModelProvider).value, isNull);
    expect(
      await container.read(settingsServiceProvider).defaultReminderDays(),
      isNull,
    );
  });

  test('gagal menyimpan → false dan pilihan lama kembali', () async {
    final settings = FakeSettingsService(days: 1)
      ..saveError = StateError('disk penuh');
    createContainer(settings: settings);
    await container.read(defaultReminderViewModelProvider.future);

    expect(await viewModel().select(7), isFalse);
    expect(container.read(defaultReminderViewModelProvider).value, 1);
    expect(settings.days, 1);
  });

  // Tugas 7.1: tombol "Coba lagi" di layar Pengaturan.
  test('gagal dibaca → error; retry membaca ulang', () async {
    final settings = FakeSettingsService(days: 7)
      ..readError = StateError('shared_preferences rusak');
    createContainer(settings: settings);
    await expectLater(
      container.read(defaultReminderViewModelProvider.future),
      throwsStateError,
    );

    settings.readError = null;
    viewModel().retry();

    expect(await container.read(defaultReminderViewModelProvider.future), 7);
  });
}
