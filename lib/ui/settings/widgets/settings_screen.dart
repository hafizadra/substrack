import 'package:flutter/material.dart';

/// Tab Pengaturan. Isi diisi di tugas 6.4.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: const Center(child: Text('Pengaturan akan tampil di sini.')),
    );
  }
}
