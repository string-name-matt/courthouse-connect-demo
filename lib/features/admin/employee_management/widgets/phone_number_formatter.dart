import 'package:flutter/services.dart';

class PhoneNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final text =
        newValue.text.replaceAll(RegExp(r'\D'), ''); // Remove non-digits
    final buffer = StringBuffer();

    // Initial format: "(   ) ###-####"
    if (text.isEmpty) {
      return const TextEditingValue(
        text: '(   ) ###-####',
        selection: TextSelection.collapsed(offset: 2), // Cursor starts at (|)
      );
    }

    // Build the formatted string based on input length
    buffer.write('(');
    if (text.length <= 3) {
      buffer.write(text.padRight(3, ' '));
      buffer.write(') ###-####');
      return TextEditingValue(
        text: buffer.toString(),
        selection: TextSelection.collapsed(offset: 1 + text.length),
      );
    } else {
      buffer.write(text.substring(0, 3));
      buffer.write(') ');
      if (text.length <= 6) {
        buffer.write(text.substring(3, text.length));
        buffer.write('-####');
        return TextEditingValue(
          text: buffer.toString(),
          selection: TextSelection.collapsed(offset: 6 + (text.length - 3)),
        );
      } else {
        buffer.write(text.substring(3, 6));
        buffer.write('-');
        buffer.write(text.substring(6, text.length.clamp(6, 10)));
        return TextEditingValue(
          text: buffer.toString(),
          selection: TextSelection.collapsed(offset: buffer.length),
        );
      }
    }
  }
}
