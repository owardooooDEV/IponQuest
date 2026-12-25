import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/haptics.dart';
import '../../core/widgets/adaptive_widgets.dart';
import '../../data/models/money_entry.dart';
import '../../state/finance_provider.dart';
import 'analytics_calculator.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  AnalyticsPeriod _period = AnalyticsPeriod.week;
  int _periodOffset = 0;
  int? _selectedBarIndex;

  void _setPeriod(AnalyticsPeriod period) {
    if (_period == period) return;
    AppHaptics.selection();
    setState(() {
      _period = period;
      _periodOffset = 0;
      _selectedBarIndex = null;
    });
  }

  void _shiftPeriod(int delta) {
    if (_periodOffset + delta > 0) return;
    AppHaptics.selection();
    setState(() {
      _periodOffset += delta;
      _selectedBarIndex = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final summary = AnalyticsCalculator.compute(
      provider.entries,
      period: _period,
      periodOffset: _periodOffset,
    );

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          // Header + Period Switcher
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Analytics',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                      ),
                      _PeriodToggle(
                        selected: _period,
                        onChanged: _setPeriod,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Period Navigation Row
                  Row(
                    children: [
                      _NavChevronButton(
                        icon: Icons.chevron_left_rounded,
                        onTap: () => _shiftPeriod(-1),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Center(
                          child: Text(
                            summary.periodLabel,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontSize: 15),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _NavChevronButton(
                        icon: Icons.chevron_right_rounded,
                        enabled: _periodOffset < 0,
                        onTap: () => _shiftPeriod(1),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 160),
            sliver: SliverList.list(
              children: [
                // Earned vs Spent Summary Cards with Comparison vs Previous Period
                Row(
                  children: [
                    Expanded(
                      child: _PeriodSummaryCard(
                        label: 'Earned',
                        amountCentavos: summary.totalEarnedCentavos,
                        diffCentavos: summary.earnedDiffCentavos,
                        changePercent: summary.earnedChangePercent,
                        prevLabel: summary.previousPeriodLabel,
                        isExpense: false,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _PeriodSummaryCard(
                        label: 'Spent',
                        amountCentavos: summary.totalSpentCentavos,
                        diffCentavos: summary.spentDiffCentavos,
                        changePercent: summary.spentChangePercent,
                        prevLabel: summary.previousPeriodLabel,
                        isExpense: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Spending Chart Card
                _SpendingChartCard(
                  summary: summary,
                  selectedIndex: _selectedBarIndex,
                  onSelectBar: (idx) {
                    AppHaptics.light();
                    setState(() {
                      _selectedBarIndex = _selectedBarIndex == idx ? null : idx;
                    });
                  },
                ),
                const SizedBox(height: 14),

                // Category Breakdown Card
                _CategoryBreakdownCard(summary: summary),
                const SizedBox(height: 14),

                // Wallet Breakdown Card (Cash vs GCash)
                _WalletBreakdownCard(summary: summary),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PeriodToggle extends StatelessWidget {
  const _PeriodToggle({
    required this.selected,
    required this.onChanged,
  });

  final AnalyticsPeriod selected;
  final ValueChanged<AnalyticsPeriod> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: palette.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: AnalyticsPeriod.values.map((period) {
          final isSelected = selected == period;
          return GestureDetector(
            onTap: () => onChanged(period),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected ? palette.accent : Colors.transparent,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(
                period.label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? Colors.white : palette.textSecondary,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _NavChevronButton extends StatelessWidget {
  const _NavChevronButton({
    required this.icon,
    required this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return TactileScale(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: palette.border),
        ),
        child: Icon(
          icon,
          size: 20,
          color: enabled ? palette.textPrimary : palette.textMuted,
        ),
      ),
    );
  }
}

class _PeriodSummaryCard extends StatelessWidget {
  const _PeriodSummaryCard({
    required this.label,
    required this.amountCentavos,
    required this.diffCentavos,
    required this.changePercent,
    required this.prevLabel,
    required this.isExpense,
  });

  final String label;
  final int amountCentavos;
  final int diffCentavos;
  final double? changePercent;
  final String prevLabel;
  final bool isExpense;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final mainColor = isExpense ? palette.expense : palette.income;

    // For expenses, spending LESS than previous period is good (green); MORE is red.
    // For earnings, earning MORE than previous period is good (green); LESS is red.
    final bool isPositiveOutcome =
        isExpense ? diffCentavos <= 0 : diffCentavos >= 0;
    final Color trendColor = diffCentavos == 0
        ? palette.textMuted
        : (isPositiveOutcome ? palette.income : palette.expense);

    String comparisonText;
    if (diffCentavos == 0) {
      comparisonText = 'Same as $prevLabel';
    } else if (changePercent != null) {
      final arrow = diffCentavos > 0 ? '↑' : '↓';
      comparisonText =
          '$arrow ${changePercent!.abs().round()}% vs $prevLabel';
    } else {
      final sign = diffCentavos > 0 ? '+' : '−';
      comparisonText =
          '$sign${CurrencyFormatter.formatCentavos(diffCentavos.abs())} vs $prevLabel';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 6),
          Text(
            CurrencyFormatter.formatCentavos(amountCentavos),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: AppTheme.displayFont,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              fontVariations: AppTheme.boldVariation,
              color: mainColor,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            comparisonText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: trendColor,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ],
      ),
    );
  }
}

class _SpendingChartCard extends StatelessWidget {
  const _SpendingChartCard({
    required this.summary,
    required this.selectedIndex,
    required this.onSelectBar,
  });

  final AnalyticsSummary summary;
  final int? selectedIndex;
  final ValueChanged<int> onSelectBar;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final points = summary.chartPoints;
    final maxSpent = points.fold<int>(
      0,
      (maxVal, p) => math.max(maxVal, p.spentCentavos),
    );
    final selectedPoint = (selectedIndex != null &&
            selectedIndex! >= 0 &&
            selectedIndex! < points.length)
        ? points[selectedIndex!]
        : null;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Spending Chart',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Spacer(),
              Text(
                selectedPoint != null
                    ? '${selectedPoint.label}: ${CurrencyFormatter.formatCentavos(selectedPoint.spentCentavos)}'
                    : 'Tap a bar',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selectedPoint != null
                      ? palette.expense
                      : palette.textMuted,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 146,
            child: maxSpent == 0
                ? Center(
                    child: Text(
                      'No spending recorded in this period',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: List.generate(points.length, (i) {
                      final point = points[i];
                      final ratio = maxSpent > 0
                          ? (point.spentCentavos / maxSpent).clamp(0.0, 1.0)
                          : 0.0;
                      final isSelected = selectedIndex == i;
                      final barColor = isSelected
                          ? palette.expense
                          : (point.isCurrentBucket
                              ? palette.accent
                              : palette.expense.withValues(alpha: 0.55));

                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onSelectBar(i),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: TweenAnimationBuilder<double>(
                                    tween: Tween<double>(
                                      begin: 0,
                                      end: ratio,
                                    ),
                                    duration: const Duration(milliseconds: 380),
                                    curve: Curves.easeOutCubic,
                                    builder: (context, value, _) {
                                      final h = point.spentCentavos > 0
                                          ? math.max(8.0, value * 112.0)
                                          : 4.0;
                                      return Container(
                                        width: points.length <= 5 ? 32 : 20,
                                        height: h,
                                        decoration: BoxDecoration(
                                          color: point.spentCentavos > 0
                                              ? barColor
                                              : palette.surfaceAlt,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                point.label,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: (isSelected ||
                                          point.isCurrentBucket)
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? palette.textPrimary
                                      : palette.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
          ),
        ],
      ),
    );
  }
}

class _CategoryBreakdownCard extends StatelessWidget {
  const _CategoryBreakdownCard({required this.summary});

  final AnalyticsSummary summary;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final items = summary.categoryBreakdown;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'By Category',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            Text(
              'No expense categories in this period.',
              style: Theme.of(context).textTheme.bodySmall,
            )
          else
            Column(
              children: items.map((item) {
                final percent = (item.share * 100).round();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(
                            item.category.icon,
                            size: 16,
                            color: palette.expense,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                          Text(
                            '${CurrencyFormatter.formatCentavos(item.amountCentavos)} ($percent%)',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: palette.textPrimary,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: Container(
                          height: 6,
                          color: palette.surfaceAlt,
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: item.share.clamp(0.0, 1.0),
                            child: Container(color: palette.expense),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}

class _WalletBreakdownCard extends StatelessWidget {
  const _WalletBreakdownCard({required this.summary});

  final AnalyticsSummary summary;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'By Wallet',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          Row(
            children: summary.walletBreakdown.map((item) {
              final isCash = item.wallet == PaymentMethod.cash;
              final accent = isCash ? palette.income : palette.accent;
              final sharePercent = (item.spentShare * 100).round();

              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: isCash ? 10 : 0),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: palette.surfaceAlt,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: palette.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(item.wallet.icon, size: 16, color: accent),
                            const SizedBox(width: 6),
                            Text(
                              item.wallet.label,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontSize: 14),
                            ),
                            const Spacer(),
                            Text(
                              '$sharePercent%',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: palette.textSecondary,
                                fontFeatures: AppTheme.tabularFigures,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Spent',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        Text(
                          CurrencyFormatter.formatCentavos(item.spentCentavos),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: palette.expense,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Earned',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        Text(
                          CurrencyFormatter.formatCentavos(item.earnedCentavos),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: palette.income,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
