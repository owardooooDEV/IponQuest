import '../database/app_database.dart';
import '../models/money_entry.dart';
import '../models/savings_goal.dart';
import 'finance_repository.dart';

/// In-memory repository used only for quick Flutter Web browser previews
/// (Android uses real SQLite via [FinanceRepository]).
class InMemoryFinanceRepository extends FinanceRepository {
  InMemoryFinanceRepository() : super(AppDatabase());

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
