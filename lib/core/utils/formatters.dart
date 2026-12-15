abstract final class Formatters {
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

  static const List<String> _months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static String date(DateTime date) =>
      '${date.day} ${_months[date.month - 1]} ${date.year}';

  static String dateTime(DateTime date) =>
      '${Formatters.date(date)}, '
      '${date.hour.toString().padLeft(2, '0')}:'
      '${date.minute.toString().padLeft(2, '0')}';

  static String apiDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
