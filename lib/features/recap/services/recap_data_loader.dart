import 'package:get/get.dart';

import '../../budget/models/budget_model.dart';
import '../../calendar/data/no_spend_repository.dart';
import '../../budget/repositories/budget_repository.dart';
import '../../category/models/category_model.dart';
import '../../category/repositories/category_repository.dart';
import '../../transaction/models/transaction_model.dart';
import '../../transaction/repositories/transaction_repository.dart';

class RecapData {
  const RecapData({
    required this.transactions,
    required this.budgets,
    required this.categories,
    this.noSpend = const {},
  });

  final List<TransactionModel> transactions;
  final List<BudgetModel> budgets;
  final Map<int, CategoryModel> categories;

  /// Hari yang ditandai tidak belanja (untuk kartu hari tanpa putus).
  final Set<DateTime> noSpend;

  String categoryName(int id) => categories[id]?.displayName ?? 'Lainnya'.tr;
}

Future<RecapData> loadRecapData() async {
  final results = await Future.wait([
    Get.find<TransactionRepository>().getAll(),
    Get.find<BudgetRepository>().getAll(),
    Get.find<CategoryRepository>().getAll(includeArchived: true),
  ]);
  final categories = results[2] as List<CategoryModel>;
  Set<DateTime> noSpend = const {};
  if (Get.isRegistered<NoSpendRepository>()) {
    try {
      noSpend = await Get.find<NoSpendRepository>().getAll();
    } catch (_) {}
  }
  return RecapData(
    transactions: results[0] as List<TransactionModel>,
    budgets: results[1] as List<BudgetModel>,
    noSpend: noSpend,
    categories: {
      for (final category in categories)
        if (category.id != null) category.id!: category,
    },
  );
}
