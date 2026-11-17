/// Status langganan (BR-02, BR-06, BR-09).
enum SubscriptionStatus {
  trial,
  active,
  paused,
  cancelled,
  expired;

  /// `true` untuk PAUSED, CANCELLED, EXPIRED: tidak ditagih, tidak
  /// diingatkan (BR-02), dan hanya bisa dilihat dan dihapus (US-06).
  bool get isInactive => switch (this) {
    SubscriptionStatus.paused ||
    SubscriptionStatus.cancelled ||
    SubscriptionStatus.expired => true,
    SubscriptionStatus.trial || SubscriptionStatus.active => false,
  };
}
