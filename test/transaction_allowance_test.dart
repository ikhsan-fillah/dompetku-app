import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/utils/date_range.dart';
import 'package:dompetku_app/features/budget/models/budget_model.dart';
import 'package:dompetku_app/features/budget/repositories/budget_repository.dart';
import 'package:dompetku_app/features/category/models/category_model.dart';
import 'package:dompetku_app/features/category/repositories/category_repository.dart';
import 'package:dompetku_app/features/transaction/controllers/transaction_controller.dart';
import 'package:dompetku_app/features/transaction/models/transaction_model.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

class _Transactions implements TransactionRepository {
  _Transactions(this.items);

  final List<TransactionModel> items;
  DateRange? lastRange;

  @override
  Future<List<TransactionModel>> getAll({DateRange? range}) async {
    lastRange = range;
    return List.of(items);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Categories implements CategoryRepository {
  @override
  Future<List<CategoryModel>> getAll({bool includeArchived = false}) async =>
      [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Budgets implements BudgetRepository {
  _Budgets(this.items);

  final List<BudgetModel> items;

  @override
  Future<List<BudgetModel>> getAll({bool includeArchived = false}) async =>
      List.of(items);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _now = DateTime(2026, 9, 11, 10);

TransactionModel _spend(int id, DateTime at, int amount) => TransactionModel(
  id: id,
  type: TransactionType.expense,
  title: 'T$id',
  amount: amount,
  transactionDate: at,
  categoryId: 1,
  createdAt: at,
  updatedAt: at,
);

BudgetModel _budget(int limit) => BudgetModel(
  id: 1,
  name: 'September',
  amountLimit: limit,
  startDate: DateTime(2026, 9, 1),
  endDate: DateTime(2026, 9, 30),
  isArchived: false,
  createdAt: _now,
  updatedAt: _now,
);

void main() {
  tearDown(Get.reset);

  test('jatah hari ini dihitung dari anggaran aktif dan pengeluaran', () async {
    final transactions = _Transactions([
      _spend(1, DateTime(2026, 9, 5), 100000),
      _spend(2, DateTime(2026, 9, 11), 4000),
    ]);
    final controller = Get.put(
      TransactionController(
        transactions,
        categories: _Categories(),
        budgets: _Budgets([_budget(310000)]),
        clock: () => _now,
      ),
    );
    await pumpEventQueue();

    final allowance = controller.allowance.value!;
    // (310000 - 100000) / 20 hari = 10500, dikurangi 4000 hari ini.
    expect(allowance.perDay, 10500);
    expect(allowance.leftToday, 6500);
    expect(transactions.lastRange!.start, DateTime(2026, 9, 1));
    expect(transactions.lastRange!.end, DateTime(2026, 9, 11));
  });

  test('tanpa anggaran aktif jatah kosong', () async {
    final controller = Get.put(
      TransactionController(
        _Transactions([]),
        categories: _Categories(),
        budgets: _Budgets([]),
        clock: () => _now,
      ),
    );
    await pumpEventQueue();
    expect(controller.allowance.value, isNull);
  });

  test('gagal membaca anggaran tidak merusak daftar transaksi', () async {
    final controller = Get.put(
      TransactionController(
        _Transactions([_spend(1, DateTime(2026, 9, 5), 1000)]),
        categories: _Categories(),
        budgets: _ThrowingBudgets(),
        clock: () => _now,
      ),
    );
    await pumpEventQueue();
    expect(controller.allowance.value, isNull);
    expect(controller.list.groups, isNotEmpty);
  });
}

class _ThrowingBudgets implements BudgetRepository {
  @override
  Future<List<BudgetModel>> getAll({bool includeArchived = false}) async =>
      throw StateError('gagal');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
