import 'package:flutter/foundation.dart';

import '../core/utils/currency_formatter.dart';
import '../data/models/daily_budget.dart';
import '../data/models/money_entry.dart';
import '../data/models/notification_draft.dart';
import '../data/models/savings_goal.dart';
import '../data/repositories/finance_repository.dart';

class FinanceProvider extends ChangeNotifier {
  FinanceProvider(this._repository);

  final FinanceRepository _repository;

  List<MoneyEntry> _entries = const [];
  List<SavingsGoal> _goals = const [];
  Map<String, DailyBudget> _dailyBudgets = const {};
  List<NotificationDraft> _pendingDrafts = const [];
  bool _isLoading = true;

  List<MoneyEntry> get entries => _entries;
  List<SavingsGoal> get goals => _goals;
  SavingsGoal? get activeGoal => _goals.isEmpty ? null : _goals.first;
  Map<String, DailyBudget> get dailyBudgets => _dailyBudgets;
  List<NotificationDraft> get pendingDrafts => _pendingDrafts;
  bool get isLoading => _isLoading;

  String get todayKey => CurrencyFormatter.toDateKey(DateTime.now());

  /// Total earned across all non-transfer income entries.
  int get totalIncomeCentavos => _entries
      .where((e) => e.type == EntryType.income)
      .fold(0, (sum, e) => sum + e.amountCentavos);

  /// Total spent across all non-transfer expense entries.
  int get totalExpenseCentavos => _entries
      .where((e) => e.type == EntryType.expense)
      .fold(0, (sum, e) => sum + e.amountCentavos);

  /// Net balance across all wallets (transfers cancel out).
  int get moneyLeftCentavos => totalIncomeCentavos - totalExpenseCentavos;

  /// Balance for a specific wallet (Cash or GCash), including transfers.
  int balanceForWallet(PaymentMethod wallet) =>
      _entries.fold(0, (sum, e) => sum + e.deltaForWallet(wallet));

  int get cashBalanceCentavos => balanceForWallet(PaymentMethod.cash);
  int get gcashBalanceCentavos => balanceForWallet(PaymentMethod.gcash);

  /// Available balance in [wallet], optionally excluding [excludingEntry]
  /// (for accurate validation while editing an existing entry).
  int availableBalanceForWallet(
    PaymentMethod wallet, {
    MoneyEntry? excludingEntry,
  }) {
    final current = balanceForWallet(wallet);
    if (excludingEntry == null) return current;
    return current - excludingEntry.deltaForWallet(wallet);
  }

  /// Validates that an expense or transfer will not make [wallet] negative.
  /// Returns an error message if insufficient funds, or `null` if valid.
  String? validateSufficientBalance({
    required EntryType type,
    required PaymentMethod wallet,
    required int amountCentavos,
    MoneyEntry? excludingEntry,
  }) {
    if (type == EntryType.income) return null;
    final available = availableBalanceForWallet(
      wallet,
      excludingEntry: excludingEntry,
    );
    if (available <= 0) {
      return 'Not enough ${wallet.label} balance (${CurrencyFormatter.formatCentavos(0)} available).';
    }
    if (amountCentavos > available) {
      final action = type == EntryType.transfer ? 'transfer' : 'spend';
      return 'Cannot $action more than your ${wallet.label} balance (${CurrencyFormatter.formatCentavos(available)} available).';
    }
    return null;
  }

  /// Effective savings toward goal (floored at ₱0.00).
  int get currentSavedCentavos =>
      moneyLeftCentavos > 0 ? moneyLeftCentavos : 0;

  /// Expense spending for a given date key (excludes transfers).
  int spentForDate(String dateKey) => _entries
      .where((e) => e.entryDate == dateKey && e.type == EntryType.expense)
      .fold(0, (sum, e) => sum + e.amountCentavos);

  int get todaySpendingCentavos => spentForDate(todayKey);

  int get todayIncomeCentavos => _entries
      .where((e) => e.entryDate == todayKey && e.type == EntryType.income)
      .fold(0, (sum, e) => sum + e.amountCentavos);

