import '../../../core/constant/domain_enums.dart';
import '../../transaction/models/transaction_model.dart';

/// Satu hari di Kalender.
class CalendarDay {
  const CalendarDay({
    required this.date,
    required this.spent,
    required this.count,
    required this.fill,
    required this.splurge,
    required this.noSpend,
    required this.canPatch,
    required this.biggest,
  });

  final DateTime date;

  /// Pengeluaran hari itu, rupiah.
  final int spent;

  /// Jumlah transaksi (pemasukan dan pengeluaran) hari itu.
  final int count;

  /// Isi bulan 0 sampai 1: pengeluaran ÷ (3 × rata-rata harian bulan itu).
  final double fill;

  /// Pengeluaran sama dengan atau lebih dari 3 × rata-rata harian.
  final bool splurge;

  /// Hari yang ditambal sebagai "tidak belanja" (dan tanpa transaksi).
  final bool noSpend;

  /// Hari yang boleh ditambal atau diurungkan tambalannya.
  final bool canPatch;

  /// Pengeluaran terbesar hari itu, bila ada.
  final TransactionModel? biggest;

  bool get recorded => count > 0 || noSpend;
}

class SpendingCalendarService {
  const SpendingCalendarService._();

  /// Semua hari dalam bulan [month]. [firstRecord] adalah tanggal catatan
  /// pertama; hari sebelumnya tidak bisa ditambal. [noSpend] berisi hari yang
  /// sudah ditambal.
  static List<CalendarDay> month({
    required DateTime month,
    required Iterable<TransactionModel> transactions,
    required Set<DateTime> noSpend,
    required DateTime now,
    DateTime? firstRecord,
  }) {
    final today = _day(now);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final patched = {for (final d in noSpend) _day(d)};
    final first = firstRecord == null ? null : _day(firstRecord);

    final byDay = <int, List<TransactionModel>>{};
    for (final t in transactions) {
      final d = _day(t.transactionDate);
      if (d.year == month.year && d.month == month.month) {
        (byDay[d.day] ??= []).add(t);
      }
    }

    var elapsed = daysInMonth;
    final monthStart = DateTime(month.year, month.month);
    if (today.isBefore(monthStart)) {
      elapsed = 0;
    } else if (today.year == month.year && today.month == month.month) {
      elapsed = today.day;
    }
    var monthSpent = 0;
    for (final entry in byDay.entries) {
      if (entry.key > elapsed) continue;
      for (final t in entry.value) {
        if (t.type == TransactionType.expense) monthSpent += t.amount;
      }
    }
    final average = elapsed == 0 ? 0.0 : monthSpent / elapsed;

    return [
      for (var day = 1; day <= daysInMonth; day++)
        _build(
          DateTime(month.year, month.month, day),
          byDay[day] ?? const [],
          average: average,
          today: today,
          first: first,
          patched: patched,
        ),
    ];
  }

  static CalendarDay _build(
    DateTime date,
    List<TransactionModel> items, {
    required double average,
    required DateTime today,
    required DateTime? first,
    required Set<DateTime> patched,
  }) {
    final isFuture = date.isAfter(today);
    TransactionModel? biggest;
    var spent = 0;
    for (final t in items) {
      if (t.type != TransactionType.expense) continue;
      spent += t.amount;
      if (biggest == null || t.amount > biggest.amount) biggest = t;
    }
    if (isFuture) spent = 0;
    final fill = average <= 0 || spent <= 0
        ? 0.0
        : (spent / (3 * average)).clamp(0.0, 1.0);
    final splurge = average > 0 && spent >= 3 * average;
    final patchable =
        date.isBefore(today) &&
        items.isEmpty &&
        first != null &&
        !date.isBefore(first);
    return CalendarDay(
      date: date,
      spent: spent,
      count: items.length,
      fill: fill,
      splurge: splurge,
      noSpend: items.isEmpty && patched.contains(date),
      canPatch: patchable,
      biggest: biggest,
    );
  }

  /// Hari yang tercatat: ada transaksi, atau ditambal sebagai tidak belanja.
  static Set<DateTime> recordedDays(
    Iterable<TransactionModel> transactions,
    Set<DateTime> noSpend,
  ) => {
    for (final t in transactions) _day(t.transactionDate),
    for (final d in noSpend) _day(d),
  };

  /// Hari tercatat berurutan sampai hari ini. Bila hari ini masih kosong,
  /// dihitung sampai kemarin.
  static int streak({required Set<DateTime> recorded, required DateTime now}) {
    final days = {for (final d in recorded) _day(d)};
    var cursor = _day(now);
    if (!days.contains(cursor))
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    var count = 0;
    while (days.contains(cursor)) {
      count++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    return count;
  }

  /// Jumlah hari bulan [month] bila bulan itu sudah lewat dan semua harinya
  /// tercatat (transaksi atau tambalan); selain itu `null`. Dasar kartu
  /// "hari tanpa putus" di Rekap bulanan.
  static int? completeMonthDays({
    required DateTime month,
    required Set<DateTime> recorded,
    required DateTime now,
  }) {
    final days = DateTime(month.year, month.month + 1, 0).day;
    final last = DateTime(month.year, month.month, days);
    if (!_day(now).isAfter(last)) return null;
    final have = {for (final d in recorded) _day(d)};
    for (var day = 1; day <= days; day++) {
      if (!have.contains(DateTime(month.year, month.month, day))) return null;
    }
    return days;
  }

  static DateTime _day(DateTime value) {
    final local = value.toLocal();
    return DateTime(local.year, local.month, local.day);
  }
}
