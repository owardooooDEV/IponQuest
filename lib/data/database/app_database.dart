import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase({
    this.databasePathOverride,
    this.databaseFactoryOverride,
  });

  static const _dbName = 'iponquest.db';
  static const currentVersion = 3;

  final String? databasePathOverride;
  final DatabaseFactory? databaseFactoryOverride;

  Database? _db;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final factory = databaseFactoryOverride ?? databaseFactory;
    final dbPath = databasePathOverride ??
        p.join(await factory.getDatabasesPath(), _dbName);

    return factory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: currentVersion,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await _createTransactionsTable(db, 'transactions');
    await _createTransactionIndexes(db);

    await db.execute('''
      CREATE TABLE savings_goals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        target_amount_centavos INTEGER NOT NULL CHECK (target_amount_centavos > 0),
        target_date TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await _createAppSettingsTable(db);
    await _createDailyBudgetsTable(db);
    await _createNotificationDraftsTable(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createAppSettingsTable(db);
    }
    if (oldVersion < 3) {
      await _migrateV2ToV3(db);
    }
  }

  /// Lossless atomic migration from v2 to v3:
  /// Rebuilds `transactions` to allow `type = 'transfer'` and `to_wallet`,
  /// preserves every existing row verbatim, and creates `daily_budgets` +
  /// `notification_drafts`.
  Future<void> _migrateV2ToV3(Database db) async {
    await db.transaction((txn) async {
      await _createTransactionsTable(txn, 'transactions_v3');

      await txn.execute('''
        INSERT INTO transactions_v3 (
          id,
          type,
          amount_centavos,
          category,
          custom_category,
          payment_method,
          to_wallet,
          note,
          entry_date,
          created_at,
          updated_at
        )
        SELECT
          id,
          type,
          amount_centavos,
          category,
          custom_category,
          payment_method,
          NULL,
          note,
          entry_date,
          created_at,
          updated_at
        FROM transactions
      ''');

      await txn.execute('DROP TABLE transactions');
      await txn.execute('ALTER TABLE transactions_v3 RENAME TO transactions');
      await _createTransactionIndexes(txn);

      await _createDailyBudgetsTable(txn);
      await _createNotificationDraftsTable(txn);
    });
  }

  Future<void> _createTransactionsTable(
    DatabaseExecutor db,
    String tableName,
  ) async {
    await db.execute('''
      CREATE TABLE $tableName (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL CHECK (type IN ('income', 'expense', 'transfer')),
        amount_centavos INTEGER NOT NULL CHECK (amount_centavos > 0),
        category TEXT NOT NULL,
        custom_category TEXT,
        payment_method TEXT NOT NULL DEFAULT 'cash' CHECK (payment_method IN ('cash', 'gcash')),
        to_wallet TEXT CHECK (to_wallet IS NULL OR to_wallet IN ('cash', 'gcash')),
        note TEXT,
        entry_date TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        CHECK (type != 'transfer' OR (to_wallet IS NOT NULL AND to_wallet != payment_method))
      )
    ''');
  }

  Future<void> _createTransactionIndexes(DatabaseExecutor db) async {
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_transactions_entry_date
      ON transactions (entry_date DESC, created_at DESC)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_transactions_payment_method
      ON transactions (payment_method)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_transactions_type_date
      ON transactions (type, entry_date DESC)
    ''');
  }

  Future<void> _createAppSettingsTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  Future<void> _createDailyBudgetsTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS daily_budgets (
        budget_date TEXT PRIMARY KEY,
        limit_centavos INTEGER NOT NULL CHECK (limit_centavos > 0),
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _createNotificationDraftsTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS notification_drafts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        dedupe_key TEXT NOT NULL UNIQUE,
        type TEXT NOT NULL CHECK (type IN ('income', 'expense')),
        amount_centavos INTEGER NOT NULL CHECK (amount_centavos > 0),
        suggested_category TEXT NOT NULL DEFAULT 'others',
        suggested_custom_category TEXT,
        counterparty TEXT,
        raw_title TEXT,
        raw_text TEXT NOT NULL,
        entry_date TEXT NOT NULL,
        captured_at TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'confirmed', 'discarded'))
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_notification_drafts_status
      ON notification_drafts (status, captured_at DESC)
    ''');
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
      _db = null;
    }
  }
}
