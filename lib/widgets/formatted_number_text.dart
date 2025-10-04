import 'package:flutter/material.dart';
import '../utils/number_formatter.dart';

class FormattedNumberText extends StatelessWidget {
  final num number;
  final TextStyle? style;
  final bool isCurrency;
  final int decimalDigits;

  const FormattedNumberText(
    this.number, {
    this.style,
    this.isCurrency = false,
    this.decimalDigits = 2,
    super.key
  });

  @override
  Widget build(BuildContext context) {
    String text;

    if (isCurrency) {
      text = NumberFormatter.formatCurrency(
        number.toDouble(),
        decimalDigits: decimalDigits,
      );
    } else if (number is int) {
      text = NumberFormatter.formatInt(number.toInt());
    } else {
      text = NumberFormatter.formatDouble(
        number.toDouble(),
        decimalDigits: decimalDigits,
      );
    }

    return Text(text, style: style ?? const TextStyle(fontSize: 16));
  }
}
