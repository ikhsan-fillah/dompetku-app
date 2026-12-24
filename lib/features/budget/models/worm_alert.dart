import 'budget_view_model.dart';

/// Isi halaman Tanda cacing: satu anggaran yang sudah melewati batasnya.
class WormAlert {
  const WormAlert({
    required this.name,
    required this.over,
    required this.used,
    required this.limit,
    required this.daysLeft,
    required this.month,
    required this.budgetId,
    required this.categoryId,
  });

  /// Null bila anggarannya belum terlampaui. [now] dioper supaya bisa dites.
  static WormAlert? from(BudgetViewModel item, {required DateTime now}) {
    if (item.remaining >= 0) return null;
    final today = DateTime(now.year, now.month, now.day);
    final end = DateTime(
      item.budget.endDate.year,
      item.budget.endDate.month,
      item.budget.endDate.day,
    );
    final left = DateTime.utc(
      end.year,
      end.month,
      end.day,
    ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
    return WormAlert(
      name: item.budget.name,
      over: -item.remaining,
      used: item.used,
      limit: item.budget.amountLimit,
      daysLeft: left < 0 ? null : left,
      month: DateTime(item.budget.startDate.year, item.budget.startDate.month),
      budgetId: item.budget.id,
      categoryId: item.budget.categoryId,
    );
  }

  final String name;

  /// Rupiah di atas batas, selalu positif.
  final int over;
  final int used;
  final int limit;

  /// Hari tersisa sampai akhir periode; 0 di hari terakhir, null bila
  /// periodenya sudah berakhir.
  final int? daysLeft;

  /// Bulan awal periode, untuk label "Belanja, Desember".
  final DateTime month;
  final int? budgetId;

  /// Null untuk anggaran tanpa kategori: tidak ada daftar transaksi untuknya.
  final int? categoryId;
}
