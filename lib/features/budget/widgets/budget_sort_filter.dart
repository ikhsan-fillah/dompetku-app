import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/category_style.dart';
import '../../../core/widgets/sort_filter_sheet.dart';
import '../controllers/budget_controller.dart';
import '../services/budget_list_service.dart';

/// Lembar "Urutkan & saring" untuk daftar anggaran, dipakai tampilan klasik dan
/// Dune.
Future<void> openBudgetSortFilter(
  BuildContext context,
  BudgetController controller,
) async {
  final result = await showSortFilterSheet<BudgetSort>(
    context,
    value: SortFilterValue(
      sort: controller.sort.value,
      categoryIds: {...controller.categoryFilter},
    ),
    defaultSort: BudgetSort.persentaseTerpakaiTertinggi,
    sortOptions: BudgetSort.values,
    sortLabel: budgetSortLabel,
    showAmount: false,
    showDate: false,
    categories: [
      for (final category in controller.expenseCategories)
        FilterCategory(
          id: category.id!,
          name: category.displayName,
          iconKey: category.iconKey,
          color: CategoryStyle.color(category.colorValue),
        ),
    ],
  );
  if (result == null) return;
  controller.applySortFilter(result.sort, result.categoryIds);
}

String budgetSortLabel(BudgetSort sort) => switch (sort) {
  BudgetSort.persentaseTerpakaiTertinggi => 'Terpakai tertinggi'.tr,
  BudgetSort.sisaTerkecil => 'Sisa terkecil'.tr,
  BudgetSort.limitTerbesar => 'Limit terbesar'.tr,
  BudgetSort.namaAZ => 'Nama A-Z'.tr,
  BudgetSort.namaZA => 'Nama Z-A'.tr,
};
