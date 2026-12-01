/// Pemformatan angka, harga, dan satuan untuk tampilan.
abstract final class Formatters {
  /// Mengubah angka menjadi format Rupiah tanpa desimal, misalnya `Rp 7.500.000`.
  static String rupiah(double amount) {
    final rounded = amount.round();
    final isNegative = rounded < 0;
    final digits = rounded.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }
    return '${isNegative ? '-' : ''}Rp $buffer';
  }

  /// Menampilkan berat dalam gram atau kilogram jika >= 1000 g.
  static String weight(double grams) {
    if (grams >= 1000) {
      final kg = grams / 1000;
      final formatted = kg == kg.roundToDouble()
          ? kg.toStringAsFixed(0)
          : kg
                .toStringAsFixed(2)
                .replaceFirst(RegExp(r'0+$'), '')
                .replaceAll('.', ',');
      return '$formatted kg';
    }
    return '${grams.round()} g';
  }
}
