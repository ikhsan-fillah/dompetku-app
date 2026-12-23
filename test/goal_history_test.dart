import 'package:dompetku_app/core/constant/app_constant.dart';
import 'package:dompetku_app/core/database/app_database.dart';
import 'package:dompetku_app/core/database/database_constants.dart';
import 'package:dompetku_app/core/database/migrations.dart';
import 'package:dompetku_app/features/goals/controllers/goals_controller.dart';
import 'package:dompetku_app/features/goals/data/goal_repository.dart';
import 'package:dompetku_app/features/goals/models/goal_entry.dart';
import 'package:dompetku_app/features/goals/models/savings_goal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _MemoryAppDatabase extends AppDatabase {
  Database? _db;

  @override
  Future<Database> get database async {
    return _db ??= await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: AppConstants.databaseVersion,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: Migrations.onCreate,
        onUpgrade: Migrations.onUpgrade,
        singleInstance: false,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}

SavingsGoal _goal(String name, int target, {int saved = 0}) => SavingsGoal(
  name: name,
  emoji: '🎯',
  targetAmount: target,
  savedAmount: saved,
  createdAt: DateTime.utc(2026, 10, 1),
  updatedAt: DateTime.utc(2026, 10, 1),
);

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late _MemoryAppDatabase database;
  late GoalRepositoryImpl repo;
  late GoalsController controller;
  var now = DateTime.utc(2026, 12, 1, 8);

  setUp(() {
    database = _MemoryAppDatabase();
    repo = GoalRepositoryImpl(database);
    now = DateTime.utc(2026, 12, 1, 8);
    controller = GoalsController(repo, clock: () => now);
  });
  tearDown(() => database.close());

  Future<void> expectInvariant() async {
    for (final goal in await repo.getAll()) {
      final sum = (await repo.entries(
        goal.id!,
      )).fold<int>(0, (s, e) => s + e.amount);
      expect(goal.savedAmount, sum, reason: goal.name);
    }
  }

  test('saved_amount selalu sama dengan jumlah riwayat', () async {
    final id = await repo.insert(_goal('Laptop', 1000000, saved: 100000));
    await expectInvariant();

    var goal = (await repo.getAll()).single;
    expect(goal.id, id);
    await controller.deposit(goal, 50000);
    await expectInvariant();

    goal = (await repo.getAll()).single;
    await controller.deposit(goal, -30000);
    await expectInvariant();

    // Ubah jumlah terkumpul langsung di form tujuan.
    goal = (await repo.getAll()).single;
    expect(await controller.save(goal.copyWith(savedAmount: 400000)), isTrue);
    await expectInvariant();

    final entries = await repo.entries(id);
    expect(entries.map((e) => e.kind), [
      GoalEntryKind.adjust,
      GoalEntryKind.move,
      GoalEntryKind.move,
      GoalEntryKind.opening,
    ]);
    expect(entries.map((e) => e.amount), [280000, -30000, 50000, 100000]);
    expect((await repo.getAll()).single.savedAmount, 400000);
  });

  test('mengambil lebih dari isi hanya mengambil sebesar isi', () async {
    await repo.insert(_goal('Kecil', 1000, saved: 400));
    final goal = (await repo.getAll()).single;
    final moved = await repo.move(goal, -900, at: now);
    expect(moved.savedAmount, 0);
    await expectInvariant();
    // Tidak ada yang bisa diambil lagi: tidak menambah baris.
    final before = (await repo.entries(goal.id!)).length;
    await repo.move(moved, -1, at: now);
    expect((await repo.entries(goal.id!)).length, before);
  });

  test('mencapai target mengisi completedAt sekali dan dilaporkan', () async {
    await repo.insert(_goal('Sepatu', 1000));
    var goal = (await repo.getAll()).single;
    expect(await controller.deposit(goal, 1000), isTrue);
    goal = (await repo.getAll()).single;
    expect(goal.completedAt, now);
    expect(await controller.deposit(goal, 500), isFalse);
    await expectInvariant();
  });

  test('hapus lalu Urungkan mengembalikan riwayat dalam urutan sama', () async {
    final id = await repo.insert(_goal('Liburan', 5000000, saved: 250000));
    var goal = (await repo.getAll()).single;
    now = DateTime.utc(2026, 12, 2);
    await controller.deposit(goal, 100000);
    now = DateTime.utc(2026, 12, 3);
    goal = (await repo.getAll()).single;
    await controller.deposit(goal, -50000);
    goal = (await repo.getAll()).single;
    final before = await repo.entries(id);

    expect(await controller.delete(id), isTrue);
    expect(await repo.getAll(), isEmpty);
    final db = await database.database;
    expect(
      await db.query(DatabaseTables.goalEntries),
      isEmpty,
      reason: 'riwayat ikut terhapus',
    );

    expect(await controller.restore(goal), isTrue);
    final restored = (await repo.getAll()).single;
    expect(restored.id, id);
    expect(restored.savedAmount, 300000);
    final after = await repo.entries(id);
    expect(after.map((e) => e.id), before.map((e) => e.id));
    expect(after.map((e) => e.amount), before.map((e) => e.amount));
    expect(after.map((e) => e.kind), before.map((e) => e.kind));
    await expectInvariant();
  });

  test('Urungkan tanpa salinan riwayat membuat satu saldo awal', () async {
    final goal = SavingsGoal(
      id: 9,
      name: 'Lama',
      emoji: '🎯',
      targetAmount: 1000,
      savedAmount: 300,
      createdAt: DateTime.utc(2026, 10, 1),
      updatedAt: DateTime.utc(2026, 10, 1),
    );
    expect(await controller.restore(goal), isTrue);
    expect((await repo.entries(9)).single.kind, GoalEntryKind.opening);
    await expectInvariant();
  });

  test('persen rencana tersimpan dan terbaca', () async {
    final id = await repo.insert(_goal('Dana', 1000));
    final goal = (await repo.getAll()).single;
    await controller.save(goal.copyWith(monthlyPercent: 16));
    expect((await repo.getAll()).single.monthlyPercent, 16);
    await controller.save(
      (await repo.getAll()).single.copyWith(clearMonthlyPercent: true),
    );
    expect((await repo.getAll()).single.monthlyPercent, isNull);
    expect(id, isPositive);
  });

  test('monthlyPlan memakai rata-rata pemasukan', () {
    expect(
      monthlyPlan(percent: 16, lastIncomes: [5000000, 5000000, 5000000]),
      800000,
    );
    expect(
      monthlyPlan(percent: 10, lastIncomes: [4000000, 5000000, 6000000]),
      500000,
    );
    expect(monthlyPlan(percent: 16, lastIncomes: const []), isNull);
    expect(monthlyPlan(percent: 16, lastIncomes: [0, 0, 0]), isNull);
  });
}
