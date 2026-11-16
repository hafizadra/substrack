import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/main.dart';

void main() {
  testWidgets('aplikasi tampil dengan judul', (tester) async {
    await tester.pumpWidget(const SubscriptionTrackerApp());

    expect(find.text('Subscription Tracker'), findsOneWidget);
  });
}
