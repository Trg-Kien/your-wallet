import 'package:flutter/services.dart';

/// Định dạng số tiền nhập vào theo chuẩn `1.000.000 đ` và hỗ trợ đọc lại số nguyên.
class CurrencyInputFormatter extends TextInputFormatter {
  final bool allowNegative;

  const CurrencyInputFormatter({this.allowNegative = false});

  static String formatInt(int amount, {bool showZero = false}) {
    if (amount == 0) return showZero ? '0 đ' : '';
    final prefix = amount < 0 ? '-' : '';
    return '$prefix${_groupThousands(amount.abs().toString())} đ';
  }

  static int? parseInt(String text) {
    final trimmed = text.trim();
    final isNegative = trimmed.startsWith('-');
    final digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;
    final value = int.tryParse(digits);
    if (value == null) return null;
    return isNegative ? -value : value;
  }

  static String _groupThousands(String digits) {
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      final reverseIndex = digits.length - i;
      buffer.write(digits[i]);
      if (reverseIndex > 1 && reverseIndex % 3 == 1) {
        buffer.write('.');
      }
    }
    return buffer.toString();
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final isNegative =
        allowNegative && newValue.text.trimLeft().startsWith('-');
    var digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');

    // Nếu người dùng bấm backspace ngay sau chữ " đ", xóa luôn chữ số cuối
    if (oldValue.text.endsWith(' đ') &&
        newValue.text.length < oldValue.text.length &&
        digits == oldValue.text.replaceAll(RegExp(r'[^0-9]'), '')) {
      if (digits.isNotEmpty) {
        digits = digits.substring(0, digits.length - 1);
      }
    }

    if (digits.isEmpty) {
      if (isNegative) {
        return const TextEditingValue(
          text: '-',
          selection: TextSelection.collapsed(offset: 1),
        );
      }
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    // Bỏ số 0 dư ở đầu (trừ khi chỉ có 1 số 0)
    digits = digits.replaceFirst(RegExp(r'^0+'), '');
    if (digits.isEmpty) {
      if (allowNegative) {
        const text = '0 đ';
        return const TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: 1),
        );
      }
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final grouped = _groupThousands(digits);
    final prefix = isNegative ? '-' : '';
    final formatted = '$prefix$grouped đ';

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: prefix.length + grouped.length),
    );
  }
}
