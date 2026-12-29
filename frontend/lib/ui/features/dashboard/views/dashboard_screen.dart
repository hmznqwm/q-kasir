import 'package:flutter/material.dart';
import 'package:quick_cashflow_ledger/core/theme/app_colors.dart';
import 'package:quick_cashflow_ledger/ui/features/dashboard/view_models/dashboard_view_model.dart';
import 'package:quick_cashflow_ledger/ui/features/dashboard/widgets/hero_drawer_cash_card.dart';
import 'package:quick_cashflow_ledger/ui/features/dashboard/widgets/metric_summary_stack.dart';
import 'package:quick_cashflow_ledger/ui/features/dashboard/widgets/seven_day_trend_chart.dart';
import 'package:quick_cashflow_ledger/ui/features/dashboard/widgets/velocity_bar_card.dart';

/// Main Dashboard screen matching Stitch Light & Dark layouts with stacked cards.
class DashboardScreen extends StatelessWidget {
  /// Creates a [DashboardScreen].
  const DashboardScreen({
    super.key,
    required this.viewModel,
    required this.onTapTarikUang,
  });

  /// Dashboard state notifier.
  final DashboardViewModel viewModel;

  /// Callback triggered when `TARIK UANG` is tapped.
  final VoidCallback onTapTarikUang;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return AnimatedBuilder(
      animation: viewModel,
      builder: (context, _) {
        final summary = viewModel.summary;

        if (viewModel.isLoading && summary == null) {
          return const Center(child: CircularProgressIndicator());
        }

        if (summary == null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.storage_outlined, size: 36, color: p.textMuted),
                  const SizedBox(height: 12),
                  Text(
                    viewModel.errorMessage ?? 'Data dashboard belum tersedia.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: p.textPrimary),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: () => viewModel.load(),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('MUAT ULANG'),
                  ),
                ],
              ),
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () => viewModel.load(silent: true),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (viewModel.errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: p.outflowBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: p.outflow.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      viewModel.errorMessage!,
                      style: TextStyle(
                        color: p.outflowOnContainer,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                HeroDrawerCashCard(
                  drawerCashIdr: summary.drawerCashIdr,
                ),
                const SizedBox(height: 12),
                MetricSummaryStack(
                  qrisBalanceIdr: summary.qrisBalanceIdr,
                  weeklyGrossRevenueIdr: summary.weeklyGrossRevenueIdr,
                ),
                const SizedBox(height: 12),
                VelocityBarCard(
                  todayTxCount: summary.todayTxCount,
                  todayAverageIdr: summary.todayAverageIdr,
                ),
                const SizedBox(height: 12),
                SevenDayTrendChart(
                  points: summary.trend7Days,
                  weeklyGrossRevenueIdr: summary.weeklyGrossRevenueIdr,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 54,
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: onTapTarikUang,
                    icon: const Icon(Icons.payments_outlined, size: 22),
                    label: const Text('TARIK UANG'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
