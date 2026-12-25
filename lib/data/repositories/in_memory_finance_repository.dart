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
  SavingsGoal? _goal;
  int _nextEntryId = 1;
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
  Future<SavingsGoal?> getActiveGoal() async => _goal;

  @override
  Future<SavingsGoal> upsertActiveGoal(SavingsGoal goal) async {
    _goal = goal.id == null ? goal.copyWith(id: 1) : goal;
    return _goal!;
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
