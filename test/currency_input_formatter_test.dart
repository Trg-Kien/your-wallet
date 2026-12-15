import 'package:chi_tieu/utils/currency_input_formatter.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const formatter = CurrencyInputFormatter();

  group('CurrencyInputFormatter', () {
    test('formats integers into 1.000.000 đ', () {
      expect(CurrencyInputFormatter.formatInt(0), '');
      expect(CurrencyInputFormatter.formatInt(500), '500 đ');
      expect(CurrencyInputFormatter.formatInt(50000), '50.000 đ');
      expect(CurrencyInputFormatter.formatInt(1000000), '1.000.000 đ');
    });

    test('parses formatted strings back to int', () {
      expect(CurrencyInputFormatter.parseInt(''), isNull);
      expect(CurrencyInputFormatter.parseInt('50.000 đ'), 50000);
      expect(CurrencyInputFormatter.parseInt('1.000.000 đ'), 1000000);
    });

    test('formats user typing and keeps cursor before đ', () {
      const oldVal = TextEditingValue(
        text: '50.000 đ',
        selection: TextSelection.collapsed(offset: 6),
      );
      const newVal = TextEditingValue(
        text: '50.0000 đ',
        selection: TextSelection.collapsed(offset: 7),
      );

      final result = formatter.formatEditUpdate(oldVal, newVal);
      expect(result.text, '500.000 đ');
      expect(result.selection.baseOffset, 7);
    });

    test('deletes last digit when backspace hits đ suffix', () {
      const oldVal = TextEditingValue(
        text: '50.000 đ',
        selection: TextSelection.collapsed(offset: 8),
      );
      const newVal = TextEditingValue(
        text: '50.000 ',
        selection: TextSelection.collapsed(offset: 7),
      );

      final result = formatter.formatEditUpdate(oldVal, newVal);
      expect(result.text, '5.000 đ');
      expect(result.selection.baseOffset, 5);
    });
  });
}
