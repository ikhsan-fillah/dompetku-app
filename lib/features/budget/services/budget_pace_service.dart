import '../../../core/constant/domain_enums.dart';
import '../../transaction/models/transaction_model.dart';
import '../models/budget_model.dart';

/// Ritme belanja satu anggaran: pengeluaran hari ini, pekan ini, dan rata-rata
/// per hari sejak anggaran mulai.
class BudgetPace {
  const BudgetPace({
    required this.today,
    required this.week,
    required this.perDay,
  });

  final int today;
  final int week;
  final int perDay;

  @override
  bool operator ==(Object other) =>
      other is BudgetPace &&
      other.today == today &&
      other.week == week &&
      other.perDay == perDay;

  @override
  int get hashCode => Object.hash(today, week, perDay);

  @override
  String toString() => 'BudgetPace($today, $week, $perDay)';
}

class BudgetPaceService {
  const BudgetPaceService._();

  /// Definisi (asumsi yang dipakai tampilan):
  /// - hari ini: pengeluaran pada tanggal [now] (0 bila di luar masa anggaran);
  /// - pekan ini: Senin pekan [now] sampai hari ini, dipotong awal dan akhir
  ///   anggaran;
  /// - rata-rata sehari: terpakai sampai hari ini dibagi jumlah hari yang sudah
  ///   berjalan (hari ini ikut dihitung; anggaran yang sudah selesai memakai
  ///   seluruh masanya), dibulatkan ke bawah.
  ///
  /// Hanya pengeluaran yang dihitung, dan bila anggaran punya kategori hanya
  /// kategori itu. Mengembalikan null untuk anggaran yang belum mulai.
  static BudgetPace? compute({
    required BudgetModel budget,
    required Iterable<TransactionModel> expenses,
    required DateTime now,
  }) {
    final today = _day(now);
    final start = _day(budget.startDate);
    final end = _day(budget.endDate);
    if (today.isBefore(start)) return null;

    final until = today.isAfter(end) ? end : today;
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final weekStart = monday.isBefore(start) ? start : monday;

    var todayTotal = 0;
    var weekTotal = 0;
    var total = 0;
    for (final t in expenses) {
      if (t.type != TransactionType.expense) continue;
      if (budget.categoryId != null && t.categoryId != budget.categoryId) {
        continue;
      }
      final day = _day(t.transactionDate);
      if (day.isBefore(start) || day.isAfter(until)) continue;
      total += t.amount;
      if (day == today) todayTotal += t.amount;
      if (!day.isBefore(weekStart)) weekTotal += t.amount;
    }
    final elapsed = until.difference(start).inDays + 1;
    return BudgetPace(
      today: todayTotal,
      week: weekTotal,
      perDay: total ~/ elapsed,
    );
  }

  static DateTime _day(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}
