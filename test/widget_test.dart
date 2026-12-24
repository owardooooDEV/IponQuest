import 'package:flutter_test/flutter_test.dart';
import 'package:iponquest/data/database/app_database.dart';
import 'package:iponquest/data/models/money_entry.dart';
import 'package:iponquest/data/models/savings_goal.dart';
import 'package:iponquest/data/repositories/finance_repository.dart';
import 'package:iponquest/main.dart';
import 'package:iponquest/state/finance_provider.dart';
import 'package:iponquest/state/theme_provider.dart';
import 'package:material_ui/material_ui.dart';

class _InMemoryFinanceRepository extends FinanceRepository {
  _InMemoryFinanceRepository() : super(AppDatabase());

  final List<MoneyEntry> _entries = [];
  final Map<String, String> _settings = {};
  SavingsGoal? _goal;
  int _nextId = 1;

  @override
  Future<List<MoneyEntry>> getAllEntries() async {
    final copy = List<MoneyEntry>.from(_entries);
    copy.sort((a, b) {
      final dateCmp = b.entryDate.compareTo(a.entryDate);
      if (dateCmp != 0) return dateCmp;
      return b.createdAt.compareTo(a.createdAt);
    });
    return copy;
  }

  @override
  Future<MoneyEntry> insertEntry(MoneyEntry entry) async {
    final saved = entry.copyWith(id: _nextId++);
    _entries.add(saved);
    return saved;
  }

  @override
  Future<void> updateEntry(MoneyEntry entry) async {
    final idx = _entries.indexWhere((e) => e.id == entry.id);
    if (idx != -1) _entries[idx] = entry;
  }

  @override
  Future<void> deleteEntry(int id) async {
    _entries.removeWhere((e) => e.id == id);
  }

  @override
  Future<SavingsGoal?> getActiveGoal() async => _goal;

  @override
  Future<SavingsGoal> upsertActiveGoal(SavingsGoal goal) async {
    _goal = goal.id == null ? goal.copyWith(id: 1) : goal;
    return _goal!;
  }

  @override
  Future<String?> getSetting(String key) async => _settings[key];

  @override
  Future<void> setSetting(String key, String value) async {
    _settings[key] = value;
  }
}

void main() {
  late _InMemoryFinanceRepository repo;
  late FinanceProvider provider;
  late ThemeProvider themeProvider;

  setUp(() async {
    repo = _InMemoryFinanceRepository();
    provider = FinanceProvider(repo);
    themeProvider = ThemeProvider(repo);
    await provider.loadAll();
    await themeProvider.load();
  });

  testWidgets('Splash screen shows IponQuest wordmark then opens Home',
      (tester) async {
    await tester.pumpWidget(
      IponQuestApp(
        financeProvider: provider,
        themeProvider: themeProvider,
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    // Splash displays IponQuest before Home appears
    expect(find.bySemanticsLabel('IponQuest'), findsOneWidget);
    expect(find.text('Personal · Money Left'), findsNothing);

    // Wait for splash animation + hold + fade transition
    await tester.pump(const Duration(milliseconds: 2100));
    await tester.pumpAndSettle();

    expect(find.text('Personal · Money Left'), findsOneWidget);
  });

  testWidgets('Home screen renders Money Left, Today Spending, and Quick Add',
      (tester) async {
    await provider.addEntry(
      type: EntryType.income,
      amountCentavos: 150000, // ₱1,500
      category: EntryCategory.schoolMoney,
    );
    await provider.addEntry(
      type: EntryType.expense,
      amountCentavos: 12000, // ₱120
      category: EntryCategory.food,
      note: 'Lunch',
    );
    await provider.saveGoal(
      name: 'New Earbuds',
      targetAmountCentavos: 300000, // ₱3,000
      targetDate: DateTime.now().add(const Duration(days: 30)),
    );

    await tester.pumpWidget(
      IponQuestApp(
        financeProvider: provider,
        themeProvider: themeProvider,
        showSplash: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('IponQuest'), findsOneWidget);
    expect(find.text('Personal · Money Left'), findsOneWidget);
    expect(find.text("Today's Spending"), findsOneWidget);
    expect(find.text('₱120.00'), findsAtLeastNWidgets(1));
    expect(find.text('New Earbuds'), findsOneWidget);
    expect(find.byKey(const Key('add_entry_fab')), findsOneWidget);
    // Goal button only exists in the bottom navigation bar (no duplicate)
    expect(find.text('Goal'), findsOneWidget);

    // Toggle Dark -> Light mode
    expect(themeProvider.themeMode, ThemeMode.dark);
    await tester.tap(find.byKey(const Key('theme_toggle_button')));
    await tester.pumpAndSettle();
    expect(themeProvider.themeMode, ThemeMode.light);

    // Switch to Daily Log tab
    await tester.tap(find.text('Daily Log'));
    await tester.pumpAndSettle();
    expect(find.text('School money'), findsWidgets);
    expect(find.text('Food'), findsWidgets);

    // Switch to Goal tab (bottom nav bar)
    await tester.tap(find.text('Goal'));
    await tester.pumpAndSettle();
    expect(find.text('Savings Goal'), findsWidgets);
    expect(find.text('Still need ₱1,620.00'), findsOneWidget);
  });

  testWidgets('Quick Add sheet lets user add an Others expense in a few taps',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      IponQuestApp(
        financeProvider: provider,
        themeProvider: themeProvider,
        showSplash: false,
      ),
    );
    await tester.pumpAndSettle();

    // Open Quick Add sheet via Floating Action Button (+)
    await tester.tap(find.byKey(const Key('add_entry_fab')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('₱0'), findsOneWidget);
    expect(find.text('.00'), findsOneWidget);

    // Tap 1, 0, 0 on built-in numeric keypad
    await tester.tap(find.text('1'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('0').last);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('0').last);
    await tester.pump(const Duration(milliseconds: 100));

    // Select Others category and type custom label
    await tester.tap(find.text('Others'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.enterText(
      find.widgetWithText(
        TextField,
        'Specify category (e.g., Load, Coffee)',
      ),
      'Mobile Load',
    );
    await tester.pump(const Duration(milliseconds: 100));

    // Ensure Save button is visible and tap it
    await tester.ensureVisible(find.text('Add Expense'));
    await tester.tap(find.text('Add Expense'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(provider.entries.length, 1);
    expect(provider.entries.first.displayCategory, 'Mobile Load');
    expect(provider.entries.first.amountCentavos, 10000);
    expect(provider.entries.first.paymentMethod, PaymentMethod.cash);
  });
}
