import 'package:get/get.dart';

import '../../../core/utils/date_label.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/widgets/sort_filter_sheet.dart';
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

/// Pilihan "Metode pembayaran" di lembar saring. Metode yang sedang dipilih
/// tetap ada walau daftar yang dimuat tidak lagi memuatnya.
List<FilterPayment> filterPaymentsOf(TransactionController c) {
  final selected = c.paymentKey.value;
  return [
    for (final option in c.paymentOptions)
      FilterPayment(option.key, option.label),
    if (selected != null && c.paymentOptions.every((o) => o.key != selected))
      FilterPayment(selected, selected.substring(2)),
  ];
}

/// Tombol utama keadaan tanpa hasil: "Hapus pencarian" bila hanya teks yang
/// aktif, selain itu "Hapus semua filter".
bool onlyQueryActive(List<ActiveFilter> filters) =>
    filters.length == 1 && filters.first.key == 'query';
