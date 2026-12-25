import 'package:intl/intl.dart';

import '../../core/utils/currency_formatter.dart';
import '../../data/models/money_entry.dart';

enum AnalyticsPeriod {
  week('Week'),
  month('Month');

  const AnalyticsPeriod(this.label);
  final String label;
}

class SpendingChartPoint {
  const SpendingChartPoint({
    required this.label,
    required this.spentCentavos,
    required this.earnedCentavos,
    this.isCurrentBucket = false,
  });

  final String label;
  final int spentCentavos;
  final int earnedCentavos;
  final bool isCurrentBucket;
}

class CategoryBreakdownItem {
  const CategoryBreakdownItem({
    required this.label,
    required this.category,
    required this.amountCentavos,
    required this.share,
  });

  final String label;
  final EntryCategory category;
  final int amountCentavos;
  final double share;
}

class WalletBreakdownItem {
  const WalletBreakdownItem({
    required this.wallet,
    required this.spentCentavos,
    required this.earnedCentavos,
    required this.spentShare,
  });

  final PaymentMethod wallet;
  final int spentCentavos;
  final int earnedCentavos;
  final double spentShare;
}

class AnalyticsSummary {
  const AnalyticsSummary({
    required this.period,
    required this.periodLabel,
    required this.previousPeriodLabel,
    required this.totalSpentCentavos,
    required this.totalEarnedCentavos,
    required this.prevSpentCentavos,
    required this.prevEarnedCentavos,
    required this.chartPoints,
    required this.categoryBreakdown,
    required this.walletBreakdown,
  });

  final AnalyticsPeriod period;
  final String periodLabel;
  final String previousPeriodLabel;
  final int totalSpentCentavos;
  final int totalEarnedCentavos;
  final int prevSpentCentavos;
  final int prevEarnedCentavos;
  final List<SpendingChartPoint> chartPoints;
  final List<CategoryBreakdownItem> categoryBreakdown;
  final List<WalletBreakdownItem> walletBreakdown;

  int get netCentavos => totalEarnedCentavos - totalSpentCentavos;
  int get spentDiffCentavos => totalSpentCentavos - prevSpentCentavos;
  int get earnedDiffCentavos => totalEarnedCentavos - prevEarnedCentavos;

  /// Percentage change vs previous period (null if previous was 0).
  double? get spentChangePercent {
    if (prevSpentCentavos == 0) return null;
    return ((totalSpentCentavos - prevSpentCentavos) / prevSpentCentavos) * 100;
  }

  /// Percentage change vs previous period (null if previous was 0).
  double? get earnedChangePercent {
    if (prevEarnedCentavos == 0) return null;
    return ((totalEarnedCentavos - prevEarnedCentavos) / prevEarnedCentavos) *
        100;
  }
}

