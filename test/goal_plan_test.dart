import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/utils/date_range.dart';
import 'package:dompetku_app/features/goals/controllers/goals_controller.dart';
import 'package:dompetku_app/features/goals/data/goal_repository.dart';
import 'package:dompetku_app/features/goals/models/goal_entry.dart';
import 'package:dompetku_app/features/goals/models/savings_goal.dart';
import 'package:dompetku_app/features/transaction/models/transaction_model.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

class _Goals implements GoalRepository {
  _Goals(this.items);
  final List<SavingsGoal> items;

  @override
  Future<List<SavingsGoal>> getAll() async => List.of(items);

  @override
  Future<List<GoalEntry>> entries(int goalId) async => [
    GoalEntry(
      id: 2,
      goalId: goalId,
      amount: 100000,
      kind: GoalEntryKind.move,
      createdAt: DateTime(2026, 12, 20),
    ),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Transactions implements TransactionRepository {
  _Transactions(this.items);
  final List<TransactionModel> items;
  DateRange? asked;

  @override
  Future<List<TransactionModel>> getAll({DateRange? range}) async {
    asked = range;
    return items;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

TransactionModel _income(DateTime date, int amount) => TransactionModel(
  type: TransactionType.income,
  title: 'Gaji',
  amount: amount,
  transactionDate: date,
  categoryId: 3,
  createdAt: date,
  updatedAt: date,
);

SavingsGoal _goal({int? percent}) => SavingsGoal(
  id: 1,
  name: 'Laptop',
  emoji: '💻',
  targetAmount: 10000000,
  monthlyPercent: percent,
  createdAt: DateTime(2026, 10, 1),
  updatedAt: DateTime(2026, 10, 1),
);

void main() {
  tearDown(Get.reset);

  GoalsController make(List<TransactionModel> txs, {int? percent}) =>
      GoalsController(
        _Goals([_goal(percent: percent)]),
        transactions: _Transactions(txs),
        clock: () => DateTime(2026, 12, 15, 9),
      );

  test('rencana sisihkan memakai rata-rata 3 bulan penuh terakhir', () async {
    final controller = make([
      _income(DateTime(2026, 9, 25), 5000000),
      _income(DateTime(2026, 10, 25), 5000000),
      _income(DateTime(2026, 11, 25), 5000000),
      // Bulan berjalan tidak ikut dihitung.
      _income(DateTime(2026, 12, 1), 9000000),
    ], percent: 16);
    await controller.load();
    expect(controller.monthlyIncomes, [5000000, 5000000, 5000000]);
    expect(controller.planFor(controller.goals.single), 800000);
  });

  test('bulan sebelum catatan pertama tidak menurunkan rata-rata', () async {
    final controller = make([
      _income(DateTime(2026, 11, 3), 4000000),
    ], percent: 25);
    await controller.load();
    expect(controller.monthlyIncomes, [4000000]);
    expect(controller.planFor(controller.goals.single), 1000000);
  });

  test('tanpa persen atau tanpa pemasukan rencana kosong', () async {
    final withoutPercent = make([_income(DateTime(2026, 11, 3), 4000000)]);
    await withoutPercent.load();
    expect(withoutPercent.planFor(withoutPercent.goals.single), isNull);

    Get.reset();
    final withoutIncome = make(const [], percent: 10);
    await withoutIncome.load();
    expect(withoutIncome.planFor(withoutIncome.goals.single), isNull);
  });

  test('tanpa repository transaksi rencana kosong dan tidak error', () async {
    final controller = GoalsController(
      _Goals([_goal(percent: 10)]),
      clock: () => DateTime(2026, 12, 15),
    );
    await controller.load();
    expect(controller.planFor(controller.goals.single), isNull);
  });

  test('riwayat setoran dibaca dari repository', () async {
    final controller = make(const []);
    await controller.load();
    final entries = await controller.entriesOf(controller.goals.single);
    expect(entries.single.amount, 100000);
  });
}
