import '../database/app_database.dart';
import '../models/daily_budget.dart';
import '../models/money_entry.dart';
import '../models/notification_draft.dart';
import '../models/savings_goal.dart';
import 'finance_repository.dart';

/// In-memory repository used for fast deterministic widget tests.
class InMemoryFinanceRepository extends FinanceRepository {
  InMemoryFinanceRepository() : super(AppDatabase());

  final List<MoneyEntry> _entries = [];
  final Map<String, DailyBudget> _budgets = {};
  final List<NotificationDraft> _drafts = [];
  final Map<String, String> _settings = {};
  final List<SavingsGoal> _goals = [];
  int _nextEntryId = 1;
  int _nextGoalId = 1;
  int _nextDraftId = 1;

  @override
  Future<List<MoneyEntry>> getAllEntries() async {
    final copy = List<MoneyEntry>.from(_entries);
    copy.sort((a, b) {
      final dateCmp = b.entryDate.compareTo(a.entryDate);
      if (dateCmp != 0) return dateCmp;
      final timeCmp = b.createdAt.compareTo(a.createdAt);
      if (timeCmp != 0) return timeCmp;
      return (b.id ?? 0).compareTo(a.id ?? 0);
    });
    return copy;
  }

  @override
  Future<MoneyEntry> insertEntry(MoneyEntry entry) async {
    final id = entry.id ?? _nextEntryId++;
    if (id >= _nextEntryId) _nextEntryId = id + 1;
    _entries.removeWhere((e) => e.id == id);
    final saved = entry.copyWith(id: id);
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
  Future<List<SavingsGoal>> getAllGoals() async {
    final copy = List<SavingsGoal>.from(_goals.where((g) => g.isActive));
    copy.sort((a, b) => a.targetDate.compareTo(b.targetDate));
    return copy;
  }

  @override
  Future<SavingsGoal?> getActiveGoal() async {
    final all = await getAllGoals();
    return all.isEmpty ? null : all.first;
  }

  @override
  Future<SavingsGoal> insertGoal(SavingsGoal goal) async {
    final id = goal.id ?? _nextGoalId++;
    if (id >= _nextGoalId) _nextGoalId = id + 1;
    _goals.removeWhere((g) => g.id == id);
    final saved = goal.copyWith(id: id);
    _goals.add(saved);
    return saved;
  }

  @override
  Future<void> updateGoal(SavingsGoal goal) async {
    final idx = _goals.indexWhere((g) => g.id == goal.id);
    if (idx != -1) _goals[idx] = goal;
  }

  @override
  Future<void> deleteGoal(int id) async {
    _goals.removeWhere((g) => g.id == id);
  }

  @override
  Future<SavingsGoal> upsertActiveGoal(SavingsGoal goal) async {
    if (goal.id != null) {
      await updateGoal(goal);
      return goal;
    }
    return insertGoal(goal);
  }

  @override
  Future<Map<String, DailyBudget>> getAllDailyBudgets() async =>
      Map<String, DailyBudget>.from(_budgets);

  @override
  Future<void> upsertDailyBudget(DailyBudget budget) async {
    _budgets[budget.budgetDate] = budget;
  }

  @override
  Future<void> deleteDailyBudget(String budgetDate) async {
    _budgets.remove(budgetDate);
  }

  @override
  Future<List<NotificationDraft>> getPendingDrafts() async => _drafts
      .where((d) => d.status == DraftStatus.pending)
      .toList()
    ..sort((a, b) => b.capturedAt.compareTo(a.capturedAt));

  @override
  Future<NotificationDraft?> insertDraftIfNew(NotificationDraft draft) async {
    final exists = _drafts.any((d) => d.dedupeKey == draft.dedupeKey);
    if (exists) return null;
    final saved = draft.copyWith(id: _nextDraftId++);
    _drafts.add(saved);
    return saved;
  }

  @override
  Future<void> updateDraftStatus(int id, DraftStatus status) async {
    final idx = _drafts.indexWhere((d) => d.id == id);
    if (idx != -1) {
      _drafts[idx] = _drafts[idx].copyWith(status: status);
    }
  }

  @override
  Future<String?> getSetting(String key) async => _settings[key];

  @override
  Future<void> setSetting(String key, String value) async {
    _settings[key] = value;
  }
}
