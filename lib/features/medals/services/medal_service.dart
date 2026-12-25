import '../models/medal.dart';

/// Ringkasan satu bulan penuh yang sudah selesai. [month] berformat `yyyy-MM`.
class MonthStat {
  const MonthStat({
    required this.month,
    required this.income,
    required this.expense,
    required this.expenseCount,
  });

  final String month;
  final int income;
  final int expense;
  final int expenseCount;
}

/// Hasil satu anggaran kategori pada satu bulan penuh yang sudah selesai.
class BudgetMonthResult {
  const BudgetMonthResult({
    required this.categoryId,
    required this.month,
    required this.over,
    this.isTransport = false,
  });

  final int categoryId;
  final String month;

  /// Pemakaian melewati batas.
  final bool over;

  /// Kategori Transportasi bawaan.
  final bool isTransport;
}

/// Bahan pemeriksaan medali. Semua hitungan di sini murni; pengambilan datanya
/// dari basis data ada di lapisan lain.
class MedalFacts {
  const MedalFacts({
    this.streak = 0,
    this.hasDeposit = false,
    this.unreachedGoals = 0,
    this.bestGoalPercent = 0,
    this.budgetResults = const [],
    this.settledRecurringRules = 0,
    this.recapsOpened = const {},
    this.draftsDismissed = 0,
    this.notificationDraftsConfirmed = 0,
    this.months = const [],
  });

  /// Runtun hari tercatat sampai hari ini.
  final int streak;

  /// Ada satu setoran `move` positif.
  final bool hasDeposit;

  /// Tujuan yang belum tercapai dan berjalan bersamaan.
  final int unreachedGoals;

  /// Persentase tertinggi di antara tujuan.
  final int bestGoalPercent;

  final List<BudgetMonthResult> budgetResults;

  /// Aturan pengeluaran berulang yang pernah tercatat dan tidak punya draf
  /// tertunda.
  final int settledRecurringRules;

  /// Bulan (`yyyy-MM`) yang rekapnya sudah dibuka.
  final Set<String> recapsOpened;
  final int draftsDismissed;
  final int notificationDraftsConfirmed;

  /// Bulan penuh yang sudah selesai, urut dari yang terlama.
  final List<MonthStat> months;
}

class MedalService {
  const MedalService._();

  /// Semua medali yang syaratnya terpenuhi pada [facts]. Yang sudah didapat
  /// tidak ditarik kembali; itu urusan penyimpanan.
  static Set<MedalKey> evaluate(MedalFacts facts) => {
    if (facts.streak >= 30) MedalKey.tikusGurun,
    if (facts.hasDeposit) MedalKey.tetesAir,
    if (facts.unreachedGoals >= 3) MedalKey.cincinAir,
    if (facts.bestGoalPercent >= 50) MedalKey.pintuSietch,
    if (_recovered(facts.budgetResults)) MedalKey.mawCacing,
    if (facts.settledRecurringRules >= 4) MedalKey.thumper,
    if (_twoRecapsInARow(facts.recapsOpened)) MedalKey.bulanKembar,
    if (facts.draftsDismissed >= 10) MedalKey.pisauKris,
    if (facts.notificationDraftsConfirmed >= 50) MedalKey.kelelawarCielago,
    if (_incomeRising(facts.months, rises: 3)) MedalKey.elangGurun,
    if (facts.budgetResults.any((r) => r.isTransport && !r.over))
      MedalKey.ornitopter,
    if (_expenseDropped(facts.months)) MedalKey.troutPasir,
  };

  /// Satu kategori lewat batas pada bulan m lalu di bawah batas pada m+1.
  static bool _recovered(List<BudgetMonthResult> results) {
    final byKey = {for (final r in results) '${r.categoryId}|${r.month}': r};
    for (final r in results) {
      if (!r.over) continue;
      final next = byKey['${r.categoryId}|${_shift(r.month, 1)}'];
      if (next != null && !next.over) return true;
    }
    return false;
  }

  static bool _twoRecapsInARow(Set<String> opened) =>
      opened.any((m) => opened.contains(_shift(m, 1)));

  /// Pemasukan naik [rises] kali berturut-turut: tiap bulan lebih besar dari
  /// bulan sebelumnya, pada bulan yang bersebelahan.
  static bool _incomeRising(List<MonthStat> months, {required int rises}) {
    var run = 0;
    for (var i = 1; i < months.length; i++) {
      final adjacent = _shift(months[i - 1].month, 1) == months[i].month;
      run = adjacent && months[i].income > months[i - 1].income ? run + 1 : 0;
      if (run >= rises) return true;
    }
    return false;
  }

  /// Pengeluaran turun 20% atau lebih dari bulan sebelumnya; keduanya punya
  /// minimal 10 transaksi pengeluaran.
  static bool _expenseDropped(List<MonthStat> months) {
    for (var i = 1; i < months.length; i++) {
      final a = months[i - 1];
      final b = months[i];
      if (_shift(a.month, 1) != b.month) continue;
      if (a.expenseCount < 10 || b.expenseCount < 10) continue;
      if (a.expense > 0 && b.expense * 100 <= a.expense * 80) return true;
    }
    return false;
  }

  static String _shift(String month, int by) {
    final year = int.parse(month.substring(0, 4));
    final m = int.parse(month.substring(5, 7));
    final shifted = DateTime(year, m + by);
    return '${shifted.year.toString().padLeft(4, '0')}-'
        '${shifted.month.toString().padLeft(2, '0')}';
  }
}
