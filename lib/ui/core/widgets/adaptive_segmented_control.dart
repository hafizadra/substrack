import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Satu pilihan di [AdaptiveSegmentedControl].
typedef Segment<T> = ({T value, String label});

/// Pilihan tunggal berbentuk segmen yang memenuhi lebar:
/// `CupertinoSlidingSegmentedControl` di iOS, `SegmentedButton` Material 3 di
/// platform lain. [onChanged] `null` menonaktifkan semua segmen.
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
              s.value: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(s.label),
              ),
          },
        ),
      ),
      _ => SegmentedButton<T>(
        expandedInsets: EdgeInsets.zero,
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
