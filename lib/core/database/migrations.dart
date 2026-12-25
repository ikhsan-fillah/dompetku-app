import 'package:sqflite/sqflite.dart';

import '../constant/app_constant.dart';
import 'database_constants.dart';

class Migrations {
  static Future<void> onCreate(Database db, int version) async {
    await db.execute('''
			CREATE TABLE ${DatabaseTables.categories} (
				${DatabaseColumns.id} INTEGER PRIMARY KEY AUTOINCREMENT,
				${DatabaseColumns.name} TEXT NOT NULL,
				${DatabaseColumns.type} TEXT NOT NULL CHECK (${DatabaseColumns.type} IN ('income', 'expense')),
				${DatabaseColumns.iconKey} TEXT NOT NULL,
				${DatabaseColumns.colorValue} INTEGER NOT NULL,
				${DatabaseColumns.isDefault} INTEGER NOT NULL DEFAULT 0,
				${DatabaseColumns.isFavorite} INTEGER NOT NULL DEFAULT 0,
				${DatabaseColumns.sortOrder} INTEGER NOT NULL DEFAULT 0,
				${DatabaseColumns.isArchived} INTEGER NOT NULL DEFAULT 0,
				${DatabaseColumns.createdAt} TEXT NOT NULL,
				${DatabaseColumns.updatedAt} TEXT NOT NULL
			)
		''');

    await db.execute('''
			CREATE TABLE ${DatabaseTables.transactions} (
				${DatabaseColumns.id} INTEGER PRIMARY KEY AUTOINCREMENT,
				${DatabaseColumns.type} TEXT NOT NULL CHECK (${DatabaseColumns.type} IN ('income', 'expense')),
				${DatabaseColumns.title} TEXT NOT NULL,
				${DatabaseColumns.amount} INTEGER NOT NULL CHECK (${DatabaseColumns.amount} > 0),
				${DatabaseColumns.currency} TEXT NOT NULL DEFAULT '${AppConstants.currencyCode}',
				${DatabaseColumns.transactionDate} TEXT NOT NULL,
				${DatabaseColumns.categoryId} INTEGER NOT NULL,
				${DatabaseColumns.merchantOrSource} TEXT,
				${DatabaseColumns.paymentMethod} TEXT,
				${DatabaseColumns.note} TEXT,
				${DatabaseColumns.receiptPath} TEXT,
				${DatabaseColumns.createdAt} TEXT NOT NULL,
				${DatabaseColumns.updatedAt} TEXT NOT NULL,
				FOREIGN KEY (${DatabaseColumns.categoryId})
					REFERENCES ${DatabaseTables.categories} (${DatabaseColumns.id})
			)
		''');

    await db.execute('''
			CREATE TABLE ${DatabaseTables.budgets} (
				${DatabaseColumns.id} INTEGER PRIMARY KEY AUTOINCREMENT,
				${DatabaseColumns.name} TEXT NOT NULL,
				${DatabaseColumns.amountLimit} INTEGER NOT NULL CHECK (${DatabaseColumns.amountLimit} > 0),
				${DatabaseColumns.categoryId} INTEGER,
        ${DatabaseColumns.note} TEXT,
				${DatabaseColumns.startDate} TEXT NOT NULL,
				${DatabaseColumns.endDate} TEXT NOT NULL,
				${DatabaseColumns.isArchived} INTEGER NOT NULL DEFAULT 0,
				${DatabaseColumns.createdAt} TEXT NOT NULL,
				${DatabaseColumns.updatedAt} TEXT NOT NULL,
				FOREIGN KEY (${DatabaseColumns.categoryId})
					REFERENCES ${DatabaseTables.categories} (${DatabaseColumns.id})
			)
		''');

    await db.execute(
      'CREATE INDEX idx_transactions_date ON ${DatabaseTables.transactions} (${DatabaseColumns.transactionDate})',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_category ON ${DatabaseTables.transactions} (${DatabaseColumns.categoryId})',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_type ON ${DatabaseTables.transactions} (${DatabaseColumns.type})',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_created ON ${DatabaseTables.transactions} (${DatabaseColumns.createdAt})',
    );

    await createRecurringAndDrafts(db);
    await createSavingsGoals(db);
    await addV6(db);
    await _seedCategories(db);
  }

