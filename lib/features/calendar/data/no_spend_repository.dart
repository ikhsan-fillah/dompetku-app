import 'package:dompetku_app/core/database/app_database.dart';
import 'package:dompetku_app/core/database/database_constants.dart';
import 'package:sqflite/sqflite.dart';

/// Hari yang ditambal sebagai "tidak belanja" (tabel `no_spend_days`, v6).
abstract interface class NoSpendRepository {
  Future<Set<DateTime>> getAll();
  Future<void> add(DateTime day, {required DateTime at});
  Future<void> remove(DateTime day);
}

class NoSpendRepositoryImpl implements NoSpendRepository {
  NoSpendRepositoryImpl(this._appDatabase);

  final AppDatabase _appDatabase;

  static String key(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  @override
  Future<Set<DateTime>> getAll() async {
    final database = await _appDatabase.database;
    final rows = await database.query(DatabaseTables.noSpendDays);
    return {
      for (final row in rows)
        () {
          final p = DateTime.parse(row['day'] as String);
          return DateTime(p.year, p.month, p.day);
        }(),
    };
  }

  @override
  Future<void> add(DateTime day, {required DateTime at}) async {
    final database = await _appDatabase.database;
    await database.insert(DatabaseTables.noSpendDays, {
      'day': key(day),
      'created_at': at.toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  @override
  Future<void> remove(DateTime day) async {
    final database = await _appDatabase.database;
    await database.delete(
      DatabaseTables.noSpendDays,
      where: 'day = ?',
      whereArgs: [key(day)],
    );
  }
}
