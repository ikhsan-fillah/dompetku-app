import 'dart:io';

import 'package:dompetku_app/core/constant/app_constant.dart';
import 'package:dompetku_app/core/database/app_database.dart';
import 'package:dompetku_app/core/database/migrations.dart';
import 'package:dompetku_app/features/backup/services/backup_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FileAppDatabase extends AppDatabase {
  _FileAppDatabase(this._db);

  final Database _db;

  @override
  Future<Database> get database async => _db;
}

/// Skema seperti yang terpasang di HP sebelum v6.
Future<void> _createV5(Database db, int _) async {
  await db.execute(
    "CREATE TABLE categories (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, type TEXT NOT NULL CHECK (type IN ('income', 'expense')), icon_key TEXT NOT NULL, color_value INTEGER NOT NULL, is_default INTEGER NOT NULL DEFAULT 0, is_favorite INTEGER NOT NULL DEFAULT 0, sort_order INTEGER NOT NULL DEFAULT 0, is_archived INTEGER NOT NULL DEFAULT 0, created_at TEXT NOT NULL, updated_at TEXT NOT NULL)",
  );
  await db.execute(
    "CREATE TABLE transactions (id INTEGER PRIMARY KEY AUTOINCREMENT, type TEXT NOT NULL CHECK (type IN ('income', 'expense')), title TEXT NOT NULL, amount INTEGER NOT NULL CHECK (amount > 0), currency TEXT NOT NULL DEFAULT 'IDR', transaction_date TEXT NOT NULL, category_id INTEGER NOT NULL, merchant_or_source TEXT, payment_method TEXT, note TEXT, receipt_path TEXT, created_at TEXT NOT NULL, updated_at TEXT NOT NULL, FOREIGN KEY (category_id) REFERENCES categories (id))",
  );
  await db.execute(
    'CREATE TABLE budgets (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, amount_limit INTEGER NOT NULL CHECK (amount_limit > 0), category_id INTEGER, note TEXT, start_date TEXT NOT NULL, end_date TEXT NOT NULL, is_archived INTEGER NOT NULL DEFAULT 0, created_at TEXT NOT NULL, updated_at TEXT NOT NULL, FOREIGN KEY (category_id) REFERENCES categories (id))',
  );
  await Migrations.createRecurringAndDrafts(db);
  await Migrations.createSavingsGoals(db);
}

Map<String, Object?> _goal(int id, int saved) => {
  'id': id,
  'name': 'Tujuan $id',
  'emoji': '🎯',
  'target_amount': 1000000,
  'saved_amount': saved,
  'created_at': '2026-10-01T00:00:00.000Z',
  'updated_at': '2026-10-01T00:00:00.000Z',
};

Future<Map<String, Set<String>>> _schema(Database db) async => {
  for (final table in BackupService.tables)
    table: {
      for (final c in await db.rawQuery('PRAGMA table_info($table)'))
        '${c['name']} ${c['type']} ${c['notnull']} ${c['pk']}',
    },
};

