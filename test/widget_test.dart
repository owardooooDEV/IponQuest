import 'package:flutter_test/flutter_test.dart';
import 'package:iponquest/data/models/money_entry.dart';
import 'package:iponquest/data/repositories/in_memory_finance_repository.dart';
import 'package:iponquest/main.dart';
import 'package:iponquest/state/finance_provider.dart';
import 'package:iponquest/state/theme_provider.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late InMemoryFinanceRepository repo;
  late FinanceProvider provider;
  late ThemeProvider themeProvider;

  setUp(() async {
    repo = InMemoryFinanceRepository();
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
    expect(find.text('Wallets'), findsOneWidget);
    expect(find.text('Cash'), findsAtLeastNWidgets(1));
    expect(find.text('GCash'), findsAtLeastNWidgets(1));
    expect(find.byKey(const Key('add_entry_fab')), findsOneWidget);
    // Goal button only exists in the bottom navigation bar (no duplicate)
    expect(find.text('Goal'), findsOneWidget);

    // Toggle Dark -> Light mode (while top bar is visible)
    expect(themeProvider.themeMode, ThemeMode.dark);
    await tester.tap(find.byKey(const Key('theme_toggle_button')));
    await tester.pumpAndSettle();
    expect(themeProvider.themeMode, ThemeMode.light);

    await tester.scrollUntilVisible(
      find.text('New Earbuds'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('New Earbuds'), findsOneWidget);

    // Switch to Daily Log tab
    await tester.tap(find.text('Daily Log'));
    await tester.pumpAndSettle();
    expect(find.text('School money'), findsWidgets);
    expect(find.text('Food'), findsWidgets);

    // Switch to Goal tab (bottom nav bar)
    await tester.tap(find.text('Goal'));
    await tester.pumpAndSettle();
    expect(find.text('Savings Goals'), findsOneWidget);
    expect(find.text('Still need ₱1,620.00'), findsOneWidget);
  });

  testWidgets('Quick Add sheet lets user add an Others expense in a few taps',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Seed Cash balance so the ₱100.00 expense passes sufficient-balance check
    await provider.addEntry(
      type: EntryType.income,
      amountCentavos: 50000,
      category: EntryCategory.schoolMoney,
      paymentMethod: PaymentMethod.cash,
    );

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

    expect(provider.entries.length, 2);
    final expense =
        provider.entries.firstWhere((e) => e.type == EntryType.expense);
    expect(expense.displayCategory, 'Mobile Load');
    expect(expense.amountCentavos, 10000);
    expect(expense.paymentMethod, PaymentMethod.cash);
  });
}
