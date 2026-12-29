import 'package:flutter/services.dart';

/// Formatea montos mientras el usuario escribe: `150000` -> `150.000`,
/// `1500,50` -> `1.500,50`. Mantiene el cursor en la posición correcta.
class ThousandsSeparatorInputFormatter extends TextInputFormatter {
  const ThousandsSeparatorInputFormatter({this.maxDecimals = 2});

  final int maxDecimals;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var raw = newValue.text;
    var cursor = newValue.selection.baseOffset;
    if (cursor < 0 || cursor > raw.length) {
      cursor = raw.length;
    }

    // Si el usuario apretó borrar justo después de un punto de miles,
    // borramos el dígito anterior al punto para que no parezca trabado.
    if (raw.length == oldValue.text.length - 1 &&
        cursor < oldValue.text.length &&
        oldValue.text[cursor] == '.' &&
        cursor > 0) {
      raw = raw.substring(0, cursor - 1) + raw.substring(cursor);
      cursor -= 1;
    }

    var sigBeforeCursor = 0;
    var seenCommaBeforeCursor = false;
    for (var i = 0; i < cursor && i < raw.length; i++) {
      final ch = raw[i];
      if (_isDigit(ch)) {
        sigBeforeCursor++;
      } else if (ch == ',' && !seenCommaBeforeCursor) {
        seenCommaBeforeCursor = true;
        sigBeforeCursor++;
      }
    }

    final intBuffer = StringBuffer();
    final decBuffer = StringBuffer();
    var hasComma = false;

    for (var i = 0; i < raw.length; i++) {
      final ch = raw[i];
      if (_isDigit(ch)) {
        if (!hasComma) {
          intBuffer.write(ch);
        } else if (decBuffer.length < maxDecimals) {
          decBuffer.write(ch);
        }
      } else if (ch == ',' && !hasComma) {
        hasComma = true;
      }
    }

    var intPart = intBuffer.toString();
    if (intPart.length > 1) {
      intPart = intPart.replaceFirst(RegExp(r'^0+'), '');
      if (intPart.isEmpty) intPart = '0';
    }
    if (intPart.isEmpty && hasComma) {
      intPart = '0';
    }

    final formattedInt = _groupThousands(intPart);
    final formatted = hasComma ? '$formattedInt,${decBuffer.toString()}' : formattedInt;

    var newCursor = 0;
    var seenSig = 0;
    var seenComma = false;
    while (newCursor < formatted.length && seenSig < sigBeforeCursor) {
      final ch = formatted[newCursor];
      if (_isDigit(ch)) {
        seenSig++;
      } else if (ch == ',' && !seenComma) {
        seenComma = true;
        seenSig++;
      }
      newCursor++;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: newCursor),
    );
  }

  static bool _isDigit(String ch) {
    final code = ch.codeUnitAt(0);
    return code >= 48 && code <= 57;
  }

  static String _groupThousands(String digits) {
    if (digits.length <= 3) return digits;
    final buffer = StringBuffer();
    final firstGroup = digits.length % 3;
    var index = 0;
    if (firstGroup > 0) {
      buffer.write(digits.substring(0, firstGroup));
      index = firstGroup;
    }
    while (index < digits.length) {
      if (buffer.isNotEmpty) buffer.write('.');
      buffer.write(digits.substring(index, index + 3));
      index += 3;
    }
    return buffer.toString();
  }
}
