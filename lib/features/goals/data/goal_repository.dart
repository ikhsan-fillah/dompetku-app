import 'package:dompetku_app/core/database/app_database.dart';
import 'package:dompetku_app/core/database/database_constants.dart';
import 'package:sqflite/sqflite.dart';

import '../models/goal_entry.dart';
import '../models/savings_goal.dart';

abstract interface class GoalRepository {
  Future<List<SavingsGoal>> getAll();
  Future<int> insert(SavingsGoal goal);
  Future<void> update(SavingsGoal goal);
  Future<void> delete(int id);

  /// Setor ([amount] positif) atau ambil (negatif) dalam satu transaksi
  /// basis data. Hasilnya tidak pernah di bawah nol: pengambilan yang melebihi
  /// isi hanya mengambil sebesar isi. Mengembalikan tujuan terbaru.
  Future<SavingsGoal> move(
    SavingsGoal goal,
    int amount, {
    required DateTime at,
  });

  /// Riwayat satu tujuan, terbaru dulu.
  Future<List<GoalEntry>> entries(int goalId);

  /// Menghapus tujuan dan mengembalikan salinannya beserta riwayat, untuk
  /// tombol Urungkan.
  Future<({SavingsGoal goal, List<GoalEntry> entries})> remove(int id);

  /// Mengembalikan tujuan dan riwayat yang dihapus lewat [remove], dengan id
  /// dan urutan yang sama.
  Future<void> putBack(SavingsGoal goal, List<GoalEntry> entries);
}

/// Tujuan tabungan di SQLite (tabel `savings_goals`, database v5) dan
/// riwayatnya (`goal_entries`, v6). `saved_amount` selalu sama dengan jumlah
/// riwayat.
class GoalRepositoryImpl implements GoalRepository {
  GoalRepositoryImpl(this._appDatabase);

  final AppDatabase _appDatabase;

  @override
  Future<List<SavingsGoal>> getAll() async {
    final database = await _appDatabase.database;
    final rows = await database.query(
      DatabaseTables.savingsGoals,
      orderBy: 'completed_at IS NOT NULL, created_at ASC, id ASC',
    );
    return rows.map(SavingsGoal.fromMap).toList();
  }

  @override
  Future<int> insert(SavingsGoal goal) async {
    final database = await _appDatabase.database;
    return database.transaction((txn) async {
      final id = await txn.insert(DatabaseTables.savingsGoals, goal.toMap());
      if (goal.savedAmount > 0) {
        await txn.insert(
          DatabaseTables.goalEntries,
          GoalEntry(
            goalId: id,
            amount: goal.savedAmount,
            kind: GoalEntryKind.opening,
            createdAt: goal.createdAt,
          ).toMap(),
        );
      }
      return id;
    });
  }

  @override
  Future<void> update(SavingsGoal goal) async {
    final id = goal.id;
    if (id == null) throw ArgumentError('Goal id is required for update');
    final database = await _appDatabase.database;
    await database.transaction((txn) async {
      final sum = await _entriesSum(txn, id);
      await txn.update(
        DatabaseTables.savingsGoals,
        goal.toMap(),
        where: 'id = ?',
        whereArgs: [id],
      );
      final diff = goal.savedAmount - sum;
      if (diff != 0) {
        await txn.insert(
          DatabaseTables.goalEntries,
          GoalEntry(
            goalId: id,
            amount: diff,
            kind: GoalEntryKind.adjust,
            createdAt: goal.updatedAt,
          ).toMap(),
        );
      }
    });
  }

  @override
  Future<void> delete(int id) async {
    final database = await _appDatabase.database;
    await database.transaction((txn) async {
      await txn.delete(
        DatabaseTables.goalEntries,
        where: 'goal_id = ?',
        whereArgs: [id],
      );
      await txn.delete(
        DatabaseTables.savingsGoals,
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  @override
  Future<SavingsGoal> move(
    SavingsGoal goal,
    int amount, {
    required DateTime at,
  }) async {
    final id = goal.id;
    if (id == null) throw ArgumentError('Goal id is required for move');
    final database = await _appDatabase.database;
    return database.transaction((txn) async {
      final rows = await txn.query(
        DatabaseTables.savingsGoals,
        where: 'id = ?',
        whereArgs: [id],
      );
      if (rows.isEmpty) throw StateError('Goal $id tidak ada');
      final current = SavingsGoal.fromMap(rows.first);
      final next = (current.savedAmount + amount).clamp(0, 1 << 52);
      final delta = next - current.savedAmount;
      if (delta == 0) return current;
      await txn.insert(
        DatabaseTables.goalEntries,
        GoalEntry(
          goalId: id,
          amount: delta,
          kind: GoalEntryKind.move,
          createdAt: at,
        ).toMap(),
      );
      final updated = current.copyWith(savedAmount: next, updatedAt: at);
      await txn.update(
        DatabaseTables.savingsGoals,
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [id],
      );
      return updated;
    });
  }

  @override
  Future<List<GoalEntry>> entries(int goalId) async {
    final database = await _appDatabase.database;
    final rows = await database.query(
      DatabaseTables.goalEntries,
      where: 'goal_id = ?',
      whereArgs: [goalId],
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(GoalEntry.fromMap).toList();
  }

  @override
  Future<({SavingsGoal goal, List<GoalEntry> entries})> remove(int id) async {
    final database = await _appDatabase.database;
    return database.transaction((txn) async {
      final rows = await txn.query(
        DatabaseTables.savingsGoals,
        where: 'id = ?',
        whereArgs: [id],
      );
      if (rows.isEmpty) throw StateError('Goal $id tidak ada');
      final entryRows = await txn.query(
        DatabaseTables.goalEntries,
        where: 'goal_id = ?',
        whereArgs: [id],
        orderBy: 'id ASC',
      );
      await txn.delete(
        DatabaseTables.goalEntries,
        where: 'goal_id = ?',
        whereArgs: [id],
      );
      await txn.delete(
        DatabaseTables.savingsGoals,
        where: 'id = ?',
        whereArgs: [id],
      );
      return (
        goal: SavingsGoal.fromMap(rows.first),
        entries: entryRows.map(GoalEntry.fromMap).toList(),
      );
    });
  }

  @override
  Future<void> putBack(SavingsGoal goal, List<GoalEntry> entries) async {
    final database = await _appDatabase.database;
    await database.transaction((txn) async {
      await txn.insert(
        DatabaseTables.savingsGoals,
        goal.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      for (final entry in entries) {
        await txn.insert(DatabaseTables.goalEntries, entry.toMap());
      }
    });
  }

  Future<int> _entriesSum(DatabaseExecutor txn, int goalId) async =>
      Sqflite.firstIntValue(
        await txn.rawQuery(
          'SELECT COALESCE(SUM(amount), 0) FROM ${DatabaseTables.goalEntries} '
          'WHERE goal_id = ?',
          [goalId],
        ),
      ) ??
      0;
}