  List<MoneyEntry> get todayEntries =>
      _entries.where((e) => e.entryDate == todayKey).toList();

  DailyBudget? budgetForDate(String dateKey) => _dailyBudgets[dateKey];
  DailyBudget? get todayBudget => _dailyBudgets[todayKey];

  /// Groups entries by date (descending), optionally filtered by [typeFilter]
  /// and/or [walletFilter]. Transfers are included in the group list but do not
  /// inflate daily income/expense totals.
  List<DailyLogGroup> groupedByDate({
    EntryType? typeFilter,
    PaymentMethod? walletFilter,
  }) {
    final filtered = _entries.where((e) {
      if (typeFilter != null && e.type != typeFilter) return false;
      if (walletFilter != null && !e.involvesWallet(walletFilter)) return false;
      return true;
    }).toList();

    final Map<String, List<MoneyEntry>> byDate = {};
    for (final entry in filtered) {
      byDate.putIfAbsent(entry.entryDate, () => []).add(entry);
    }

    final sortedKeys = byDate.keys.toList()..sort((a, b) => b.compareTo(a));

    return sortedKeys.map((dateKey) {
      final list = byDate[dateKey]!;
      int income = 0;
      int expense = 0;
      for (final item in list) {
        if (item.type == EntryType.income) {
          income += item.amountCentavos;
        } else if (item.type == EntryType.expense) {
          expense += item.amountCentavos;
        }
      }
      return DailyLogGroup(
        dateKey: dateKey,
        entries: list,
        incomeCentavos: income,
        expenseCentavos: expense,
      );
    }).toList();
  }

