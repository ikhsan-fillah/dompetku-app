import '../models/goal_entry.dart';
import '../models/savings_goal.dart';

/// Hitungan ringan untuk kartu rincian tujuan: saran sisihkan, setoran
/// terakhir, dan perkiraan selesai. Semuanya murni dan menerima `now`.
abstract final class GoalInsight {
  /// Setoran atau pengambilan terakhir (bukan saldo awal), atau null bila belum
  /// ada.
  static GoalEntry? lastMove(List<GoalEntry> entries) {
    GoalEntry? latest;
    for (final entry in entries) {
      if (entry.kind != GoalEntryKind.move) continue;
      if (latest == null || entry.createdAt.isAfter(latest.createdAt)) {
        latest = entry;
      }
    }
    return latest;
  }

  /// Jumlah per bulan yang perlu disisihkan agar [goal] tercapai tepat pada
  /// tanggal targetnya; null bila tidak ada tanggal, sudah tercapai, atau
  /// tanggalnya sudah lewat.
  static int? monthlyToReachDate(SavingsGoal goal, DateTime now) {
    final date = goal.targetDate;
    if (date == null || goal.isReached) return null;
    final months = (date.year - now.year) * 12 + date.month - now.month;
    if (months <= 0) return null;
    return (goal.remaining + months - 1) ~/ months;
  }

  /// Perkiraan bulan selesai dari rata-rata setoran: dihitung dari setoran
  /// (bukan pengambilan) selama paling sedikit 30 hari terakhir. Null bila
  /// setorannya kurang dari dua, atau rata-ratanya nol, atau sudah tercapai.
  static DateTime? estimateFinish(
    SavingsGoal goal,
    List<GoalEntry> entries,
    DateTime now,
  ) {
    if (goal.isReached) return null;
    final moves = entries
        .where((e) => e.kind == GoalEntryKind.move)
        .toList(growable: false);
    if (moves.length < 2) return null;
    var first = moves.first.createdAt;
    var net = 0;
    for (final entry in moves) {
      if (entry.createdAt.isBefore(first)) first = entry.createdAt;
      net += entry.amount;
    }
    if (net <= 0) return null;
    final days = now.difference(first).inDays;
    final span = days < 30 ? 30 : days;
    final perMonth = net * 30 / span;
    if (perMonth <= 0) return null;
    final months = (goal.remaining / perMonth).ceil();
    return DateTime(now.year, now.month + months, 1);
  }

  /// Bulan yang masih dibutuhkan bila [perMonth] rupiah disisihkan tiap bulan.
  static int? monthsToFinish(SavingsGoal goal, int perMonth) {
    if (perMonth <= 0) return null;
    return (goal.remaining + perMonth - 1) ~/ perMonth;
  }

  /// Hasil setor atau ambil sebesar [amount] pada [goal]: dijepit ke target
  /// (setor) atau ke isi (ambil). [clamped] true bila angkanya dipotong.
  static ({int amount, bool clamped}) clampMove(
    SavingsGoal goal,
    int amount, {
    required bool withdraw,
  }) {
    final limit = withdraw ? goal.savedAmount : goal.remaining;
    if (amount > limit) return (amount: limit, clamped: true);
    return (amount: amount, clamped: false);
  }
}
