import 'package:flutter/material.dart';

/// Tab Langganan. Isi diisi di tugas 3.1.
class SubscriptionListScreen extends StatelessWidget {
  const SubscriptionListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Langganan')),
      body: const Center(child: Text('Daftar langganan akan tampil di sini.')),
    );
  }
}
