import 'package:flutter/material.dart';

/// Tab Dashboard. Isi diisi di fase 4 (US-07).
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      body: const Center(
        child: Text('Ringkasan pengeluaran akan tampil di sini.'),
      ),
    );
  }
}
