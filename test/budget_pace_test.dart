import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/features/budget/models/budget_model.dart';
import 'package:dompetku_app/features/budget/services/budget_pace_service.dart';
import 'package:dompetku_app/features/transaction/models/transaction_model.dart';
import 'package:flutter_test/flutter_test.dart';

final _stamp = DateTime(2026, 12, 1);

BudgetModel _budget({int? categoryId, DateTime? start, DateTime? end}) =>
    BudgetModel(
      id: 1,
      name: 'Anggaran',
      amountLimit: 1000000,
      categoryId: categoryId,
      startDate: start ?? DateTime(2026, 12, 1),
      endDate: end ?? DateTime(2026, 12, 31),
      isArchived: false,
      createdAt: _stamp,
      updatedAt: _stamp,
    );

TransactionModel _tx(
  int amount,
  DateTime at, {
  int categoryId = 1,
  TransactionType type = TransactionType.expense,
}) => TransactionModel(
  type: type,
  title: 't',
  amount: amount,
  transactionDate: at,
  categoryId: categoryId,
  createdAt: _stamp,
  updatedAt: _stamp,
);

void main() {
  // Kamis 24 Des 2026; Senin pekan ini = 21 Des.
  final now = DateTime(2026, 12, 24, 15);

  test('hari ini, pekan ini (sejak Senin), dan rata-rata sehari', () {
    final pace = BudgetPaceService.compute(
      budget: _budget(),
      expenses: [
        _tx(9600, DateTime(2026, 12, 24, 8)),
        _tx(10000, DateTime(2026, 12, 22)),
        _tx(30000, DateTime(2026, 12, 20)), // Sabtu lalu: di luar pekan ini
        _tx(5000, DateTime(2026, 12, 1)),
      ],
      now: now,
    )!;
    expect(pace.today, 9600);
    expect(pace.week, 19600);
    // 54.600 terpakai sampai hari ke-24 -> 2.275 per hari.
    expect(pace.perDay, 2275);
  });

  test('hanya pengeluaran kategori itu, pemasukan diabaikan', () {
    final pace = BudgetPaceService.compute(
      budget: _budget(categoryId: 2),
      expenses: [
        _tx(8000, DateTime(2026, 12, 24), categoryId: 2),
        _tx(50000, DateTime(2026, 12, 24), categoryId: 3),
        _tx(
          70000,
          DateTime(2026, 12, 24),
          categoryId: 2,
          type: TransactionType.income,
        ),
      ],
      now: now,
    )!;
    expect(pace.today, 8000);
    expect(pace.week, 8000);
  });

  test('pekan dipotong awal anggaran yang mulai di tengah pekan', () {
    final pace = BudgetPaceService.compute(
      budget: _budget(start: DateTime(2026, 12, 23)),
      expenses: [
        _tx(1000, DateTime(2026, 12, 22)),
        _tx(4000, DateTime(2026, 12, 23)),
      ],
      now: now,
    )!;
    expect(pace.week, 4000);
    // 2 hari berjalan (23 dan 24 Des).
    expect(pace.perDay, 2000);
  });

  test('anggaran yang sudah selesai memakai seluruh masa berjalannya', () {
    final pace = BudgetPaceService.compute(
      budget: _budget(
        start: DateTime(2026, 11, 1),
        end: DateTime(2026, 11, 30),
      ),
      expenses: [_tx(30000, DateTime(2026, 11, 10))],
      now: now,
    )!;
    expect(pace.today, 0);
    expect(pace.week, 0);
    expect(pace.perDay, 1000);
  });

  test('anggaran yang belum mulai tidak punya ritme', () {
    expect(
      BudgetPaceService.compute(
        budget: _budget(
          start: DateTime(2027, 1, 1),
          end: DateTime(2027, 1, 31),
        ),
        expenses: const [],
        now: now,
      ),
      isNull,
    );
  });
}
