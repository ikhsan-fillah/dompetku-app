import 'package:dompetku_app/features/recurring/models/recurring_rule.dart';
import 'package:dompetku_app/features/recurring/services/recurring_next.dart';
import 'package:flutter_test/flutter_test.dart';

RecurringRule _rule(
  int id, {
  int day = 5,
  int amount = 1000,
  bool active = true,
  RecurringType type = RecurringType.expense,
  RecurringFrequency frequency = RecurringFrequency.monthly,
  DateTime? start,
  int? weekday,
}) => RecurringRule(
  id: id,
  name: 'r$id',
  type: type,
  categoryId: 1,
  amount: amount,
  frequency: frequency,
  dayOfMonth: day,
  weekday: weekday,
  startDate: start ?? DateTime(2026, 1, 1),
  mode: RecurringMode.ask,
  isActive: active,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

void main() {
  final now = DateTime(2026, 12, 23, 15);

  test('memilih tagihan terdekat dan menghitung hari', () {
    final next = RecurringNext.bill([_rule(1, day: 5), _rule(2, day: 28)], now);
    expect(next!.rule.id, 2);
    expect(next.date, DateTime(2026, 12, 28));
    expect(next.days, 5);
  });

  test('hari ini dihitung nol hari', () {
    final next = RecurringNext.bill([_rule(1, day: 23)], now);
    expect(next!.days, 0);
  });

  test('tanggal yang sudah lewat bulan ini pindah ke bulan depan', () {
    final next = RecurringNext.bill([_rule(1, day: 5)], now);
    expect(next!.date, DateTime(2027, 1, 5));
    expect(next.days, 13);
  });

  test('pemasukan dan yang nonaktif dilewati', () {
    final next = RecurringNext.bill([
      _rule(1, day: 24, type: RecurringType.income),
      _rule(2, day: 24, active: false),
    ], now);
    expect(next, isNull);
  });

  test('seri tanggal memilih jumlah terbesar', () {
    final next = RecurringNext.bill([
      _rule(1, day: 30, amount: 100),
      _rule(2, day: 30, amount: 900),
    ], now);
    expect(next!.rule.id, 2);
  });

  test('mingguan: hari berikutnya dalam pekan', () {
    // 23 Des 2026 hari Rabu; Jumat = 25.
    final next = RecurringNext.bill([
      _rule(1, frequency: RecurringFrequency.weekly, weekday: 5),
    ], now);
    expect(next!.date, DateTime(2026, 12, 25));
  });

  test('tanpa aturan tidak ada tagihan', () {
    expect(RecurringNext.bill(const [], now), isNull);
  });
}
