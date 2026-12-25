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

  test('Cash and GCash balances track independently and sum to Total',
      () async {
    await provider.addEntry(
      type: EntryType.income,
      amountCentavos: 200000, // ₱2,000.00 Cash
      category: EntryCategory.schoolMoney,
      paymentMethod: PaymentMethod.cash,
    );
    await provider.addEntry(
      type: EntryType.income,
      amountCentavos: 150000, // ₱1,500.00 GCash
      category: EntryCategory.work,
      paymentMethod: PaymentMethod.gcash,
    );
    await provider.addEntry(
      type: EntryType.expense,
      amountCentavos: 35000, // ₱350.00 Cash
      category: EntryCategory.food,
      paymentMethod: PaymentMethod.cash,
    );
    await provider.addEntry(
      type: EntryType.expense,
      amountCentavos: 12550, // ₱125.50 GCash
      category: EntryCategory.transport,
      paymentMethod: PaymentMethod.gcash,
    );

    expect(provider.cashBalanceCentavos, 165000);
    expect(provider.gcashBalanceCentavos, 137450);
    expect(
      provider.moneyLeftCentavos,
      provider.cashBalanceCentavos + provider.gcashBalanceCentavos,
    );
    expect(provider.moneyLeftCentavos, 302450);
  });

  test('Transfers move funds between wallets without counting as income/expense',
      () async {
    final today = DateTime(2026, 12, 25);
    await provider.addEntry(
      type: EntryType.income,
      amountCentavos: 100000, // ₱1,000.00 Cash
      category: EntryCategory.schoolMoney,
      paymentMethod: PaymentMethod.cash,
      date: today,
    );

    // Cash-in: Cash -> GCash ₱400.00
    await provider.addEntry(
      type: EntryType.transfer,
      amountCentavos: 40000,
      category: EntryCategory.transfer,
      paymentMethod: PaymentMethod.cash,
      toWallet: PaymentMethod.gcash,
      date: today,
    );

    // Cash-out: GCash -> Cash ₱150.00
    await provider.addEntry(
      type: EntryType.transfer,
      amountCentavos: 15000,
      category: EntryCategory.transfer,
      paymentMethod: PaymentMethod.gcash,
      toWallet: PaymentMethod.cash,
      date: today,
    );

    expect(provider.cashBalanceCentavos, 75000); // 1000 - 400 + 150
    expect(provider.gcashBalanceCentavos, 25000); // 0 + 400 - 150
    expect(provider.moneyLeftCentavos, 100000); // Unchanged!
    expect(provider.totalIncomeCentavos, 100000); // Transfers excluded
    expect(provider.totalExpenseCentavos, 0); // Transfers excluded
    expect(provider.spentForDate('2026-12-25'), 0);

    // Daily Log group totals also exclude transfers
    final groups = provider.groupedByDate();
    expect(groups.length, 1);
    expect(groups.first.entries.length, 3);
    expect(groups.first.incomeCentavos, 100000);
    expect(groups.first.expenseCentavos, 0);
  });

  test('Daily Log filters by wallet (Cash / GCash) including transfers',
      () async {
    await provider.addEntry(
      type: EntryType.expense,
      amountCentavos: 5000,
      category: EntryCategory.food,
      paymentMethod: PaymentMethod.cash,
    );
    await provider.addEntry(
      type: EntryType.expense,
      amountCentavos: 9000,
      category: EntryCategory.transport,
      paymentMethod: PaymentMethod.gcash,
    );
    await provider.addEntry(
      type: EntryType.transfer,
      amountCentavos: 20000,
      category: EntryCategory.transfer,
      paymentMethod: PaymentMethod.cash,
      toWallet: PaymentMethod.gcash,
    );

    final cashOnly = provider.groupedByDate(walletFilter: PaymentMethod.cash);
    expect(cashOnly.first.entries.length, 2); // Cash expense + transfer

    final gcashOnly = provider.groupedByDate(walletFilter: PaymentMethod.gcash);
    expect(gcashOnly.first.entries.length, 2); // GCash expense + transfer

    final transfersOnly =
        provider.groupedByDate(typeFilter: EntryType.transfer);
    expect(transfersOnly.first.entries.length, 1);
    expect(
      transfersOnly.first.entries.first.displayCategory,
      'Cash-in (Cash → GCash)',
    );
  });

  test('Validation blocks expenses and transfers that would make a wallet negative',
      () async {
    // 0 balance in Cash -> expense blocked
    expect(
      provider.validateSufficientBalance(
        type: EntryType.expense,
        wallet: PaymentMethod.cash,
        amountCentavos: 5000,
      ),
      isNotNull,
    );

    // 0 balance in Cash -> transfer Cash -> GCash blocked
    expect(
      provider.validateSufficientBalance(
        type: EntryType.transfer,
        wallet: PaymentMethod.cash,
        amountCentavos: 5000,
      ),
      isNotNull,
    );

    // Add ₱200.00 to Cash
    await provider.addEntry(
      type: EntryType.income,
      amountCentavos: 20000,
      category: EntryCategory.schoolMoney,
      paymentMethod: PaymentMethod.cash,
    );

    // Transferring ₱200.00 is valid; transferring ₱200.01 is blocked
    expect(
      provider.validateSufficientBalance(
        type: EntryType.transfer,
        wallet: PaymentMethod.cash,
        amountCentavos: 20000,
      ),
      isNull,
    );
    expect(
      provider.validateSufficientBalance(
        type: EntryType.transfer,
        wallet: PaymentMethod.cash,
        amountCentavos: 20001,
      ),
      isNotNull,
    );

    // Editing an existing ₱150.00 expense to ₱200.00 is valid (excludes its own delta)
    final expense = await provider.addEntry(
      type: EntryType.expense,
      amountCentavos: 15000,
      category: EntryCategory.food,
      paymentMethod: PaymentMethod.cash,
    );
    expect(
      provider.validateSufficientBalance(
        type: EntryType.expense,
        wallet: PaymentMethod.cash,
        amountCentavos: 20000,
        excludingEntry: expense,
      ),
      isNull,
    );
    expect(
      provider.validateSufficientBalance(
        type: EntryType.expense,
        wallet: PaymentMethod.cash,
        amountCentavos: 25000,
        excludingEntry: expense,
      ),
      isNotNull,
    );
  });
}
