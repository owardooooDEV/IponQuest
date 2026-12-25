import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';
import '../models/daily_budget.dart';
import '../models/money_entry.dart';
import '../models/notification_draft.dart';
import '../models/savings_goal.dart';

class FinanceRepository {
  FinanceRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  Future<List<MoneyEntry>> getAllEntries() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'transactions',
      orderBy: 'entry_date DESC, created_at DESC, id DESC',
    );
    return rows.map(MoneyEntry.fromMap).toList();
  }

  Future<MoneyEntry> insertEntry(MoneyEntry entry) async {
    final db = await _appDatabase.database;
    final id = await db.insert(
      'transactions',
      entry.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return entry.copyWith(id: id);
  }

  Future<void> updateEntry(MoneyEntry entry) async {
    if (entry.id == null) {
      throw ArgumentError('Cannot update a MoneyEntry without an id.');
    }
    final db = await _appDatabase.database;
    await db.update(
      'transactions',
      entry.toMap(),
      where: 'id = ?',
      whereArgs: [entry.id],
    );
  }

  Future<void> deleteEntry(int id) async {
    final db = await _appDatabase.database;
    await db.delete(
      'transactions',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<SavingsGoal>> getAllGoals() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'savings_goals',
      where: 'is_active = 1',
      orderBy: 'target_date ASC, created_at ASC, id ASC',
    );
    return rows.map(SavingsGoal.fromMap).toList();
  }

  Future<SavingsGoal?> getActiveGoal() async {
    final goals = await getAllGoals();
    return goals.isEmpty ? null : goals.first;
  }

  Future<SavingsGoal> insertGoal(SavingsGoal goal) async {
    final db = await _appDatabase.database;
    final id = await db.insert(
      'savings_goals',
      goal.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return goal.copyWith(id: id);
  }

  Future<void> updateGoal(SavingsGoal goal) async {
    if (goal.id == null) {
      throw ArgumentError('Cannot update a SavingsGoal without an id.');
    }
    final db = await _appDatabase.database;
    await db.update(
      'savings_goals',
      goal.toMap(),
      where: 'id = ?',
      whereArgs: [goal.id],
    );
  }

  Future<void> deleteGoal(int id) async {
    final db = await _appDatabase.database;
    await db.delete(
      'savings_goals',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<SavingsGoal> upsertActiveGoal(SavingsGoal goal) async {
    if (goal.id != null) {
      await updateGoal(goal);
      return goal;
    }
    return insertGoal(goal);
  }

  Future<Map<String, DailyBudget>> getAllDailyBudgets() async {
    final db = await _appDatabase.database;
    final rows = await db.query('daily_budgets', orderBy: 'budget_date DESC');
    return {
      for (final row in rows)
        row['budget_date'] as String: DailyBudget.fromMap(row),
    };
  }

  Future<void> upsertDailyBudget(DailyBudget budget) async {
    final db = await _appDatabase.database;
    await db.insert(
      'daily_budgets',
      budget.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteDailyBudget(String budgetDate) async {
    final db = await _appDatabase.database;
    await db.delete(
      'daily_budgets',
      where: 'budget_date = ?',
      whereArgs: [budgetDate],
    );
  }

  Future<List<NotificationDraft>> getPendingDrafts() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'notification_drafts',
      where: 'status = ?',
      whereArgs: [DraftStatus.pending.dbValue],
      orderBy: 'captured_at DESC, id DESC',
    );
    return rows.map(NotificationDraft.fromMap).toList();
  }

  /// Inserts a draft if its [dedupeKey] does not already exist.
  /// Returns the saved [NotificationDraft] if inserted, or null if duplicate.
  Future<NotificationDraft?> insertDraftIfNew(NotificationDraft draft) async {
    final db = await _appDatabase.database;
    final id = await db.insert(
      'notification_drafts',
      draft.toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    if (id == 0) return null;
    return draft.copyWith(id: id);
  }

  Future<void> updateDraftStatus(int id, DraftStatus status) async {
    final db = await _appDatabase.database;
    await db.update(
      'notification_drafts',
      {'status': status.dbValue},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<String?> getSetting(String key) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await _appDatabase.database;
    await db.insert(
      'app_settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
