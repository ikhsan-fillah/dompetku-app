import 'package:dompetku_app/core/constant/app_constant.dart';
import 'package:dompetku_app/core/database/app_database.dart';
import 'package:dompetku_app/core/database/migrations.dart';
import 'package:dompetku_app/features/calendar/data/no_spend_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _Db extends AppDatabase {
  Database? _db;

  @override
  Future<Database> get database async =>
      _db ??= await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: AppConstants.databaseVersion,
          onCreate: Migrations.onCreate,
          singleInstance: false,
        ),
      );

  @override
  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('tambal, tambal dua kali, dan urungkan', () async {
    final db = _Db();
    final repo = NoSpendRepositoryImpl(db);
    final at = DateTime.utc(2026, 12, 10);
    await repo.add(DateTime(2026, 12, 8, 15), at: at);
    await repo.add(DateTime(2026, 12, 8), at: at);
    await repo.add(DateTime(2026, 12, 9), at: at);
    expect(await repo.getAll(), {DateTime(2026, 12, 8), DateTime(2026, 12, 9)});
    await repo.remove(DateTime(2026, 12, 8, 3));
    expect(await repo.getAll(), {DateTime(2026, 12, 9)});
    await db.close();
  });
}
