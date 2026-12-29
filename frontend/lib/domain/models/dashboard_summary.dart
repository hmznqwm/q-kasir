import 'package:quick_cashflow_ledger/domain/models/transaction.dart';

/// Single day bar/point in the 7-day gross inflow trend chart.
class DailyRevenuePoint {
  /// Creates a [DailyRevenuePoint].
  const DailyRevenuePoint({
    required this.date,
    required this.dayLabel,
    required this.totalInIdr,
    required this.isToday,
  });

  /// Calendar date (`YYYY-MM-DD` in WIB).
  final String date;

  /// Short uppercase Indonesian day abbreviation (`SEN`, `SEL`, ...).
  final String dayLabel;

  /// Gross inflow (`IN`, Cash + QRIS) for this day in Rupiah.
  final int totalInIdr;

  /// Whether this point corresponds to the current WIB calendar date.
  final bool isToday;
}

/// Aggregated summary backing the Dashboard screen.
class DashboardSummary {
  /// Creates a [DashboardSummary].
  const DashboardSummary({
    required this.merchantName,
    required this.shiftLabel,
    required this.terminalId,
    required this.currentDateLabel,
    required this.drawerCashIdr,
    required this.targetKasKecilIdr,
    required this.drawerDeltaIdr,
    required this.qrisBalanceIdr,
    required this.weeklyGrossRevenueIdr,
    required this.todayTxCount,
    required this.todayAverageIdr,
    required this.todayGrossInIdr,
    required this.trend7Days,
    required this.integrity,
  });

  /// Store name from backend settings.
  final String merchantName;

  /// Active cashier shift label.
  final String shiftLabel;

  /// Active terminal code.
  final String terminalId;

  /// Formatted WIB header date string.
  final String currentDateLabel;

  /// Current physical cash balance inside the drawer (`SALDO LACI`).
  final int drawerCashIdr;

  /// Configured small-cash target (`TARGET KAS KECIL`).
  final int targetKasKecilIdr;

  /// Difference between `drawerCashIdr` and `targetKasKecilIdr`.
  final int drawerDeltaIdr;

  /// Current QRIS merchant balance.
  final int qrisBalanceIdr;

  /// 7-day rolling gross inflow total.
  final int weeklyGrossRevenueIdr;

  /// Number of `IN` entries recorded today.
  final int todayTxCount;

  /// Integer average Rupiah per inflow transaction today.
  final int todayAverageIdr;

  /// Total gross inflow today.
  final int todayGrossInIdr;

  /// 7-day daily inflow series ordered oldest -> today.
  final List<DailyRevenuePoint> trend7Days;

  /// Live ledger SHA-256 chain status.
  final IntegrityStatus integrity;
}
