import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/data/database/app_database.dart';
import 'package:subscription_tracker/data/providers.dart';
import 'package:subscription_tracker/data/repositories/local_category_repository.dart';
import 'package:subscription_tracker/data/repositories/local_subscription_repository.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test('provider repository memakai implementasi lokal tahap 1', () {
    expect(
      container.read(subscriptionRepositoryProvider),
      isA<LocalSubscriptionRepository>(),
    );
    expect(
      container.read(categoryRepositoryProvider),
      isA<LocalCategoryRepository>(),
    );
  });

  test('repository membaca database dari appDatabaseProvider', () async {
    final categories = await container
        .read(categoryRepositoryProvider)
        .getAll();
    final subscriptions = await container
        .read(subscriptionRepositoryProvider)
        .watchAll()
        .first;

    expect(categories, hasLength(6));
    expect(subscriptions, isEmpty);
  });

  test('repository yang sama dipakai ulang (keepAlive)', () {
    final first = container.read(categoryRepositoryProvider);
    final second = container.read(categoryRepositoryProvider);

    expect(identical(first, second), isTrue);
  });
}