void main() {
  setUpAll(sqfliteFfiInit);

  late Directory dir;
  late String path;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('tally_v6_');
    path = '${dir.path}/dompetku.db';
  });
  tearDown(() => dir.delete(recursive: true));

  Future<Database> openV5() => databaseFactoryFfi.openDatabase(
    path,
    options: OpenDatabaseOptions(version: 5, onCreate: _createV5),
  );
  Future<Database> openNow([String? at]) async {
    final db = await databaseFactoryFfi.openDatabase(
      at ?? path,
      options: OpenDatabaseOptions(
        version: AppConstants.databaseVersion,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: Migrations.onCreate,
        onUpgrade: Migrations.onUpgrade,
        singleInstance: false,
      ),
    );
    addTearDown(db.close);
    return db;
  }

  Future<void> seedV5(Database old) async {
    const at = '2026-10-01T00:00:00.000Z';
    await old.insert('categories', {
      'id': 1,
      'name': 'Other',
      'type': 'expense',
      'icon_key': 'more_horiz',
      'color_value': 0,
      'created_at': at,
      'updated_at': at,
    });
    await old.insert('transactions', {
      'id': 7,
      'type': 'expense',
      'title': 'Kopi',
      'amount': 25000,
      'transaction_date': at,
      'category_id': 1,
      'payment_method': 'creditCard',
      'note': 'pagi',
      'created_at': at,
      'updated_at': at,
    });
    await old.insert('budgets', {
      'id': 3,
      'name': 'Oktober',
      'amount_limit': 500000,
      'start_date': at,
      'end_date': at,
      'created_at': at,
      'updated_at': at,
    });
    await old.insert('drafts', {
      'id': 4,
      'source': 'GoPay',
      'kind': 'expense',
      'amount': 9000,
      'detected_at': at,
      'status': 'pending',
      'dedupe_key': 'notif:GoPay:9000:1',
    });
    await old.insert('savings_goals', _goal(1, 250000));
    await old.insert('savings_goals', _goal(2, 0));
  }

  test('v5 ke v6 menjaga semua baris', () async {
    final old = await openV5();
    await seedV5(old);
    const lama = [
      'categories',
      'transactions',
      'budgets',
      'drafts',
      'savings_goals',
    ];
    final before = {for (final t in lama) t: await old.query(t)};
    await old.close();

    final db = await openNow();

    for (final table in lama) {
      final after = await db.query(table);
      expect(after.length, before[table]!.length, reason: table);
      for (var i = 0; i < after.length; i++) {
        for (final entry in before[table]![i].entries) {
          expect(
            after[i][entry.key],
            entry.value,
            reason: '$table.${entry.key}',
          );
        }
      }
    }
    expect((await db.query('transactions')).single['payment_provider'], isNull);
  });

  test('tujuan berisi mendapat satu saldo awal, tujuan kosong tidak', () async {
    final old = await openV5();
    await seedV5(old);
    await old.close();

    final entries = await (await openNow()).query('goal_entries');

    expect(entries, hasLength(1));
    expect(entries.single['goal_id'], 1);
    expect(entries.single['amount'], 250000);
    expect(entries.single['kind'], 'opening');
  });

  test('database baru dan hasil naik versi punya kolom yang sama', () async {
    await (await openV5()).close();

    expect(
      await _schema(await openNow()),
      await _schema(await openNow(inMemoryDatabasePath)),
    );
  });

  test('cadangan v5 dipulihkan dan riwayatnya terisi', () async {
    final db = await openNow();
    final service = BackupService(_FileAppDatabase(db));
    final preview = service.decode(
      '{"format":"tally-backup","schemaVersion":5,'
      '"createdAt":"2026-10-01T00:00:00.000Z","tables":{"savings_goals":'
      '[{"id":7,"name":"Lama","emoji":"🎯","target_amount":500,'
      '"saved_amount":200,"created_at":"2026-10-01T00:00:00.000Z",'
      '"updated_at":"2026-10-01T00:00:00.000Z"}]}}',
    );

    await service.restore(preview);

    final entry = (await db.query('goal_entries')).single;
    expect(entry['goal_id'], 7);
    expect(entry['amount'], 200);
  });

  test('cadangan v6 bolak-balik membawa tabel baru', () async {
    final db = await openNow();
    final service = BackupService(_FileAppDatabase(db));
    const at = '2026-12-01T00:00:00.000Z';
    await db.insert('savings_goals', _goal(1, 300));
    for (final amount in [500, -200]) {
      await db.insert('goal_entries', {
        'goal_id': 1,
        'amount': amount,
        'kind': 'move',
        'created_at': at,
      });
    }
    await db.insert('no_spend_days', {'day': '2026-12-09', 'created_at': at});
    await db.insert('medals', {'key': 'tetesAir', 'earned_at': at});
    final before = {for (final t in BackupService.tables) t: await db.query(t)};
    final text = await service.encode();
    for (final t in ['goal_entries', 'no_spend_days', 'medals']) {
      await db.delete(t);
    }

    await service.restore(service.decode(text));

    for (final t in BackupService.tables) {
      expect(await db.query(t), before[t], reason: t);
    }
  });
}
