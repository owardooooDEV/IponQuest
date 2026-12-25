import 'dart:io';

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

  test('SQLite v2 -> v3 migration preserves all saved data losslessly',
      () async {
    final tempDir = Directory.systemTemp.createTempSync('iponquest_mig_');
    final tempPath = '${tempDir.path}${Platform.pathSeparator}test_v2.db';
    addTearDown(() async {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });
    final v2Db = await databaseFactoryFfi.openDatabase(
      tempPath,
      options: OpenDatabaseOptions(
        version: 2,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE transactions (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              type TEXT NOT NULL CHECK (type IN ('income', 'expense')),
              amount_centavos INTEGER NOT NULL CHECK (amount_centavos > 0),
              category TEXT NOT NULL,
              custom_category TEXT,
              payment_method TEXT NOT NULL DEFAULT 'cash' CHECK (payment_method IN ('cash', 'gcash')),
              note TEXT,
              entry_date TEXT NOT NULL,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE savings_goals (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL,
              target_amount_centavos INTEGER NOT NULL CHECK (target_amount_centavos > 0),
              target_date TEXT NOT NULL,
              is_active INTEGER NOT NULL DEFAULT 1,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE app_settings (
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL
            )
          ''');
        },
      ),
    );

    final nowIso = DateTime(2026, 12, 24, 10, 0).toIso8601String();
    await v2Db.insert('transactions', {
      'id': 42,
      'type': 'income',
      'amount_centavos': 150000,
      'category': 'school_money',
      'custom_category': null,
      'payment_method': 'cash',
      'note': 'Weekly allowance',
      'entry_date': '2026-12-24',
      'created_at': nowIso,
      'updated_at': nowIso,
    });
    await v2Db.insert('app_settings', {'key': 'theme_mode', 'value': 'light'});
    await v2Db.close();

    // Open same DB with v3 AppDatabase -> triggers _migrateV2ToV3
    final upgradedDb = AppDatabase(
      databasePathOverride: tempPath,
      databaseFactoryOverride: databaseFactoryFfi,
    );
    final upgradedRepo = FinanceRepository(upgradedDb);
    final upgradedProvider = FinanceProvider(upgradedRepo);
    await upgradedProvider.loadAll();

    // Existing row preserved with exact id, amount, note
    expect(upgradedProvider.entries.length, 1);
    expect(upgradedProvider.entries.first.id, 42);
    expect(upgradedProvider.entries.first.amountCentavos, 150000);
    expect(upgradedProvider.entries.first.note, 'Weekly allowance');
    expect(await upgradedRepo.getSetting('theme_mode'), 'light');

    // New v3 capabilities (transfer, daily_budgets) work immediately
    await upgradedProvider.addEntry(
      type: EntryType.transfer,
      amountCentavos: 50000,
      category: EntryCategory.transfer,
      paymentMethod: PaymentMethod.cash,
      toWallet: PaymentMethod.gcash,
    );
    expect(upgradedProvider.cashBalanceCentavos, 100000);
    expect(upgradedProvider.gcashBalanceCentavos, 50000);
    expect(upgradedProvider.moneyLeftCentavos, 150000);

    await upgradedDb.close();
  });

  test('Delete and restore entry (Undo) preserves exact balance and fields',
      () async {
    final added = await provider.addEntry(
      type: EntryType.expense,
      amountCentavos: 18500,
      category: EntryCategory.food,
      paymentMethod: PaymentMethod.gcash,
      note: 'Ramen',
    );
    expect(provider.entries.length, 1);

    final deleted = await provider.deleteEntry(added.id!);
    expect(deleted, isNotNull);
    expect(provider.entries, isEmpty);

    await provider.restoreEntry(deleted!);
    expect(provider.entries.length, 1);
    expect(provider.entries.first.id, added.id);
    expect(provider.entries.first.note, 'Ramen');
    expect(provider.gcashBalanceCentavos, -18500);
  });

  test('Multiple savings goals persist, edit independently, and support delete + Undo',
      () async {
    final g1 = await provider.saveGoal(
      name: 'New Earbuds',
      targetAmountCentavos: 300000,
      targetDate: DateTime(2027, 2, 1),
    );
    final g2 = await provider.saveGoal(
      name: 'Emergency Fund',
      targetAmountCentavos: 1000000,
      targetDate: DateTime(2027, 6, 1),
    );

    expect(provider.goals.length, 2);

    // Edit g1 without affecting g2
    await provider.saveGoal(
      id: g1.id,
      name: 'Sony Earbuds',
      targetAmountCentavos: 350000,
      targetDate: DateTime(2027, 2, 1),
    );
    expect(provider.goals.length, 2);
    expect(provider.goals.first.name, 'Sony Earbuds');
    expect(provider.goals.last.id, g2.id);

    // Delete g2 and restore via Undo
    final removed = await provider.deleteGoal(g2.id!);
    expect(removed, isNotNull);
    expect(provider.goals.length, 1);

    await provider.restoreGoal(removed!);
    expect(provider.goals.length, 2);
  });
}
