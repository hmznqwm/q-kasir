/// Formatting utilities for Indonesian calendar dates and WIB (+07:00) timestamps.
class DateFormatter {
  DateFormatter._();

  static const List<String> _weekdaysFull = [
    '',
    'SENIN',
    'SELASA',
    'RABU',
    'KAMIS',
    'JUMAT',
    'SABTU',
    'MINGGU',
  ];

  static const List<String> _weekdaysShort = [
    '',
    'SEN',
    'SEL',
    'RAB',
    'KAM',
    'JUM',
    'SAB',
    'MIN',
  ];

  static const List<String> _monthsFull = [
    '',
    'JANUARI',
    'FEBRUARI',
    'MARET',
    'APRIL',
    'MEI',
    'JUNI',
    'JULI',
    'AGUSTUS',
    'SEPTEMBER',
    'OKTOBER',
    'NOVEMBER',
    'DESEMBER',
  ];

  /// Formats `SABTU, 24 MEI 2025`.
  static String formatHeaderDate(DateTime date) {
    return '${_weekdaysFull[date.weekday]}, ${date.day} ${_monthsFull[date.month]} ${date.year}';
  }

  /// Formats 3-letter Indonesian weekday (`SEN`..`MIN`).
  static String formatShortDay(DateTime date) => _weekdaysShort[date.weekday];

  /// Formats an ISO-8601 timestamp into `HH:mm WIB` (UTC+7 business clock).
  static String formatTimeWib(String isoTimestamp) {
    final parsed = DateTime.tryParse(isoTimestamp);
    if (parsed == null) return '--:-- WIB';
    final wib = parsed.toUtc().add(const Duration(hours: 7));
    final hh = wib.hour.toString().padLeft(2, '0');
    final mm = wib.minute.toString().padLeft(2, '0');
    return '$hh:$mm WIB';
  }
}
