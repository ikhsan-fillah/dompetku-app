import '../../../core/constant/domain_enums.dart';
import '../../transaction/models/transaction_model.dart';
import '../models/budget_model.dart';

/// Jatah belanja hari ini: `perDay` sebelum dikurangi pengeluaran hari ini
/// (tidak pernah di bawah nol), `leftToday` sesudahnya. `leftToday` minus
/// berarti hari ini sudah lewat jatah.
class DailyAllowance {
  const DailyAllowance({required this.perDay, required this.leftToday});

  final int perDay;
  final int leftToday;

  bool get isOver => leftToday < 0;

  @override
  bool operator ==(Object other) =>
      other is DailyAllowance &&
      other.perDay == perDay &&
      other.leftToday == leftToday;

  @override
  int get hashCode => Object.hash(perDay, leftToday);

  @override
  String toString() => 'DailyAllowance($perDay, $leftToday)';
}

class DailyAllowanceService {
  const DailyAllowanceService._();

  /// (batas − terpakai sebelum hari ini) ÷ sisa hari termasuk hari ini, lalu
  /// dikurangi pengeluaran hari ini. Memakai anggaran Keseluruhan yang aktif;
  /// bila tidak ada, jumlah dari anggaran per kategori yang aktif. `null`
  /// tanpa anggaran aktif (belum ada, sudah selesai, atau belum mulai).
  static DailyAllowance? compute({
    required Iterable<BudgetModel> budgets,
    required Iterable<TransactionModel> expenses,
    required DateTime now,
  }) {
    final today = _day(now);
    final active = [
      for (final b in budgets)
        if (!b.isArchived &&
            !_day(b.startDate).isAfter(today) &&
            !_day(b.endDate).isBefore(today))
          b,
    ];
    if (active.isEmpty) return null;

    final overall = active.where((b) => b.categoryId == null).toList()
      ..sort((a, b) => b.startDate.compareTo(a.startDate));
    final chosen = overall.isNotEmpty ? [overall.first] : active;

    final spending = [
      for (final t in expenses)
        if (t.type == TransactionType.expense) t,
    ];
    var perDay = 0;
    var left = 0;
    for (final budget in chosen) {
      final start = _day(budget.startDate);
      var before = 0;
      var spentToday = 0;
      for (final t in spending) {
        if (budget.categoryId != null && t.categoryId != budget.categoryId) {
          continue;
        }
        final day = _day(t.transactionDate);
        if (day.isBefore(start)) continue;
        if (day.isBefore(today)) {
          before += t.amount;
        } else if (day == today) {
          spentToday += t.amount;
        }
      }
      final daysLeft = _daysBetween(today, _day(budget.endDate)) + 1;
      final raw = _floorDiv(budget.amountLimit - before, daysLeft);
      perDay += raw < 0 ? 0 : raw;
      left += raw - spentToday;
    }
    return DailyAllowance(perDay: perDay, leftToday: left);
  }

  static DateTime _day(DateTime value) {
    final local = value.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  static int _daysBetween(DateTime from, DateTime to) => DateTime.utc(
    to.year,
    to.month,
    to.day,
  ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

  static int _floorDiv(int a, int b) {
    final q = a ~/ b;
    return (a % b != 0 && (a < 0) != (b < 0)) ? q - 1 : q;
  }
}
