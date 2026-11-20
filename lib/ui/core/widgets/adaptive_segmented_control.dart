import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Satu pilihan di [AdaptiveSegmentedControl].
typedef Segment<T> = ({T value, String label});

/// Pilihan tunggal berbentuk segmen yang memenuhi lebar:
/// `CupertinoSlidingSegmentedControl` di iOS, `SegmentedButton` Material 3 di
/// platform lain. [onChanged] `null` menonaktifkan semua segmen.
///
/// Tiap segmen bisa diketuk setinggi minimal 48 dp di kedua platform
/// (NFR-04).
class AdaptiveSegmentedControl<T extends Object> extends StatelessWidget {
  const AdaptiveSegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
  });

  final List<Segment<T>> segments;
  final T selected;
  final ValueChanged<T>? onChanged;

  /// Tinggi minimal kontrol: segmen 48 dp ditambah bingkai Cupertino 2 dp di
  /// atas dan bawah. Dipakai juga untuk `PreferredSize` di AppBar.
  static const double height = 52;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    return switch (Theme.of(context).platform) {
      TargetPlatform.iOS || TargetPlatform.macOS => SizedBox(
        width: double.infinity,
        child: CupertinoSlidingSegmentedControl<T>(
          groupValue: selected,
          disabledChildren: onChanged == null
              ? {for (final s in segments) s.value}
              : const {},
          onValueChanged: (value) {
            if (value != null) onChanged?.call(value);
          },
          children: {
            for (final s in segments)
              // Segmen Cupertino bawaan hanya ~31 dp; tinggi minimal 48 dp
              // memperbesar area sentuhnya (NFR-04).
              s.value: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Center(
                  child: Text(s.label, textAlign: TextAlign.center),
                ),
              ),
          },
        ),
      ),
      _ => SegmentedButton<T>(
        expandedInsets: EdgeInsets.zero,
        // Tanpa ikon centang, supaya label tidak pecah dua baris saat ukuran
        // huruf sistem dibesarkan. Segmen terpilih tetap ditandai warna.
        showSelectedIcon: false,
        segments: [
          for (final s in segments)
            ButtonSegment(value: s.value, label: Text(s.label)),
        ],
        selected: {selected},
        onSelectionChanged: onChanged == null
            ? null
            : (selection) => onChanged(selection.single),
      ),
    };
  }
}
