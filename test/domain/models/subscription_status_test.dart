import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/domain/models/subscription_status.dart';

void main() {
  // BR-02, US-06: PAUSED, CANCELLED, EXPIRED tidak aktif; ACTIVE dan TRIAL
  // aktif.
  test('isInactive hanya untuk PAUSED, CANCELLED, EXPIRED', () {
    expect(
      {
        for (final status in SubscriptionStatus.values)
          status: status.isInactive,
      },
      {
        SubscriptionStatus.trial: false,
        SubscriptionStatus.active: false,
        SubscriptionStatus.paused: true,
        SubscriptionStatus.cancelled: true,
        SubscriptionStatus.expired: true,
      },
    );
  });
}
