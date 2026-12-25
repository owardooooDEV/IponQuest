import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../database/app_database.dart';
import '../models/daily_budget.dart';
import '../models/money_entry.dart';
import '../models/notification_draft.dart';
import '../models/savings_goal.dart';
import 'finance_repository.dart';

/// Offline-persistent repository for Flutter Web / PWA backed by
/// SharedPreferences (browser localStorage), keeping all data across reloads.
class WebFinanceRepository extends FinanceRepository {
  WebFinanceRepository() : super(AppDatabase());

  static const _entriesKey = 'iponquest_v3_entries';
  static const _goalKey = 'iponquest_v3_goal';
  static const _budgetsKey = 'iponquest_v3_budgets';
  static const _settingsKey = 'iponquest_v3_settings';
  static const _nextIdKey = 'iponquest_v3_next_id';

  SharedPreferences? _prefs;

  Future<SharedPreferences> get _store async =>
      _prefs ??= await SharedPreferences.getInstance();

  @override
  Future<List<MoneyEntry>> getAllEntries() async {
    final prefs = await _store;
    final raw = prefs.getString(_entriesKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = (jsonDecode(raw) as List<dynamic>)
        .map((e) => MoneyEntry.fromMap(Map<String, Object?>.from(e as Map)))
        .toList();
    decoded.sort((a, b) {
      final dateCmp = b.entryDate.compareTo(a.entryDate);
      if (dateCmp != 0) return dateCmp;
      final timeCmp = b.createdAt.compareTo(a.createdAt);
      if (timeCmp != 0) return timeCmp;
      return (b.id ?? 0).compareTo(a.id ?? 0);
    });
    return decoded;
  }

  Future<void> _saveEntries(List<MoneyEntry> entries) async {
    final prefs = await _store;
    final encoded = jsonEncode(entries.map((e) => e.toMap()).toList());
    await prefs.setString(_entriesKey, encoded);
  }

  @override
  Future<MoneyEntry> insertEntry(MoneyEntry entry) async {
    final prefs = await _store;
    final entries = await getAllEntries();
    int id;
    if (entry.id != null) {
      id = entry.id!;
      entries.removeWhere((e) => e.id == id);
      final nextId = prefs.getInt(_nextIdKey) ?? 1;
      if (id >= nextId) {
        await prefs.setInt(_nextIdKey, id + 1);
      }
    } else {
      id = prefs.getInt(_nextIdKey) ?? 1;
      await prefs.setInt(_nextIdKey, id + 1);
    }
    final saved = entry.copyWith(id: id);
    entries.add(saved);
    await _saveEntries(entries);
    return saved;
  }

  @override
  Future<void> updateEntry(MoneyEntry entry) async {
    final entries = await getAllEntries();
    final idx = entries.indexWhere((e) => e.id == entry.id);
    if (idx != -1) {
      entries[idx] = entry;
      await _saveEntries(entries);
    }
  }

  @override
  Future<void> deleteEntry(int id) async {
    final entries = await getAllEntries();
    entries.removeWhere((e) => e.id == id);
    await _saveEntries(entries);
  }

  @override
  Future<SavingsGoal?> getActiveGoal() async {
    final prefs = await _store;
    final raw = prefs.getString(_goalKey);
    if (raw == null || raw.isEmpty) return null;
    return SavingsGoal.fromMap(
      Map<String, Object?>.from(jsonDecode(raw) as Map),
    );
  }

  @override
  Future<SavingsGoal> upsertActiveGoal(SavingsGoal goal) async {
    final prefs = await _store;
    final saved = goal.id == null ? goal.copyWith(id: 1) : goal;
    await prefs.setString(_goalKey, jsonEncode(saved.toMap()));
    return saved;
  }

  @override
  Future<Map<String, DailyBudget>> getAllDailyBudgets() async {
    final prefs = await _store;
    final raw = prefs.getString(_budgetsKey);
    if (raw == null || raw.isEmpty) return {};
    final list = (jsonDecode(raw) as List<dynamic>)
        .map((e) => DailyBudget.fromMap(Map<String, Object?>.from(e as Map)));
    return {for (final b in list) b.budgetDate: b};
  }

  Future<void> _saveBudgets(Map<String, DailyBudget> budgets) async {
    final prefs = await _store;
    await prefs.setString(
      _budgetsKey,
      jsonEncode(budgets.values.map((b) => b.toMap()).toList()),
    );
  }

  @override
  Future<void> upsertDailyBudget(DailyBudget budget) async {
    final budgets = await getAllDailyBudgets();
    budgets[budget.budgetDate] = budget;
    await _saveBudgets(budgets);
  }

  @override
  Future<void> deleteDailyBudget(String budgetDate) async {
    final budgets = await getAllDailyBudgets();
    budgets.remove(budgetDate);
    await _saveBudgets(budgets);
  }

  // Notification capture is Android-only; web returns empty drafts cleanly.
  @override
  Future<List<NotificationDraft>> getPendingDrafts() async => const [];

  @override
  Future<NotificationDraft?> insertDraftIfNew(NotificationDraft draft) async =>
      null;

  @override
  Future<void> updateDraftStatus(int id, DraftStatus status) async {}

  @override
  Future<String?> getSetting(String key) async {
    final prefs = await _store;
    final raw = prefs.getString(_settingsKey);
    if (raw == null || raw.isEmpty) return null;
    final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    return map[key] as String?;
  }

  @override
  Future<void> setSetting(String key, String value) async {
    final prefs = await _store;
    final raw = prefs.getString(_settingsKey);
    final map = raw == null || raw.isEmpty
        ? <String, dynamic>{}
        : Map<String, dynamic>.from(jsonDecode(raw) as Map);
    map[key] = value;
    await prefs.setString(_settingsKey, jsonEncode(map));
  }
}
