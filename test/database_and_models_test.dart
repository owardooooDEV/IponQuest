import 'package:flutter_test/flutter_test.dart';
import 'package:iponquest/core/utils/currency_formatter.dart';
import 'package:iponquest/data/database/app_database.dart';
import 'package:iponquest/data/models/money_entry.dart';
import 'package:iponquest/data/repositories/finance_repository.dart';
import 'package:iponquest/state/finance_provider.dart';
import 'package:iponquest/state/theme_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase appDb;
  late FinanceRepository repo;
  late FinanceProvider provider;

  setUp(() async {
    appDb = AppDatabase(
      databasePathOverride: inMemoryDatabasePath,
      databaseFactoryOverride: databaseFactoryFfi,
    );
    repo = FinanceRepository(appDb);
    provider = FinanceProvider(repo);
    await provider.loadAll();
  });

  tearDown(() async {
    await appDb.close();
  });

  test('CurrencyFormatter parses and formats Philippine Pesos accurately', () {
    expect(CurrencyFormatter.parsePesosToCentavos('1,250.50'), 125050);
    expect(CurrencyFormatter.parsePesosToCentavos('500'), 50000);
    expect(CurrencyFormatter.parsePesosToCentavos('0'), isNull);
    expect(CurrencyFormatter.parsePesosToCentavos('-10'), isNull);

    expect(CurrencyFormatter.formatCentavos(125000), '₱1,250.00');
    expect(CurrencyFormatter.formatCentavos(125050), '₱1,250.50');
    expect(
      CurrencyFormatter.formatCentavos(50000, showSign: true),
      '+₱500.00',
    );
    expect(CurrencyFormatter.formatCentavos(-18500), '−₱185.00');

    final live = CurrencyFormatter.formatLiveAmountInput('1500');
    expect(live.typed, '₱1,500');
    expect(live.trailingZeros, '.00');
  });

  test('SQLite CRUD persists entries with payment_method and custom Others',
      () async {
    await provider.addEntry(
      type: EntryType.income,
      amountCentavos: 100000, // ₱1,000
      category: EntryCategory.schoolMoney,
      date: DateTime(2026, 12, 24),
    );
    await provider.addEntry(
      type: EntryType.expense,
      amountCentavos: 14550, // ₱145.50
      category: EntryCategory.others,
      customCategory: 'School supplies',
      paymentMethod: PaymentMethod.gcash,
      note: 'Notebook and pens',
      date: DateTime(2026, 12, 24),
    );

    expect(provider.entries.length, 2);
    expect(provider.totalIncomeCentavos, 100000);
    expect(provider.totalExpenseCentavos, 14550);
    expect(provider.moneyLeftCentavos, 85450);

    final othersEntry =
        provider.entries.firstWhere((e) => e.category == EntryCategory.others);
    expect(othersEntry.displayCategory, 'School supplies');
    expect(othersEntry.paymentMethod, PaymentMethod.gcash);

    // Update entry
    await provider.updateEntry(
      othersEntry.copyWith(amountCentavos: 20000),
    );
    expect(provider.moneyLeftCentavos, 80000);

    // Delete entry
    await provider.deleteEntry(othersEntry.id!);
    expect(provider.entries.length, 1);
    expect(provider.moneyLeftCentavos, 100000);
  });

  test('SavingsGoal persists and computes progress, remaining, and daily pace',
      () async {
    await provider.addEntry(
      type: EntryType.income,
      amountCentavos: 250000, // ₱2,500
      category: EntryCategory.work,
    );

    await provider.saveGoal(
      name: 'New Headphones',
      targetAmountCentavos: 1000000, // ₱10,000
      targetDate: DateTime(2027, 1, 24),
    );

    final goal = provider.activeGoal;
    expect(goal, isNotNull);
    expect(goal!.name, 'New Headphones');
    expect(goal.progressRatio(provider.currentSavedCentavos), 0.25);
    expect(goal.remainingCentavos(provider.currentSavedCentavos), 750000);

    final pace = goal.dailyPaceCentavos(
      provider.currentSavedCentavos,
      now: DateTime(2026, 12, 24),
    );
    // 31 days from Dec 24 to Jan 24 -> ceil(750000 / 31) = 24194 centavos
    expect(pace, 24194);
  });

  test('ThemeProvider persists light/dark preference in SQLite', () async {
    final themeProvider = ThemeProvider(repo);
    await themeProvider.load();
    expect(themeProvider.themeMode, ThemeMode.dark);

    await themeProvider.setThemeMode(ThemeMode.light);
    expect(themeProvider.themeMode, ThemeMode.light);

    // Reload from same SQLite database to verify persistence
    final reloaded = ThemeProvider(repo);
    await reloaded.load();
    expect(reloaded.themeMode, ThemeMode.light);
  });
}
