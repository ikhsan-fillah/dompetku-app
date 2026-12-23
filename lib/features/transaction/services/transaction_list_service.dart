import 'package:get/get.dart';
import '../../../core/constant/domain_enums.dart';
import '../../../core/utils/date_range.dart';
import '../../category/models/category_model.dart';
import '../../dashboard/models/dashboard_view_models.dart';
import '../models/transaction_model.dart';

enum TransactionTypeFilter { all, expense, income }

enum TransactionSort {
  terbaru,
  terlama,
  nominalTerbesar,
  nominalTerkecil,
  namaAZ,
  namaZA,
  kategoriAZ,
}

/// Saringan tambahan daftar transaksi. Antar jenis digabung dengan "dan",
/// di dalam satu jenis dengan "atau". Jenis kosong berarti tidak menyaring.
class TransactionFilter {
  const TransactionFilter({
    this.methods = const {},
    this.providers = const {},
    this.categoryIds = const {},
    this.minAmount,
    this.maxAmount,
    this.range,
  });

  /// Metode dan penyedia adalah satu jenis ("Metode"): lolos bila metodenya
  /// ada di [methods] atau penyedianya ada di [providers].
  final Set<PaymentMethod> methods;
  final Set<String> providers;
  final Set<int> categoryIds;

  /// Batas nominal, keduanya termasuk. Sama besar tetap menemukan nominal itu.
  final int? minAmount;
  final int? maxAmount;

  /// Rentang tanggal, kedua ujung termasuk.
  final DateRange? range;

  static const none = TransactionFilter();

  bool get isEmpty =>
      methods.isEmpty &&
      providers.isEmpty &&
      categoryIds.isEmpty &&
      minAmount == null &&
      maxAmount == null &&
      range == null;

  bool matches(TransactionModel t) {
    if (methods.isNotEmpty || providers.isNotEmpty) {
      final provider = t.paymentProvider;
      final ok =
          (t.paymentMethod != null && methods.contains(t.paymentMethod)) ||
          (provider != null && providers.contains(provider));
      if (!ok) return false;
    }
    if (categoryIds.isNotEmpty && !categoryIds.contains(t.categoryId)) {
      return false;
    }
    final min = minAmount;
    if (min != null && t.amount < min) return false;
    final max = maxAmount;
    if (max != null && t.amount > max) return false;
    final range = this.range;
    if (range != null && !range.contains(t.transactionDate.toLocal())) {
      return false;
    }
    return true;
  }
}

class TransactionDayGroup {
  const TransactionDayGroup({required this.date, required this.items});

  final DateTime date;
  final List<RecentTransactionItem> items;
}

class TransactionListResult {
  const TransactionListResult({
    required this.groups,
    required this.items,
    required this.income,
    required this.expense,
  });

  final List<TransactionDayGroup> groups;
  final List<RecentTransactionItem> items;
  final int income;
  final int expense;

  bool get isEmpty => groups.isEmpty && items.isEmpty;

  bool get isGrouped => groups.isNotEmpty && items.isEmpty;
}

/// Menyusun daftar transaksi: filter jenis, pencarian, dan pengelompokan per hari.
class TransactionListService {
  const TransactionListService();

  TransactionListResult build({
    required Iterable<TransactionModel> transactions,
    required List<CategoryModel> categories,
    TransactionTypeFilter filter = TransactionTypeFilter.all,
    String query = '',
    TransactionSort sort = TransactionSort.terbaru,
    TransactionFilter advanced = TransactionFilter.none,
  }) {
    final byId = {
      for (final category in categories)
        if (category.id != null) category.id!: category,
    };
    final needle = query.trim().toLowerCase();

    final selected = transactions.where((item) {
      final typeOk = switch (filter) {
        TransactionTypeFilter.all => true,
        TransactionTypeFilter.expense => item.type == TransactionType.expense,
        TransactionTypeFilter.income => item.type == TransactionType.income,
      };
      if (!typeOk) return false;
      if (!advanced.matches(item)) return false;
      if (needle.isEmpty) return true;
      final haystack = [
        item.title,
        item.note ?? '',
        item.merchantOrSource ?? '',
        byId[item.categoryId]?.displayName ?? '',
      ].join(' ').toLowerCase();
      return haystack.contains(needle);
    }).toList()..sort((a, b) => _compare(a, b, sort, byId));

    var income = 0;
    var expense = 0;
    final flat = <RecentTransactionItem>[];
    final groups = <DateTime, List<RecentTransactionItem>>{};
    for (final item in selected) {
      if (item.type == TransactionType.income) {
        income += item.amount;
      } else {
        expense += item.amount;
      }
      final local = item.transactionDate.toLocal();
      final day = DateTime(local.year, local.month, local.day);
      final category = byId[item.categoryId];
      final view = RecentTransactionItem(
        id: item.id ?? 0,
        title: item.title,
        categoryName: category?.displayName ?? 'Tanpa kategori'.tr,
        iconKey: category?.iconKey ?? 'more_horiz',
        colorValue: category?.colorValue ?? 0xFF90A4AE,
        amount: item.amount,
        isIncome: item.type == TransactionType.income,
        date: local,
      );
      if (sort == TransactionSort.terbaru || sort == TransactionSort.terlama) {
        groups.putIfAbsent(day, () => []).add(view);
      } else {
        flat.add(view);
      }
    }
    return TransactionListResult(
      groups: [
        for (final entry in groups.entries)
          TransactionDayGroup(date: entry.key, items: entry.value),
      ],
      items: flat,
      income: income,
      expense: expense,
    );
  }

  int _compare(
    TransactionModel a,
    TransactionModel b,
    TransactionSort sort,
    Map<int, CategoryModel> categories,
  ) {
    int byDate() {
      final value = b.transactionDate.compareTo(a.transactionDate);
      return value != 0 ? value : (b.id ?? 0).compareTo(a.id ?? 0);
    }

    int byId() => (b.id ?? 0).compareTo(a.id ?? 0);
    int byName() => a.title.toLowerCase().compareTo(b.title.toLowerCase());
    int byCategory() =>
        (categories[a.categoryId]?.displayName ?? 'Tanpa kategori'.tr)
            .toLowerCase()
            .compareTo(
              (categories[b.categoryId]?.displayName ?? 'Tanpa kategori'.tr)
                  .toLowerCase(),
            );

    final value = switch (sort) {
      TransactionSort.terbaru => byDate(),
      TransactionSort.terlama => -byDate(),
      TransactionSort.nominalTerbesar => b.amount.compareTo(a.amount),
      TransactionSort.nominalTerkecil => a.amount.compareTo(b.amount),
      TransactionSort.namaAZ => byName(),
      TransactionSort.namaZA => -byName(),
      TransactionSort.kategoriAZ => byCategory(),
    };
    if (value != 0) return value;
    final date = b.transactionDate.compareTo(a.transactionDate);
    return date != 0 ? date : byId();
  }
}
