import 'package:get/get.dart';

import '../../../core/services/data_refresh_service.dart';
import '../../../core/state/resource_state.dart';
import '../../../core/utils/date_range.dart';
import '../../category/repositories/category_repository.dart';
import '../../transaction/repositories/transaction_repository.dart';
import '../models/dashboard_summary_model.dart';
import '../models/dashboard_view_models.dart';
import '../models/expense_slice.dart';
import '../models/spending_trend_point.dart';
import '../services/dashboard_insights_service.dart';
import '../services/expense_breakdown_service.dart';
import '../services/financial_calculation_service.dart';

class DashboardData {
  const DashboardData({
    required this.summary,
    required this.trend,
    required this.previousPeriodExpenseChange,
    required this.expenses,
    this.favorites = const [],
    this.recent = const [],
    this.insight,
  });

  final DashboardSummaryModel summary;
  final List<SpendingTrendPoint> trend;
  final double previousPeriodExpenseChange;
  final List<ExpenseSlice> expenses;
  final List<CategoryCardData> favorites;
  final List<RecentTransactionItem> recent;
  final DashboardInsight? insight;
}

class DashboardController extends GetxController {
  DashboardController(
    this._transactions,
    this._calculations,
    this._categories, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final TransactionRepository _transactions;
  final FinancialCalculationService _calculations;
  final CategoryRepository _categories;
  final DateTime Function() _clock;
  final _breakdown = const ExpenseBreakdownService();
  final _insights = const DashboardInsightsService();
  final range = DateRange.fromPreset(DateRangePreset.currentMonth).obs;
  final preset = DateRangePreset.currentMonth.obs;
  final state = const ResourceState<DashboardData>.idle().obs;

  /// True bila pengguna pernah mencatat setidaknya satu transaksi (periode apa pun).
  final hasAnyTransactions = false.obs;
  final hasTransactionsInPeriod = false.obs;

  Worker? _refreshWorker;
  int _requestId = 0;

  @override
  void onInit() {
    super.onInit();
    if (Get.isRegistered<DataRefreshService>()) {
      _refreshWorker = ever<int>(
        Get.find<DataRefreshService>().version,
        (_) => refreshDashboard(silent: true),
      );
    }
    refreshDashboard();
  }

  @override
  void onClose() {
    _refreshWorker?.dispose();
    super.onClose();
  }

  /// Memilih rentang cepat (hari ini, minggu, bulan, ...). Rentang kustom lewat [setRange].
  Future<void> setPreset(DateRangePreset value) async {
    if (value == DateRangePreset.custom) return;
    preset.value = value;
    range.value = DateRange.fromPreset(value, now: _clock());
    await refreshDashboard();
  }

  Future<void> setRange(DateRange value) async {
    DateRange.validateHistory(value);
    preset.value = DateRangePreset.custom;
    range.value = value;
    await refreshDashboard();
  }

  /// Menghitung ulang rentang preset bila hari sudah berganti.
  void _rollPeriod() {
    if (preset.value == DateRangePreset.custom) return;
    final next = DateRange.fromPreset(preset.value, now: _clock());
    if (next.start != range.value.start || next.end != range.value.end) {
      range.value = next;
    }
  }

  /// Memuat ulang ringkasan. Bila [silent] true dan data sudah tampil,
  /// layar tidak berkedip ke keadaan memuat.
  Future<void> refreshDashboard({bool silent = false}) async {
    final requestId = ++_requestId;
    if (!silent || state.value.status != ResourceStatus.success) {
      state.value = const ResourceState.loading();
    }
    try {
      _rollPeriod();
      final selected = range.value;
      // Hanya periode terpilih dan periode pembandingnya yang dibaca.
      final comparison = selected.previousEquivalentPeriod;
      final transactions = await _transactions.getAll(
        range: DateRange(start: comparison.start, end: selected.end),
      );
      final totalCount = await _transactions.count();
      if (requestId != _requestId) return;
      hasAnyTransactions.value = totalCount > 0;
      final current = transactions
          .where((item) => selected.contains(item.transactionDate))
          .toList();
      hasTransactionsInPeriod.value = current.isNotEmpty;
      final categories = await _categories.getAll(includeArchived: true);
      if (requestId != _requestId) return;

      if (current.isEmpty) {
        final cards = _insights.zeroStateCards(categories);
        state.value = ResourceState.success(
          DashboardData(
            summary: const DashboardSummaryModel(
              income: 0,
              expense: 0,
              balance: 0,
            ),
            trend: const [],
            previousPeriodExpenseChange: 0,
            expenses: [
              for (final card in cards)
                ExpenseSlice(
                  categoryId: card.categoryId,
                  name: card.name,
                  colorValue: card.colorValue,
                  amount: 0,
                  percent: 0,
                ),
            ],
            favorites: cards,
            recent: const [],
            insight: null,
          ),
        );
        return;
      }

      final totals = _calculations.categoryTotals(transactions, selected);
      final previousTotals = _calculations.categoryTotals(
        transactions,
        selected.previousEquivalentPeriod,
      );
      final trend = _calculations.dailyExpenses(transactions, selected);
      state.value = ResourceState.success(
        DashboardData(
          summary: _calculations.summary(transactions, selected),
          trend: trend,
          previousPeriodExpenseChange: _calculations
              .previousPeriodExpenseChange(transactions, selected),
          expenses: _breakdown.build(totals, categories),
          favorites: _insights.favoriteCards(
            totals: totals,
            categories: categories,
          ),
          recent: _insights.recentTransactions(
            transactions: transactions,
            categories: categories,
            range: selected,
          ),
          insight: _insights.spendingInsight(
            current: totals,
            previous: previousTotals,
            categories: categories,
          ),
        ),
      );
    } catch (_) {
      if (requestId != _requestId) return;
      state.value = ResourceState.error('Gagal memuat ringkasan dashboard.'.tr);
    }
  }
}
