import 'package:flutter/services.dart';

/// Memasang titik ribuan saat mengetik nominal: `400000` menjadi `400.000`.
///
/// Hanya digit yang dipertahankan; karakter lain (koma, huruf, minus, `Rp`)
/// dibuang. Nol di depan dibuang kecuali angkanya memang `0`. Hasilnya
/// selalu bisa dibaca `parseIdr` dan `validateIdr` (BR-08). Jumlah digit
/// tidak dibatasi; batas nominal tetap dicek `validateIdr`.
///
/// Kursor ditaruh setelah digit yang sama seperti sebelum diformat, jadi
/// tetap wajar saat menyisipkan atau menghapus di tengah angka.
class ThousandsSeparatorInputFormatter extends TextInputFormatter {
  const ThousandsSeparatorInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var text = newValue.text;
    var cursor = newValue.selection.isValid
        ? newValue.selection.end
        : text.length;

    // Backspace tepat di belakang titik: tanpa ini titik langsung dipasang
    // lagi dan kursor terasa macet, jadi hapus digit di kirinya.
    if (_isBackspaceOnSeparator(oldValue, newValue) && cursor > 0) {
      text = text.substring(0, cursor - 1) + text.substring(cursor);
      cursor--;
    }

    var digitsBeforeCursor = _countDigits(text.substring(0, cursor));
    var digits = text.replaceAll(RegExp(r'\D'), '');

    final withoutLeadingZeros = digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final removedZeros = digits.length - withoutLeadingZeros.length;
    digits = withoutLeadingZeros;
    digitsBeforeCursor = (digitsBeforeCursor - removedZeros).clamp(
      0,
      digits.length,
    );

    final formatted = _group(digits);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(
        offset: _offsetAfterDigits(formatted, digitsBeforeCursor),
      ),
    );
  }

  /// `true` bila perubahan dari [oldValue] ke [newValue] hanya menghapus
  /// satu titik di kiri kursor.
  static bool _isBackspaceOnSeparator(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final oldSelection = oldValue.selection;
    final newSelection = newValue.selection;
    if (!oldSelection.isValid || !oldSelection.isCollapsed) return false;
    if (!newSelection.isValid || !newSelection.isCollapsed) return false;

    final removedAt = newSelection.end;
    final old = oldValue.text;
    return oldSelection.end == removedAt + 1 &&
        removedAt < old.length &&
        old[removedAt] == '.' &&
        newValue.text ==
            old.substring(0, removedAt) + old.substring(removedAt + 1);
  }

  static int _countDigits(String text) =>
      text.replaceAll(RegExp(r'\D'), '').length;

  /// `"400000"` menjadi `"400.000"`.
  static String _group(String digits) {
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  /// Posisi tepat setelah digit ke-[digitCount] di [formatted].
  static int _offsetAfterDigits(String formatted, int digitCount) {
    if (digitCount == 0) return 0;
    var seen = 0;
    for (var i = 0; i < formatted.length; i++) {
      if (formatted[i] != '.') seen++;
      if (seen == digitCount) return i + 1;
    }
    return formatted.length;
  }
}