  Future<void> loadAll() async {
    _isLoading = true;
    notifyListeners();
    try {
      final results = await Future.wait([
        _repository.getAllEntries(),
        _repository.getAllGoals(),
        _repository.getAllDailyBudgets(),
        _repository.getPendingDrafts(),
      ]);
      _entries = results[0] as List<MoneyEntry>;
      _goals = results[1] as List<SavingsGoal>;
      _dailyBudgets = results[2] as Map<String, DailyBudget>;
      _pendingDrafts = results[3] as List<NotificationDraft>;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<MoneyEntry> addEntry({
    required EntryType type,
    required int amountCentavos,
    required EntryCategory category,
    String? customCategory,
    PaymentMethod paymentMethod = PaymentMethod.cash,
    PaymentMethod? toWallet,
    String? note,
    DateTime? date,
  }) async {
    final now = DateTime.now();
    final isTransfer = type == EntryType.transfer;
    final entry = MoneyEntry(
      type: type,
      amountCentavos: amountCentavos,
      category: isTransfer ? EntryCategory.transfer : category,
      customCategory:
          (!isTransfer && category == EntryCategory.others)
              ? customCategory
              : null,
      paymentMethod: paymentMethod,
      toWallet: isTransfer ? (toWallet ?? paymentMethod.opposite) : null,
      note: note,
      entryDate: CurrencyFormatter.toDateKey(date ?? now),
      createdAt: now,
      updatedAt: now,
    );
    final inserted = await _repository.insertEntry(entry);
    _entries = await _repository.getAllEntries();
    notifyListeners();
    return inserted;
  }

  Future<void> updateEntry(MoneyEntry entry) async {
    final isTransfer = entry.type == EntryType.transfer;
    final updated = entry.copyWith(
      category: isTransfer ? EntryCategory.transfer : entry.category,
      toWallet: isTransfer
          ? (entry.toWallet ?? entry.paymentMethod.opposite)
          : null,
      clearToWallet: !isTransfer,
      clearCustomCategory: isTransfer || entry.category != EntryCategory.others,
      updatedAt: DateTime.now(),
    );
    await _repository.updateEntry(updated);
    _entries = await _repository.getAllEntries();
    notifyListeners();
  }

  /// Deletes the entry with [id] and returns the deleted [MoneyEntry] for Undo.
  Future<MoneyEntry?> deleteEntry(int id) async {
    final idx = _entries.indexWhere((e) => e.id == id);
    final removed = idx == -1 ? null : _entries[idx];
    await _repository.deleteEntry(id);
    _entries = _entries.where((e) => e.id != id).toList();
    notifyListeners();
    return removed;
  }

  /// Restores a previously deleted entry (used by the Undo snackbar).
  Future<void> restoreEntry(MoneyEntry entry) async {
    await _repository.insertEntry(entry);
    _entries = await _repository.getAllEntries();
    notifyListeners();
  }

  Future<SavingsGoal> saveGoal({
    int? id,
    required String name,
    required int targetAmountCentavos,
    required DateTime targetDate,
  }) async {
    final now = DateTime.now();
    final existing = id == null
        ? null
        : _goals.cast<SavingsGoal?>().firstWhere(
              (g) => g?.id == id,
              orElse: () => null,
            );
    final goal = SavingsGoal(
      id: id,
      name: name.trim(),
      targetAmountCentavos: targetAmountCentavos,
      targetDate: CurrencyFormatter.toDateKey(targetDate),
      isActive: true,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    final saved = await _repository.upsertActiveGoal(goal);
    _goals = await _repository.getAllGoals();
    notifyListeners();
    return saved;
  }

  Future<SavingsGoal?> deleteGoal(int id) async {
    final idx = _goals.indexWhere((g) => g.id == id);
    final removed = idx == -1 ? null : _goals[idx];
    await _repository.deleteGoal(id);
    _goals = _goals.where((g) => g.id != id).toList();
    notifyListeners();
    return removed;
  }

  Future<void> restoreGoal(SavingsGoal goal) async {
    await _repository.insertGoal(goal);
    _goals = await _repository.getAllGoals();
    notifyListeners();
  }

  Future<void> saveDailyBudget({
    required DateTime date,
    required int limitCentavos,
  }) async {
    final key = CurrencyFormatter.toDateKey(date);
    final existing = _dailyBudgets[key];
    final now = DateTime.now();
    final budget = DailyBudget(
      budgetDate: key,
      limitCentavos: limitCentavos,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    await _repository.upsertDailyBudget(budget);
    _dailyBudgets = Map<String, DailyBudget>.from(_dailyBudgets)
      ..[key] = budget;
    notifyListeners();
  }

  Future<void> deleteDailyBudget(String dateKey) async {
    await _repository.deleteDailyBudget(dateKey);
    _dailyBudgets = Map<String, DailyBudget>.from(_dailyBudgets)
      ..remove(dateKey);
    notifyListeners();
  }

  Future<bool> ingestDraft(NotificationDraft draft) async {
    final inserted = await _repository.insertDraftIfNew(draft);
    if (inserted == null) return false;
    _pendingDrafts = await _repository.getPendingDrafts();
    notifyListeners();
    return true;
  }

  Future<void> confirmDraft(
    NotificationDraft draft, {
    EntryCategory? category,
    String? customCategory,
    String? note,
  }) async {
    if (draft.id == null) return;
    await addEntry(
      type: draft.type,
      amountCentavos: draft.amountCentavos,
      category: category ?? draft.suggestedCategory,
      customCategory: customCategory ??
          draft.suggestedCustomCategory ??
          draft.displayLabel,
      paymentMethod: PaymentMethod.gcash,
      note: note ?? draft.rawText,
      date: CurrencyFormatter.fromDateKey(draft.entryDate),
    );
    await _repository.updateDraftStatus(draft.id!, DraftStatus.confirmed);
    _pendingDrafts = await _repository.getPendingDrafts();
    notifyListeners();
  }

  Future<void> markDraftConfirmed(int draftId) async {
    await _repository.updateDraftStatus(draftId, DraftStatus.confirmed);
    _pendingDrafts = await _repository.getPendingDrafts();
    notifyListeners();
  }

  Future<void> discardDraft(int draftId) async {
    await _repository.updateDraftStatus(draftId, DraftStatus.discarded);
    _pendingDrafts = await _repository.getPendingDrafts();
    notifyListeners();
  }
}
