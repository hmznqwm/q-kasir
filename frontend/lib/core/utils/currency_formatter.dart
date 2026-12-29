/// Formatting helpers for Indonesian Rupiah currency amounts.
class CurrencyFormatter {
  CurrencyFormatter._();

  /// Formats integer Rupiah amount without decimal precision (`Rp 450.000`).
  static String formatIdr(int amount) {
    final absFormatted = formatThousands(amount.abs());
    if (amount < 0) {
      return '-Rp $absFormatted';
    }
    return 'Rp $absFormatted';
  }

  /// Formats integer Rupiah with explicit `+ Rp ...` or `- Rp ...` sign prefix.
  static String formatSignedIdr(int amount) {
    if (amount == 0) return 'Rp 0';
    final absFormatted = formatThousands(amount.abs());
    return amount > 0 ? '+ Rp $absFormatted' : '- Rp $absFormatted';
  }

  /// Formats a non-negative integer with Indonesian thousand dots (`100000` -> `'100.000'`).
  static String formatThousands(int value) {
    return formatDigitsWithDots(value.abs().toString());
  }

  /// Inserts Indonesian thousand separator dots into an ASCII digit string (`'1250000'` -> `'1.250.000'`).
  static String formatDigitsWithDots(String digits) {
    if (digits.isEmpty) {
      return '';
    }
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final posFromEnd = digits.length - i;
      buffer.write(digits[i]);
      if (posFromEnd > 1 && posFromEnd % 3 == 1) {
        buffer.write('.');
      }
    }
    return buffer.toString();
  }

  /// Formats compact Rupiah string for tight chart headers (`Rp 1.85M`, `Rp 85K`).
  static String formatCompactIdr(int amount) {
    final absVal = amount.abs();
    final sign = amount < 0 ? '-' : '';
    if (absVal >= 1000000000) {
      return '${sign}Rp ${_trimZeros((absVal / 1000000000).toStringAsFixed(2))}B';
    }
    if (absVal >= 1000000) {
      return '${sign}Rp ${_trimZeros((absVal / 1000000).toStringAsFixed(2))}M';
    }
    if (absVal >= 1000) {
      return '${sign}Rp ${_trimZeros((absVal / 1000).toStringAsFixed(1))}K';
    }
    return formatIdr(amount);
  }

  /// Parses user-entered currency text into an integer amount (`Rp 125.000` -> `125000`).
  static int parseDigits(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return 0;
    return int.tryParse(digits) ?? 0;
  }

  static String _trimZeros(String input) {
    if (!input.contains('.')) return input;
    return input.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  }
}
