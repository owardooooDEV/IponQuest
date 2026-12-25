import 'package:flutter_test/flutter_test.dart';
import 'package:iponquest/data/models/money_entry.dart';
import 'package:iponquest/features/analytics/analytics_calculator.dart';

MoneyEntry _entry({
  required EntryType type,
  required int centavos,
  required EntryCategory category,
  required String date,
  PaymentMethod wallet = PaymentMethod.cash,
  PaymentMethod? toWallet,
  String? customCategory,
}) {
  final ts = DateTime(2026, 12, 25);
  return MoneyEntry(
    type: type,
    amountCentavos: centavos,
    category: category,
    customCategory: customCategory,
    paymentMethod: wallet,
    toWallet: toWallet,
    entryDate: date,
    createdAt: ts,
    updatedAt: ts,
  );
}

void main() {
  test('Weekly analytics computes earned, spent, comparison, and excludes transfers',
      () {
    // Reference date: Fri Dec 25, 2026 -> Week is Mon Dec 21 - Sun Dec 27
    // Previous week: Mon Dec 14 - Sun Dec 20
    final entries = [
      _entry(
        type: EntryType.income,
        centavos: 200000,
        category: EntryCategory.work,
        date: '2026-12-22',
        wallet: PaymentMethod.gcash,
      ),
      _entry(
        type: EntryType.expense,
        centavos: 30000,
        category: EntryCategory.food,
        date: '2026-12-23',
        wallet: PaymentMethod.cash,
      ),
      _entry(
        type: EntryType.expense,
        centavos: 15000,
        category: EntryCategory.transport,
        date: '2026-12-25',
        wallet: PaymentMethod.gcash,
      ),
      // Transfer inside current week must NOT count as earned or spent
      _entry(
        type: EntryType.transfer,
        centavos: 50000,
        category: EntryCategory.transfer,
        date: '2026-12-25',
        wallet: PaymentMethod.cash,
        toWallet: PaymentMethod.gcash,
      ),
      // Previous week spending: ₱300.00
      _entry(
        type: EntryType.expense,
        centavos: 30000,
        category: EntryCategory.food,
        date: '2026-12-16',
        wallet: PaymentMethod.cash,
      ),
    ];

    final summary = AnalyticsCalculator.compute(
      entries,
      period: AnalyticsPeriod.week,
      referenceDate: DateTime(2026, 12, 25),
    );

    expect(summary.totalEarnedCentavos, 200000);
    expect(summary.totalSpentCentavos, 45000);
    expect(summary.prevSpentCentavos, 30000);
    expect(summary.spentDiffCentavos, 15000);
    expect(summary.spentChangePercent, closeTo(50.0, 0.01));
    expect(summary.chartPoints.length, 7);

    // Category breakdown sorted descending: Food (300) then Transport (150)
    expect(summary.categoryBreakdown.length, 2);
    expect(summary.categoryBreakdown.first.label, 'Food');
    expect(summary.categoryBreakdown.first.amountCentavos, 30000);
    expect(summary.categoryBreakdown.last.label, 'Transport');

    // Wallet breakdown
    final cash = summary.walletBreakdown
        .firstWhere((w) => w.wallet == PaymentMethod.cash);
    final gcash = summary.walletBreakdown
        .firstWhere((w) => w.wallet == PaymentMethod.gcash);
    expect(cash.spentCentavos, 30000);
    expect(cash.earnedCentavos, 0);
    expect(gcash.spentCentavos, 15000);
    expect(gcash.earnedCentavos, 200000);
  });

  test('Monthly analytics compares against previous calendar month', () {
    final entries = [
      _entry(
        type: EntryType.expense,
        centavos: 100000,
        category: EntryCategory.food,
        date: '2026-12-05',
      ),
      _entry(
        type: EntryType.expense,
        centavos: 200000,
        category: EntryCategory.food,
        date: '2026-11-18',
      ),
    ];

    final summary = AnalyticsCalculator.compute(
      entries,
      period: AnalyticsPeriod.month,
      referenceDate: DateTime(2026, 12, 25),
    );

    expect(summary.totalSpentCentavos, 100000);
    expect(summary.prevSpentCentavos, 200000);
    expect(summary.spentDiffCentavos, -100000);
    expect(summary.spentChangePercent, closeTo(-50.0, 0.01));
  });
}
