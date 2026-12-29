import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:quick_cashflow_ledger/core/theme/app_colors.dart';
import 'package:quick_cashflow_ledger/core/theme/app_theme.dart';
import 'package:quick_cashflow_ledger/core/theme/app_typography.dart';
import 'package:quick_cashflow_ledger/core/utils/currency_formatter.dart';
import 'package:quick_cashflow_ledger/core/widgets/kasir_section_card.dart';
import 'package:quick_cashflow_ledger/domain/models/dashboard_summary.dart';

/// 7-day revenue line chart rendered inside a rounded KasirKu Simple section card.
class SevenDayTrendChart extends StatelessWidget {
  /// Creates a [SevenDayTrendChart].
  const SevenDayTrendChart({
    super.key,
    required this.points,
    required this.weeklyGrossRevenueIdr,
  });

  /// 7-day series ordered oldest -> today.
  final List<DailyRevenuePoint> points;

  /// Cumulative 7-day gross inflow in Rupiah.
  final int weeklyGrossRevenueIdr;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final useFonts = context.useGoogleFonts;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return KasirSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              KasirTintedIcon(
                icon: Icons.show_chart_rounded,
                color: p.primaryAction,
                size: 18,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'TREN OMZET 7 HARI',
                  style: AppTypography.monoStyle(
                    color: p.textMuted,
                    fontSize: 13,
                    letterSpacing: 0.1,
                    useGoogleFonts: useFonts,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                '${CurrencyFormatter.formatCompactIdr(weeklyGrossRevenueIdr)} TOTAL',
                style: AppTypography.monoStyle(
                  color: p.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  useGoogleFonts: useFonts,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 132,
            width: double.infinity,
            child: points.isEmpty
                ? Center(
                    child: Text(
                      'BELUM ADA DATA',
                      style: AppTypography.monoStyle(
                        color: p.textMuted,
                        fontSize: 12,
                        useGoogleFonts: useFonts,
                      ),
                    ),
                  )
                : CustomPaint(
                    painter: _SevenDayChartPainter(
                      points: points,
                      palette: p,
                      isDark: isDark,
                    ),
                  ),
          ),
          if (points.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: points.map((point) {
                return Expanded(
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: point.isToday
                          ? BoxDecoration(
                              color: p.primaryAction,
                              borderRadius: BorderRadius.circular(10),
                            )
                          : null,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          point.dayLabel,
                          style: AppTypography.monoStyle(
                            color: point.isToday
                                ? p.onPrimaryAction
                                : p.textMuted,
                            fontSize: 11,
                            fontWeight: point.isToday
                                ? FontWeight.w700
                                : FontWeight.w600,
                            useGoogleFonts: useFonts,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _SevenDayChartPainter extends CustomPainter {
  const _SevenDayChartPainter({
    required this.points,
    required this.palette,
    required this.isDark,
  });

  final List<DailyRevenuePoint> points;
  final LedgerPalette palette;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) {
      return;
    }

    const horizontalPad = 12.0;
    const topPad = 10.0;
    const bottomPad = 14.0;
    final usableWidth = math.max(1.0, size.width - horizontalPad * 2);
    final usableHeight = math.max(1.0, size.height - topPad - bottomPad);

    var maxVal = 0;
    for (final pt in points) {
      if (pt.totalInIdr > maxVal) {
        maxVal = pt.totalInIdr;
      }
    }
    final denominator = maxVal <= 0 ? 1.0 : maxVal.toDouble();

    if (isDark) {
      final gridPaint = Paint()
        ..color = palette.chartGrid
        ..strokeWidth = 1;
      for (var i = 0; i < 3; i++) {
        final y = topPad + (usableHeight * i / 2);
        var x = horizontalPad;
        while (x < size.width - horizontalPad) {
          canvas.drawLine(
            Offset(x, y),
            Offset(math.min(x + 4, size.width - horizontalPad), y),
            gridPaint,
          );
          x += 8;
        }
      }
    }

    final offsets = <Offset>[];
    final count = points.length;
    for (var i = 0; i < count; i++) {
      final dx = count == 1
          ? size.width / 2
          : horizontalPad + usableWidth * (i / (count - 1));
      final normalized = points[i].totalInIdr / denominator;
      final dy = topPad + usableHeight * (1 - normalized * 0.85 - 0.08);
      offsets.add(Offset(dx, dy));
    }

    final linePath = Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (var i = 1; i < offsets.length; i++) {
      linePath.lineTo(offsets[i].dx, offsets[i].dy);
    }

    if (offsets.length >= 2) {
      final fillPath = Path.from(linePath)
        ..lineTo(offsets.last.dx, size.height - bottomPad + 4)
        ..lineTo(offsets.first.dx, size.height - bottomPad + 4)
        ..close();
      final fillPaint = Paint()
        ..color = palette.chartFill
        ..style = PaintingStyle.fill;
      canvas.drawPath(fillPath, fillPaint);
    }

    final linePaint = Paint()
      ..color = palette.chartLine
      ..strokeWidth = 2.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(linePath, linePaint);

    final dotFill = Paint()
      ..color = palette.surfaceLow
      ..style = PaintingStyle.fill;
    final dotStroke = Paint()
      ..color = palette.chartLine
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke;
    for (final offset in offsets) {
      canvas.drawCircle(offset, 4.5, dotFill);
      canvas.drawCircle(offset, 4.5, dotStroke);
    }
  }

  @override
  bool shouldRepaint(covariant _SevenDayChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.palette != palette ||
        oldDelegate.isDark != isDark;
  }
}
