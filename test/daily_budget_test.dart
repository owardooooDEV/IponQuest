import 'package:flutter_test/flutter_test.dart';
import 'package:iponquest/data/database/app_database.dart';
import 'package:iponquest/data/models/money_entry.dart';
import 'package:iponquest/data/repositories/finance_repository.dart';
import 'package:iponquest/state/finance_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase appDb;
  late FinanceProvider provider;

  setUp(() async {
    appDb = AppDatabase(
      databasePathOverride: inMemoryDatabasePath,
      databaseFactoryOverride: databaseFactoryFfi,
    );
    provider = FinanceProvider(FinanceRepository(appDb));
    await provider.loadAll();
  });

  tearDown(() async {
    await appDb.close();
  });

  test('Daily budget tracks remaining and flags over-budget without blocking',
      () async {
    final targetDate = DateTime(2026, 12, 25);
    await provider.saveDailyBudget(
      date: targetDate,
      limitCentavos: 30000, // ₱300.00
    );

    final budget = provider.budgetForDate('2026-12-25');
    expect(budget, isNotNull);
    expect(budget!.limitCentavos, 30000);

    // Spend ₱180.00 -> ₱120.00 left, not over budget
    await provider.addEntry(
      type: EntryType.expense,
      amountCentavos: 18000,
      category: EntryCategory.food,
      date: targetDate,
    );
    final spent1 = provider.spentForDate('2026-12-25');
    expect(budget.remainingCentavos(spent1), 12000);
    expect(budget.isOverBudget(spent1), isFalse);

    // Transfer of ₱500.00 on same date must NOT count against budget
    await provider.addEntry(
      type: EntryType.transfer,
      amountCentavos: 50000,
      category: EntryCategory.transfer,
      paymentMethod: PaymentMethod.cash,
      toWallet: PaymentMethod.gcash,
      date: targetDate,
    );
    expect(provider.spentForDate('2026-12-25'), 18000);
    expect(budget.isOverBudget(provider.spentForDate('2026-12-25')), isFalse);

    // Another ₱200.00 expense is NOT blocked, total ₱380.00 -> over by ₱80.00
    await provider.addEntry(
      type: EntryType.expense,
      amountCentavos: 20000,
      category: EntryCategory.transport,
      date: targetDate,
    );
    final spent2 = provider.spentForDate('2026-12-25');
    expect(spent2, 38000);
    expect(budget.isOverBudget(spent2), isTrue);
    expect(budget.overByCentavos(spent2), 8000);
    expect(budget.remainingCentavos(spent2), -8000);

    // Expense on a different date does not affect Dec 25 budget
    await provider.addEntry(
      type: EntryType.expense,
      amountCentavos: 99900,
      category: EntryCategory.food,
      date: DateTime(2026, 12, 24),
    );
    expect(provider.spentForDate('2026-12-25'), 38000);
  });

  test('Daily budget persists across reload and supports removal', () async {
    final targetDate = DateTime(2026, 12, 28);
    await provider.saveDailyBudget(date: targetDate, limitCentavos: 50000);

    final reloaded = FinanceProvider(FinanceRepository(appDb));
    await reloaded.loadAll();
    expect(reloaded.budgetForDate('2026-12-28')?.limitCentavos, 50000);

    await reloaded.deleteDailyBudget('2026-12-28');
    expect(reloaded.budgetForDate('2026-12-28'), isNull);
  });
}