  static Future<void> onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE ${DatabaseTables.budgets} ADD COLUMN ${DatabaseColumns.note} TEXT',
      );
    }
    if (oldVersion < 3) {
      await createRecurringAndDrafts(db);
    }
    if (oldVersion < 4) {
      // Tabel yang baru dibuat di langkah v3 sudah punya kolom ini.
      final columns = await db.rawQuery(
        'PRAGMA table_info(${DatabaseTables.recurringRules})',
      );
      final hasColumn = columns.any((c) => c['name'] == 'remind_days_before');
      if (!hasColumn) {
        await db.execute(
          'ALTER TABLE ${DatabaseTables.recurringRules} '
          'ADD COLUMN remind_days_before INTEGER',
        );
      }
    }
    if (oldVersion < 5) {
      await createSavingsGoals(db);
    }
    if (oldVersion < 6 && newVersion >= 6) {
      await addV6(db);
      await fillOpeningEntries(db);
    }
  }

  /// Penyedia pembayaran, riwayat tabungan, hari tanpa belanja, dan medali
  /// (v6). Aman dijalankan ulang: kolom yang sudah ada dilewati.
  static Future<void> addV6(DatabaseExecutor db) async {
    await _addColumn(
      db,
      DatabaseTables.transactions,
      DatabaseColumns.paymentProvider,
      'TEXT',
    );
    await _addColumn(
      db,
      DatabaseTables.drafts,
      DatabaseColumns.paymentProvider,
      'TEXT',
    );
    await _addColumn(db, DatabaseTables.drafts, DatabaseColumns.note, 'TEXT');
    await _addColumn(
      db,
      DatabaseTables.savingsGoals,
      'monthly_percent',
      'INTEGER',
    );
    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${DatabaseTables.goalEntries} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        goal_id INTEGER NOT NULL,
        amount INTEGER NOT NULL,
        kind TEXT NOT NULL CHECK (kind IN ('opening', 'move', 'adjust')),
        created_at TEXT NOT NULL,
        FOREIGN KEY (goal_id) REFERENCES ${DatabaseTables.savingsGoals} (id)
          ON DELETE CASCADE
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_goal_entries_goal '
      'ON ${DatabaseTables.goalEntries} (goal_id)',
    );
    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${DatabaseTables.noSpendDays} (
        day TEXT PRIMARY KEY,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${DatabaseTables.medals} (
        key TEXT PRIMARY KEY,
        earned_at TEXT NOT NULL
      )
    ''');
  }

  /// Memberi satu baris "Saldo awal" pada tujuan yang sudah berisi tetapi belum
  /// punya riwayat, supaya jumlah riwayat selalu sama dengan `saved_amount`.
  static Future<void> fillOpeningEntries(DatabaseExecutor db) => db.execute('''
    INSERT INTO ${DatabaseTables.goalEntries} (goal_id, amount, kind, created_at)
    SELECT g.id, g.saved_amount, 'opening', g.created_at
    FROM ${DatabaseTables.savingsGoals} g
    WHERE g.saved_amount > 0
      AND NOT EXISTS (
        SELECT 1 FROM ${DatabaseTables.goalEntries} e WHERE e.goal_id = g.id
      )
  ''');

  static Future<void> _addColumn(
    DatabaseExecutor db,
    String table,
    String column,
    String type,
  ) async {
    final columns = await db.rawQuery('PRAGMA table_info($table)');
    if (columns.any((c) => c['name'] == column)) return;
    await db.execute('ALTER TABLE $table ADD COLUMN $column $type');
  }

  /// Tujuan tabungan (v5).
  static Future<void> createSavingsGoals(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${DatabaseTables.savingsGoals} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        emoji TEXT NOT NULL,
        target_amount INTEGER NOT NULL CHECK (target_amount > 0),
        saved_amount INTEGER NOT NULL DEFAULT 0,
        target_date TEXT,
        completed_at TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  static Future<void> createRecurringAndDrafts(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${DatabaseTables.recurringRules} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL CHECK (type IN ('income', 'expense')),
        category_id INTEGER NOT NULL,
        amount INTEGER NOT NULL CHECK (amount > 0),
        frequency TEXT NOT NULL CHECK (frequency IN ('weekly', 'monthly', 'yearly')),
        day_of_month INTEGER,
        weekday INTEGER,
        start_date TEXT NOT NULL,
        mode TEXT NOT NULL CHECK (mode IN ('ask', 'auto')),
        remind_days_before INTEGER,
        is_active INTEGER NOT NULL DEFAULT 1,
        last_generated_on TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (category_id) REFERENCES ${DatabaseTables.categories} (id)
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${DatabaseTables.drafts} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        source TEXT NOT NULL,
        kind TEXT NOT NULL CHECK (kind IN ('income', 'expense')),
        amount INTEGER NOT NULL CHECK (amount > 0),
        merchant TEXT,
        category_id INTEGER,
        payment_method TEXT,
        detected_at TEXT NOT NULL,
        status TEXT NOT NULL CHECK (status IN ('pending', 'confirmed', 'dismissed')),
        dedupe_key TEXT NOT NULL UNIQUE,
        needs_review INTEGER NOT NULL DEFAULT 0,
        recurring_rule_id INTEGER,
        FOREIGN KEY (category_id) REFERENCES ${DatabaseTables.categories} (id),
        FOREIGN KEY (recurring_rule_id) REFERENCES ${DatabaseTables.recurringRules} (id)
      )
    ''');
  }

  static Future<void> _seedCategories(Database db) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final categories = <Map<String, Object>>[
      ..._categorySeed('expense', [
        ('Food and drinks', 'restaurant', 0xFFE57373),
        ('Transportation', 'directions_car', 0xFF64B5F6),
        ('Shopping', 'shopping_bag', 0xFFBA68C8),
        ('Bills', 'receipt_long', 0xFFFFB74D),
        ('Health', 'health_and_safety', 0xFF81C784),
        ('Education', 'school', 0xFF4DB6AC),
        ('Sports', 'fitness_center', 0xFFFF8A65),
        ('Entertainment', 'movie', 0xFFA1887F),
        ('Family', 'family_restroom', 0xFF7986CB),
        ('Other', 'more_horiz', 0xFF90A4AE),
      ]),
      ..._categorySeed('income', [
        ('Salary', 'payments', 0xFF43A047),
        ('Freelance', 'work', 0xFF00897B),
        ('Business', 'business_center', 0xFF1E88E5),
        ('Investment', 'trending_up', 0xFF7CB342),
        ('Gift', 'card_giftcard', 0xFFD81B60),
        ('Other', 'more_horiz', 0xFF90A4AE),
      ]),
    ];

    final batch = db.batch();
    for (var index = 0; index < categories.length; index++) {
      batch.insert(DatabaseTables.categories, {
        ...categories[index],
        DatabaseColumns.sortOrder: index,
        DatabaseColumns.createdAt: now,
        DatabaseColumns.updatedAt: now,
      });
    }
    await batch.commit(noResult: true);
  }

  static List<Map<String, Object>> _categorySeed(
    String type,
    List<(String, String, int)> values,
  ) {
    return values
        .map(
          (value) => {
            DatabaseColumns.name: value.$1,
            DatabaseColumns.type: type,
            DatabaseColumns.iconKey: value.$2,
            DatabaseColumns.colorValue: value.$3,
            DatabaseColumns.isDefault: 1,
            DatabaseColumns.isFavorite: 0,
            DatabaseColumns.isArchived: 0,
          },
        )
        .toList();
  }
}
