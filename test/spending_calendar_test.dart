import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/features/calendar/services/spending_calendar_service.dart';
import 'package:dompetku_app/features/transaction/models/transaction_model.dart';
import 'package:flutter_test/flutter_test.dart';

final _stamp = DateTime(2026, 12, 1);

TransactionModel _tx(
  int amount,
  int day, {
  TransactionType type = TransactionType.expense,
  int month = 12,
}) => TransactionModel(
  type: type,
  title: 't$amount',
  amount: amount,
  transactionDate: DateTime(2026, month, day, 12),
  categoryId: 1,
  createdAt: _stamp,
  updatedAt: _stamp,
);

void main() {
  final now = DateTime(2026, 12, 10, 18);
  final month = DateTime(2026, 12);

  test('hari 240000 dengan rata-rata 80000: splurge dan fill 1', () {
    final days = SpendingCalendarService.month(
      month: month,
      transactions: [_tx(240000, 3)],
      noSpend: const {},
      now: DateTime(2026, 12, 3, 20),
      firstRecord: DateTime(2026, 12, 3),
    );
    final day = days[2];
    expect(day.spent, 240000);
    expect(day.splurge, isTrue);
    expect(day.fill, 1);
    expect(day.biggest!.amount, 240000);
    expect(days.length, 31);
    // Hari depan kosong.
    expect(days[3].spent, 0);
    expect(days[3].fill, 0);
  });

  test('isi bulan sebanding dengan 3 x rata-rata, dibatasi 0 sampai 1', () {
    final days = SpendingCalendarService.month(
      month: month,
      transactions: [_tx(100000, 1), _tx(20000, 2)],
      noSpend: const {},
      now: DateTime(2026, 12, 4),
      firstRecord: DateTime(2026, 12, 1),
    );
    // Rata-rata 120000 / 4 hari = 30000.
    expect(days[1].fill, closeTo(20000 / 90000, 1e-9));
    expect(days[1].splurge, isFalse);
    expect(days[0].fill, 1);
    expect(days[0].splurge, isTrue);
  });

  test('bulan tanpa pengeluaran: semua fill 0 dan tanpa splurge', () {
    final days = SpendingCalendarService.month(
      month: month,
      transactions: [_tx(500000, 4, type: TransactionType.income)],
      noSpend: const {},
      now: now,
      firstRecord: DateTime(2026, 12, 4),
    );
    expect(days.every((d) => d.fill == 0 && !d.splurge), isTrue);
    expect(days[3].count, 1);
    expect(days[3].spent, 0);
  });

  test('pengeluaran bulan lain tidak dihitung', () {
    final days = SpendingCalendarService.month(
      month: month,
      transactions: [_tx(900000, 5, month: 11)],
      noSpend: const {},
      now: now,
    );
    expect(days.every((d) => d.spent == 0 && d.count == 0), isTrue);
  });

  test(
    'tambal: hanya hari lalu, kosong, dan tidak sebelum catatan pertama',
    () {
      final days = SpendingCalendarService.month(
        month: month,
        transactions: [_tx(1000, 3), _tx(1000, 7)],
        noSpend: {DateTime(2026, 12, 5)},
        now: now,
        firstRecord: DateTime(2026, 12, 3),
      );
      expect(days[0].canPatch, isFalse, reason: 'sebelum catatan pertama');
      expect(days[2].canPatch, isFalse, reason: 'sudah ada transaksi');
      expect(days[3].canPatch, isTrue);
      expect(days[4].canPatch, isTrue);
      expect(days[4].noSpend, isTrue);
      expect(days[4].recorded, isTrue);
      expect(days[9].canPatch, isFalse, reason: 'hari ini');
      expect(days[10].canPatch, isFalse, reason: 'hari depan');
    },
  );

  test('tanpa catatan sama sekali tidak ada yang bisa ditambal', () {
    final days = SpendingCalendarService.month(
      month: month,
      transactions: const [],
      noSpend: const {},
      now: now,
    );
    expect(days.any((d) => d.canPatch), isFalse);
  });

  group('runtun', () {
    final today = DateTime(2026, 12, 10, 9);
    Set<DateTime> days(List<int> list) => {
      for (final d in list) DateTime(2026, 12, d),
    };

    test('tidak putus oleh hari ini yang masih kosong', () {
      expect(
        SpendingCalendarService.streak(recorded: days([7, 8, 9]), now: today),
        3,
      );
    });

    test('hari ini tercatat ikut dihitung', () {
      expect(
        SpendingCalendarService.streak(recorded: days([8, 9, 10]), now: today),
        3,
      );
    });

    test('putus oleh satu hari kosong kemarin', () {
      expect(
        SpendingCalendarService.streak(
          recorded: days([5, 6, 7, 8]),
          now: today,
        ),
        0,
      );
      expect(
        SpendingCalendarService.streak(
          recorded: days([5, 6, 7, 8, 10]),
          now: today,
        ),
        1,
      );
    });

    test('tersambung lagi setelah hari kosong ditambal', () {
      final txs = [_tx(1, 6), _tx(1, 7), _tx(1, 9), _tx(1, 10)];
      expect(
        SpendingCalendarService.streak(
          recorded: SpendingCalendarService.recordedDays(txs, const {}),
          now: today,
        ),
        2,
      );
      expect(
        SpendingCalendarService.streak(
          recorded: SpendingCalendarService.recordedDays(txs, {
            DateTime(2026, 12, 8),
          }),
          now: today,
        ),
        5,
      );
    });

    test('lintas bulan dan kosong', () {
      expect(
        SpendingCalendarService.streak(
          recorded: {
            DateTime(2026, 11, 29),
            DateTime(2026, 11, 30),
            DateTime(2026, 12, 1),
          },
          now: DateTime(2026, 12, 1, 8),
        ),
        3,
      );
      expect(SpendingCalendarService.streak(recorded: {}, now: today), 0);
    });
  });
}
