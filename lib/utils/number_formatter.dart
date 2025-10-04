class NumberFormatter {
  static String formatCurrency(double value, {int decimalDigits = 2}) {
    if (value >= 1e12) {
      return '\$${(value / 1e12).toStringAsFixed(decimalDigits)}T';
    } else if (value >= 1e9) {
      return '\$${(value / 1e9).toStringAsFixed(decimalDigits)}B';
    } else if (value >= 1e6) {
      return '\$${(value / 1e6).toStringAsFixed(decimalDigits)}M';
    } else if (value >= 1e3) {
      return '\$${(value / 1e3).toStringAsFixed(decimalDigits)}K';
    } else {
      return '\$${value.toStringAsFixed(decimalDigits)}';
    }
  }

  static String formatDouble(double value, {int decimalDigits = 2}) {
    final formatted = value.toStringAsFixed(decimalDigits);
    return _addCommas(formatted);
  }

  static String formatInt(int value) {
    return _addCommas(value.toString());
  }

  static String _addCommas(String number) {
    if (number.contains('.')) {
      final parts = number.split('.');
      return '${_addCommasToInteger(parts[0])}.${parts[1]}';
    } else {
      return _addCommasToInteger(number);
    }
  }

  static String _addCommasToInteger(String number) {
    final reversed = number.split('').reversed.join('');
    final chunks = <String>[];

    for (int i = 0; i < reversed.length; i += 3) {
      final end = (i + 3 < reversed.length) ? i + 3 : reversed.length;
      chunks.add(reversed.substring(i, end));
    }

    return chunks.join(',').split('').reversed.join('');
  }
}
