import 'package:get/get.dart';

import '../../../core/utils/date_label.dart';
import '../../../core/utils/formatter.dart';
import '../controllers/transaction_controller.dart';
import '../services/transaction_list_service.dart';

/// Satu filter yang sedang aktif: tulisannya dan cara melepasnya.
typedef ActiveFilter = ({String key, String label, void Function() remove});

/// Semua filter aktif, satu per kriteria (kategori satu per satu), untuk chip
/// yang bisa dilepas di keadaan tanpa hasil. Urutan bukan filter.
List<ActiveFilter> activeFiltersOf(TransactionController c) {
  final query = c.query.value.trim();
  final type = c.filter.value;
  final payment = c.paymentKey.value;
  final min = c.minAmount.value;
  final max = c.maxAmount.value;
  final range = c.filterRange.value;
  String paymentLabel(String key) {
    for (final option in c.paymentOptions) {
      if (option.key == key) return option.label;
    }
    return key.substring(2);
  }

  String categoryName(int id) {
    for (final category in c.categories) {
      if (category.id == id) return category.displayName;
    }
    return 'Kategori'.tr;
  }

  return [
    if (query.isNotEmpty)
      (key: 'query', label: '"$query"', remove: () => c.setQuery('')),
    if (type != TransactionTypeFilter.all)
      (
        key: 'type',
        label: type == TransactionTypeFilter.income
            ? 'Pemasukan'.tr
            : 'Pengeluaran'.tr,
        remove: () => c.setFilter(TransactionTypeFilter.all),
      ),
    if (payment != null)
      (
        key: 'payment',
        label: paymentLabel(payment),
        remove: () => c.setPayment(null),
      ),
    for (final id in c.categoryIds)
      (
        key: 'category-$id',
        label: categoryName(id),
        remove: () => c.removeCategory(id),
      ),
    if (min != null || max != null)
      (
        key: 'amount',
        label: min != null && max != null
            ? '${formatIdr(min)} – ${formatIdr(max)}'
            : min != null
            ? 'Minimal @amount'.trParams({'amount': formatIdr(min)})
            : 'Maksimal @amount'.trParams({'amount': formatIdr(max!)}),
        remove: c.clearAmount,
      ),
    if (range != null)
      (key: 'range', label: DateLabel.range(range), remove: c.clearFilterRange),
  ];
}

/// Tombol utama keadaan tanpa hasil: "Hapus pencarian" bila hanya teks yang
/// aktif, selain itu "Hapus semua filter".
bool onlyQueryActive(List<ActiveFilter> filters) =>
    filters.length == 1 && filters.first.key == 'query';
