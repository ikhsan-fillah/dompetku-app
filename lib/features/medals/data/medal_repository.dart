import 'package:dompetku_app/core/database/app_database.dart';
import 'package:dompetku_app/core/database/database_constants.dart';
import 'package:sqflite/sqflite.dart';

import '../models/medal.dart';

/// Medali yang sudah didapat (tabel `medals`, v6).
abstract interface class MedalRepository {
  Future<List<EarnedMedal>> getAll();

  /// Menyimpan [keys] yang belum ada dan mengembalikan yang benar-benar baru.
  /// `earned_at` yang sudah ada tidak pernah diubah.
  Future<List<MedalKey>> award(Set<MedalKey> keys, DateTime at);

  /// Draf yang dibuang, dan draf notifikasi pembayaran yang dikonfirmasi
  /// (bukan buatan sendiri dan bukan dari transaksi berulang).
  Future<({int dismissed, int confirmedFromNotifications})> draftStats();
}

class MedalRepositoryImpl implements MedalRepository {
  MedalRepositoryImpl(this._appDatabase);

  final AppDatabase _appDatabase;

  @override
  Future<List<EarnedMedal>> getAll() async {
    final database = await _appDatabase.database;
    final rows = await database.query(
      DatabaseTables.medals,
      orderBy: 'earned_at ASC, key ASC',
    );
    return [
      for (final row in rows)
        if (MedalKey.fromAsset(row['key'] as String) case final key?)
          EarnedMedal(
            key: key,
            earnedAt: DateTime.parse(row['earned_at'] as String),
          ),
    ];
  }

  @override
  Future<List<MedalKey>> award(Set<MedalKey> keys, DateTime at) async {
    if (keys.isEmpty) return const [];
    final database = await _appDatabase.database;
    return database.transaction((txn) async {
      final fresh = <MedalKey>[];
      for (final key in MedalKey.values.where(keys.contains)) {
        final inserted = await txn.insert(DatabaseTables.medals, {
          'key': key.asset,
          'earned_at': at.toUtc().toIso8601String(),
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
        if (inserted > 0) fresh.add(key);
      }
      return fresh;
    });
  }

  @override
  Future<({int dismissed, int confirmedFromNotifications})> draftStats() async {
    final database = await _appDatabase.database;
    final dismissed = Sqflite.firstIntValue(
      await database.rawQuery(
        "SELECT COUNT(*) FROM ${DatabaseTables.drafts} WHERE status = 'dismissed'",
      ),
    );
    final confirmed = Sqflite.firstIntValue(
      await database.rawQuery(
        "SELECT COUNT(*) FROM ${DatabaseTables.drafts} "
        "WHERE status = 'confirmed' AND recurring_rule_id IS NULL "
        "AND source NOT IN ('Manual', 'Recurring')",
      ),
    );
    return (
      dismissed: dismissed ?? 0,
      confirmedFromNotifications: confirmed ?? 0,
    );
  }
}
