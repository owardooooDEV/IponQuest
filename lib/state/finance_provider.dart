import 'package:flutter/foundation.dart';

import '../core/utils/currency_formatter.dart';
import '../data/models/money_entry.dart';
import '../data/models/savings_goal.dart';
import '../data/repositories/finance_repository.dart';

class FinanceProvider extends ChangeNotifier {
  FinanceProvider(this._repository);

  final FinanceRepository _repository;

  List<MoneyEntry> _entries = const [];
  SavingsGoal? _activeGoal;
  bool _isLoading = true;

  List<MoneyEntry> get entries => _entries;
  SavingsGoal? get activeGoal => _activeGoal;
  bool get isLoading => _isLoading;

  String get todayKey => CurrencyFormatter.toDateKey(DateTime.now());

  int get totalIncomeCentavos => _entries
      .where((e) => e.type == EntryType.income)
      .fold(0, (sum, e) => sum + e.amountCentavos);

  int get totalExpenseCentavos => _entries
      .where((e) => e.type == EntryType.expense)
      .fold(0, (sum, e) => sum + e.amountCentavos);

  /// Net balance (Money Left).
  int get moneyLeftCentavos => totalIncomeCentavos - totalExpenseCentavos;

  /// Effective savings toward goal (floored at ₱0).
  int get currentSavedCentavos =>
      moneyLeftCentavos > 0 ? moneyLeftCentavos : 0;

  int get todaySpendingCentavos => _entries
      .where((e) => e.entryDate == todayKey && e.type == EntryType.expense)
      .fold(0, (sum, e) => sum + e.amountCentavos);

  int get todayIncomeCentavos => _entries
      .where((e) => e.entryDate == todayKey && e.type == EntryType.income)
      .fold(0, (sum, e) => sum + e.amountCentavos);

  List<MoneyEntry> get todayEntries =>
      _entries.where((e) => e.entryDate == todayKey).toList();

  /// Groups entries by date (descending), optionally filtered by [typeFilter].
  List<DailyLogGroup> groupedByDate({EntryType? typeFilter}) {
    final filtered = typeFilter == null
        ? _entries
        : _entries.where((e) => e.type == typeFilter).toList();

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
        } else {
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
        _repository.getActiveGoal(),
      ]);
      _entries = results[0] as List<MoneyEntry>;
      _activeGoal = results[1] as SavingsGoal?;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addEntry({
    required EntryType type,
    required int amountCentavos,
    required EntryCategory category,
    String? customCategory,
    PaymentMethod paymentMethod = PaymentMethod.cash,
    String? note,
    DateTime? date,
  }) async {
    final now = DateTime.now();
    final entry = MoneyEntry(
      type: type,
      amountCentavos: amountCentavos,
      category: category,
      customCategory: category == EntryCategory.others ? customCategory : null,
      paymentMethod: paymentMethod,
      note: note,
      entryDate: CurrencyFormatter.toDateKey(date ?? now),
      createdAt: now,
      updatedAt: now,
    );
    await _repository.insertEntry(entry);
    _entries = await _repository.getAllEntries();
    notifyListeners();
  }

  Future<void> updateEntry(MoneyEntry entry) async {
    final updated = entry.copyWith(updatedAt: DateTime.now());
    await _repository.updateEntry(updated);
    _entries = await _repository.getAllEntries();
    notifyListeners();
  }

  Future<void> deleteEntry(int id) async {
    await _repository.deleteEntry(id);
    _entries = _entries.where((e) => e.id != id).toList();
    notifyListeners();
  }

  Future<void> saveGoal({
    required String name,
    required int targetAmountCentavos,
    required DateTime targetDate,
  }) async {
    final now = DateTime.now();
    final goal = SavingsGoal(
      id: _activeGoal?.id,
      name: name.trim(),
      targetAmountCentavos: targetAmountCentavos,
      targetDate: CurrencyFormatter.toDateKey(targetDate),
      isActive: true,
      createdAt: _activeGoal?.createdAt ?? now,
      updatedAt: now,
    );
    _activeGoal = await _repository.upsertActiveGoal(goal);
    notifyListeners();
  }
}
