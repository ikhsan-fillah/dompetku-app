import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/features/budget/models/budget_model.dart';
import 'package:dompetku_app/features/budget/services/daily_allowance_service.dart';
import 'package:dompetku_app/features/transaction/models/transaction_model.dart';
import 'package:flutter_test/flutter_test.dart';

final _stamp = DateTime(2026, 12, 1);

BudgetModel _budget({
  int limit = 310000,
  int? categoryId,
  DateTime? start,
  DateTime? end,
  bool archived = false,
}) => BudgetModel(
  id: 1,
  name: 'Anggaran',
  amountLimit: limit,
  categoryId: categoryId,
  startDate: start ?? DateTime(2026, 12, 1),
  endDate: end ?? DateTime(2026, 12, 31),
  isArchived: archived,
  createdAt: _stamp,
  updatedAt: _stamp,
);

TransactionModel _spend(int amount, DateTime at, {int categoryId = 1}) =>
    TransactionModel(
      type: TransactionType.expense,
      title: 't',
      amount: amount,
      transactionDate: at,
      categoryId: categoryId,
      createdAt: _stamp,
      updatedAt: _stamp,
    );

void main() {
  final now = DateTime(2026, 12, 11, 15);

  test('batas 310000, terpakai 100000, 21 hari tersisa, hari ini 4000', () {
    final result = DailyAllowanceService.compute(
      budgets: [_budget()],
      expenses: [
        _spend(100000, DateTime(2026, 12, 5)),
        _spend(4000, DateTime(2026, 12, 11, 9)),
      ],
      now: now,
    );
    expect(result, const DailyAllowance(perDay: 10000, leftToday: 6000));
  });

  test('hari terakhir periode membagi 1', () {
    final result = DailyAllowanceService.compute(
      budgets: [_budget(limit: 100000)],
      expenses: [_spend(60000, DateTime(2026, 12, 20))],
      now: DateTime(2026, 12, 31, 8),
    );
    expect(result!.perDay, 40000);
    expect(result.leftToday, 40000);
  });

  test(
    'tanpa anggaran, selesai, belum mulai, atau diarsip menghasilkan null',
    () {
      expect(
        DailyAllowanceService.compute(budgets: [], expenses: [], now: now),
        isNull,
      );
      expect(
        DailyAllowanceService.compute(
          budgets: [_budget(end: DateTime(2026, 12, 10))],
          expenses: [],
          now: now,
        ),
        isNull,
      );
      expect(
        DailyAllowanceService.compute(
          budgets: [_budget(start: DateTime(2026, 12, 12))],
          expenses: [],
          now: now,
        ),
        isNull,
      );
      expect(
        DailyAllowanceService.compute(
          budgets: [_budget(archived: true)],
          expenses: [],
          now: now,
        ),
        isNull,
      );
    },
  );

  test('terpakai melebihi batas: perDay 0 dan leftToday minus', () {
    final result = DailyAllowanceService.compute(
      budgets: [_budget(limit: 100000)],
      expenses: [
        _spend(150000, DateTime(2026, 12, 3)),
        _spend(5000, DateTime(2026, 12, 11)),
      ],
      now: now,
    );
    expect(result!.perDay, 0);
    expect(result.leftToday, lessThan(0));
    expect(result.isOver, isTrue);
  });

  test('anggaran Keseluruhan menang; tanpa itu, jumlah per kategori', () {
    final overall = _budget(limit: 210000);
    final food = _budget(limit: 210000, categoryId: 1);
    final fun = _budget(limit: 105000, categoryId: 2);
    final spent = [
      _spend(10000, DateTime(2026, 12, 11), categoryId: 1),
      _spend(3000, DateTime(2026, 12, 11), categoryId: 2),
    ];
    expect(
      DailyAllowanceService.compute(
        budgets: [food, fun, overall],
        expenses: spent,
        now: now,
      ),
      const DailyAllowance(perDay: 10000, leftToday: -3000),
    );
    // 210000/21 = 10000, 105000/21 = 5000; hari ini 13000 keluar.
    expect(
      DailyAllowanceService.compute(
        budgets: [food, fun],
        expenses: spent,
        now: now,
      ),
      const DailyAllowance(perDay: 15000, leftToday: 2000),
    );
  });

  test('pemasukan dan pengeluaran sebelum anggaran dimulai tidak dihitung', () {
    final income = TransactionModel(
      type: TransactionType.income,
      title: 'gaji',
      amount: 999999,
      transactionDate: DateTime(2026, 12, 5),
      categoryId: 1,
      createdAt: _stamp,
      updatedAt: _stamp,
    );
    final result = DailyAllowanceService.compute(
      budgets: [_budget(start: DateTime(2026, 12, 8))],
      expenses: [income, _spend(50000, DateTime(2026, 12, 2))],
      now: now,
    );
    // 310000 / 21 hari tersisa, tanpa pengeluaran yang dihitung.
    expect(result!.perDay, 14761);
  });
}
