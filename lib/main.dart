import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  runApp(const ProviderScope(child: SubscriptionTrackerApp()));
}

/// Placeholder sementara; diganti `app.dart` di tugas 0.3.
class SubscriptionTrackerApp extends StatelessWidget {
  const SubscriptionTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Subscription Tracker',
      home: Scaffold(body: Center(child: Text('Subscription Tracker'))),
    );
  }
}
