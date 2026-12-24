import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';
import '../models/money_entry.dart';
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
    final id = await db.insert('transactions', entry.toMap());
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

  Future<SavingsGoal?> getActiveGoal() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'savings_goals',
      where: 'is_active = 1',
      orderBy: 'updated_at DESC, id DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return SavingsGoal.fromMap(rows.first);
  }

  Future<SavingsGoal> upsertActiveGoal(SavingsGoal goal) async {
    final db = await _appDatabase.database;
    if (goal.id != null) {
      await db.update(
        'savings_goals',
        goal.toMap(),
        where: 'id = ?',
        whereArgs: [goal.id],
      );
      return goal;
    }

    // Deactivate any previous goal so only one active goal exists.
    await db.update('savings_goals', {'is_active': 0});
    final id = await db.insert('savings_goals', goal.toMap());
    return goal.copyWith(id: id);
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
