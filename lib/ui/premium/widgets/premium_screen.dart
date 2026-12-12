import 'package:flutter/material.dart';

import '../../../domain/models/premium_plan.dart';
import '../../../utils/currency_format.dart';
import '../../core/widgets/adaptive_segmented_control.dart';
import 'premium_demo_dialog.dart';

/// Halaman Upgrade SubsTrack Premium (tugas P.2, requirements.md bagian 6):
/// keunggulan Premium, keterangan paket Gratis, pilihan harga, dan tombol
/// "Upgrade" yang hanya membuka [PremiumDemoDialog].
///
/// Prototipe untuk presentasi model freemium: tidak ada pembayaran, tidak
/// ada request ke server, dan tidak ada pembatasan paket Gratis.
///
/// Tanpa ViewModel (architecture.md 7.3): paket yang dipilih hanya keadaan
/// tampilan sementara yang tidak dimuat, tidak disimpan, dan tidak dikirim.
class PremiumScreen extends StatefulWidget {
  const PremiumScreen({super.key});

  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  PremiumPlan _plan = PremiumPlan.monthly;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('SubsTrack Premium')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Lebih leluasa dengan Premium',
              style: textTheme.headlineSmall,
            ),
          ),
          const SizedBox(height: 8),
          const _FeatureList(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Text(
              'Paket Gratis tetap berisi semua fitur inti: catat langganan '
              'dan free trial, pengingat, dashboard, serta cadangan data di '
              'server untuk satu perangkat.',
              style: textTheme.bodyMedium,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text('Pilih paket', style: textTheme.titleMedium),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: AdaptiveSegmentedControl<PremiumPlan>(
              segments: [
                for (final plan in PremiumPlan.values)
                  (value: plan, label: plan.label),
              ],
              selected: _plan,
              onChanged: (plan) => setState(() => _plan = plan),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              premiumPriceText(_plan),
              style: textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () => showPremiumDemoDialog(context),
              child: const Text('Upgrade'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Teks harga paket, misalnya "Rp12.900 per bulan".
String premiumPriceText(PremiumPlan plan) =>
    '${formatIdr(plan.priceIdr)} per ${plan.period}';

/// Keunggulan Premium dari tabel paket di requirements.md bagian 6.
class _FeatureList extends StatelessWidget {
  const _FeatureList();

  static const _features = [
    (
      icon: Icons.devices_outlined,
      text: 'Sinkronisasi aktif di beberapa perangkat sekaligus',
    ),
    (icon: Icons.file_download_outlined, text: 'Ekspor PDF/CSV'),
    (icon: Icons.pie_chart_outline, text: 'Analisis per kategori'),
  ];

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Column(
      children: [
        for (final feature in _features)
          ListTile(
            // Ikon hanya hiasan; teksnya sudah dibacakan.
            leading: ExcludeSemantics(child: Icon(feature.icon, color: color)),
            title: Text(feature.text),
          ),
      ],
    );
  }
}
