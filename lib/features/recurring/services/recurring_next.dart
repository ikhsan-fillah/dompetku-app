import '../models/recurring_rule.dart';
import 'recurring_generator.dart';

/// Tagihan keluar terdekat dari semua aturan aktif.
class NextBill {
  const NextBill({required this.rule, required this.date, required this.days});

  final RecurringRule rule;
  final DateTime date;

  /// Hari dari [now] ke [date]; 0 berarti hari ini.
  final int days;
}

/// Mencari tagihan berikutnya. Hanya pengeluaran yang aktif; pemasukan
/// berulang (gaji) bukan tagihan. Seri memilih jumlah yang lebih besar.
class RecurringNext {
  const RecurringNext._();

  static NextBill? bill(
    Iterable<RecurringRule> rules,
    DateTime now, {
    RecurringGenerator generator = const RecurringGenerator(),
  }) {
    final today = DateTime(now.year, now.month, now.day);
    NextBill? best;
    for (final rule in rules) {
      if (!rule.isActive || rule.type != RecurringType.expense) continue;
      final date = generator.nextOn(rule, today);
      if (date == null) continue;
      final better =
          best == null ||
          date.isBefore(best.date) ||
          (date == best.date && rule.amount > best.rule.amount);
      if (better) {
        best = NextBill(
          rule: rule,
          date: date,
          days: date.difference(today).inDays,
        );
      }
    }
    return best;
  }
}