class AnalyticsCalculator {
  static final _rangeFormat = DateFormat('MMM d');
  static final _monthFormat = DateFormat('MMMM yyyy');
  static final _shortMonthFormat = DateFormat('MMM');
  static const _weekDayLabels = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  /// Computes weekly or monthly analytics for [referenceDate] shifted by
  /// [periodOffset] (`0` = current week/month, `-1` = previous, etc.).
  /// Transfers are strictly excluded from earned/spent analytics.
  static AnalyticsSummary compute(
    List<MoneyEntry> entries, {
    required AnalyticsPeriod period,
    DateTime? referenceDate,
    int periodOffset = 0,
  }) {
    final now = referenceDate ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    late DateTime start;
    late DateTime end;
    late DateTime prevStart;
    late DateTime prevEnd;
    late String periodLabel;
    late String previousPeriodLabel;

    if (period == AnalyticsPeriod.week) {
      final mondayOfCurrent = today.subtract(Duration(days: today.weekday - 1));
      start = mondayOfCurrent.add(Duration(days: periodOffset * 7));
      end = start.add(const Duration(days: 6));
      prevStart = start.subtract(const Duration(days: 7));
      prevEnd = start.subtract(const Duration(days: 1));
      periodLabel =
          '${_rangeFormat.format(start)} – ${_rangeFormat.format(end)}';
      previousPeriodLabel = 'last week';
    } else {
      start = DateTime(today.year, today.month + periodOffset, 1);
      end = DateTime(start.year, start.month + 1, 0);
      prevStart = DateTime(start.year, start.month - 1, 1);
      prevEnd = DateTime(start.year, start.month, 0);
      periodLabel = _monthFormat.format(start);
      previousPeriodLabel = _shortMonthFormat.format(prevStart);
    }

    final startKey = CurrencyFormatter.toDateKey(start);
    final endKey = CurrencyFormatter.toDateKey(end);
    final prevStartKey = CurrencyFormatter.toDateKey(prevStart);
    final prevEndKey = CurrencyFormatter.toDateKey(prevEnd);

    int totalSpent = 0;
    int totalEarned = 0;
    int prevSpent = 0;
    int prevEarned = 0;

    final Map<String, ({EntryCategory category, int amount})> catMap = {};
    final Map<PaymentMethod, int> walletSpent = {
      PaymentMethod.cash: 0,
      PaymentMethod.gcash: 0,
    };
    final Map<PaymentMethod, int> walletEarned = {
      PaymentMethod.cash: 0,
      PaymentMethod.gcash: 0,
    };

    // Bucket arrays for chart
    final int bucketCount =
        period == AnalyticsPeriod.week ? 7 : ((end.day - 1) ~/ 7) + 1;
    final List<int> bucketSpent = List.filled(bucketCount, 0);
    final List<int> bucketEarned = List.filled(bucketCount, 0);

    for (final entry in entries) {
      if (entry.isTransfer) continue;

      final key = entry.entryDate;
      if (key.compareTo(startKey) >= 0 && key.compareTo(endKey) <= 0) {
        final date = CurrencyFormatter.fromDateKey(key);
        final int bucketIdx = period == AnalyticsPeriod.week
            ? (date.difference(start).inDays).clamp(0, 6)
            : ((date.day - 1) ~/ 7).clamp(0, bucketCount - 1);

        if (entry.type == EntryType.expense) {
          totalSpent += entry.amountCentavos;
          bucketSpent[bucketIdx] += entry.amountCentavos;
          walletSpent[entry.paymentMethod] =
              (walletSpent[entry.paymentMethod] ?? 0) + entry.amountCentavos;

          final label = entry.displayCategory;
          final existing = catMap[label];
          catMap[label] = (
            category: entry.category,
            amount: (existing?.amount ?? 0) + entry.amountCentavos,
          );
        } else if (entry.type == EntryType.income) {
          totalEarned += entry.amountCentavos;
          bucketEarned[bucketIdx] += entry.amountCentavos;
          walletEarned[entry.paymentMethod] =
              (walletEarned[entry.paymentMethod] ?? 0) + entry.amountCentavos;
        }
      } else if (key.compareTo(prevStartKey) >= 0 &&
          key.compareTo(prevEndKey) <= 0) {
        if (entry.type == EntryType.expense) {
          prevSpent += entry.amountCentavos;
        } else if (entry.type == EntryType.income) {
          prevEarned += entry.amountCentavos;
        }
      }
    }

    final List<SpendingChartPoint> chartPoints = List.generate(bucketCount, (i) {
      final String label = period == AnalyticsPeriod.week
          ? _weekDayLabels[i]
          : 'W${i + 1}';
      final bool isCurrent = periodOffset == 0 &&
          (period == AnalyticsPeriod.week
              ? i == today.weekday - 1
              : i == ((today.day - 1) ~/ 7));
      return SpendingChartPoint(
        label: label,
        spentCentavos: bucketSpent[i],
        earnedCentavos: bucketEarned[i],
        isCurrentBucket: isCurrent,
      );
    });

    final categoryList = catMap.entries.map((e) {
      final share = totalSpent > 0 ? e.value.amount / totalSpent : 0.0;
      return CategoryBreakdownItem(
        label: e.key,
        category: e.value.category,
        amountCentavos: e.value.amount,
        share: share,
      );
    }).toList()
      ..sort((a, b) => b.amountCentavos.compareTo(a.amountCentavos));

    final walletList = PaymentMethod.values.map((w) {
      final spent = walletSpent[w] ?? 0;
      final earned = walletEarned[w] ?? 0;
      return WalletBreakdownItem(
        wallet: w,
        spentCentavos: spent,
        earnedCentavos: earned,
        spentShare: totalSpent > 0 ? spent / totalSpent : 0.0,
      );
    }).toList();

    return AnalyticsSummary(
      period: period,
      periodLabel: periodLabel,
      previousPeriodLabel: previousPeriodLabel,
      totalSpentCentavos: totalSpent,
      totalEarnedCentavos: totalEarned,
      prevSpentCentavos: prevSpent,
      prevEarnedCentavos: prevEarned,
      chartPoints: chartPoints,
      categoryBreakdown: categoryList,
      walletBreakdown: walletList,
    );
  }
}
