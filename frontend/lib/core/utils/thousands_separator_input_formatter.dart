import 'package:flutter/services.dart';
import 'package:quick_cashflow_ledger/core/utils/currency_formatter.dart';

/// Formats numeric Rupiah input live with thousand separator dots (`100000` -> `100.000`)
/// while preserving cursor position across mid-string edits and dot backspaces.
class ThousandsSeparatorInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final oldDigits = _extractDigits(oldValue.text);
    var newDigits = _extractDigits(newValue.text);

    final selectionEnd = newValue.selection.end < 0
        ? newValue.text.length
        : newValue.selection.end.clamp(0, newValue.text.length);
    var digitsBeforeCursor =
        _extractDigits(newValue.text.substring(0, selectionEnd)).length;

    // If user backspaced directly after a thousand dot (`1.|000`), remove the
    // preceding digit instead of regenerating the same dot in front of cursor.
    if (newValue.selection.isCollapsed &&
        oldValue.text.length - newValue.text.length == 1 &&
        newDigits == oldDigits &&
        digitsBeforeCursor > 0) {
      final removeIndex = digitsBeforeCursor - 1;
      newDigits = newDigits.substring(0, removeIndex) +
          newDigits.substring(removeIndex + 1);
      digitsBeforeCursor -= 1;
    }

    if (newDigits.isEmpty) {
      return TextEditingValue.empty;
    }

    final trimmed = newDigits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final removedLeadingZeros = newDigits.length - trimmed.length;
    if (removedLeadingZeros > 0) {
      digitsBeforeCursor =
          (digitsBeforeCursor - removedLeadingZeros).clamp(0, trimmed.length);
    }

    final formatted = CurrencyFormatter.formatDigitsWithDots(trimmed);
    final cursorOffset = _cursorOffsetForDigits(formatted, digitsBeforeCursor);

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: cursorOffset),
    );
  }

  static String _extractDigits(String input) =>
      input.replaceAll(RegExp(r'[^0-9]'), '');

  static int _cursorOffsetForDigits(String formatted, int targetDigitCount) {
    if (targetDigitCount <= 0) {
      return 0;
    }
    var seenDigits = 0;
    for (var i = 0; i < formatted.length; i++) {
      final code = formatted.codeUnitAt(i);
      if (code >= 48 && code <= 57) {
        seenDigits += 1;
        if (seenDigits == targetDigitCount) {
          return i + 1;
        }
      }
    }
    return formatted.length;
  }
}

