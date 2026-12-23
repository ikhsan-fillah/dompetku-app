import 'dart:async';

import 'package:get/get.dart';

import '../../../core/services/data_refresh_service.dart';
import '../../../core/state/resource_state.dart';
import '../../../core/utils/date_range.dart';
import '../../../core/utils/validator.dart';
import '../../budget/repositories/budget_repository.dart';
import '../../budget/services/daily_allowance_service.dart';
import '../../category/models/category_model.dart';
import '../../category/repositories/category_repository.dart';
import '../models/transaction_model.dart';
import '../repositories/transaction_repository.dart';
import '../services/transaction_list_service.dart';

class TransactionController extends GetxController {
  TransactionController(
    this._repository, {
    CategoryRepository? categories,
    BudgetRepository? budgets,
    DateTime Function()? clock,
  }) : _categories = categories,
       _budgets = budgets,
       _clock = clock ?? DateTime.now;

  final TransactionRepository _repository;
  final CategoryRepository? _categories;
  final BudgetRepository? _budgets;
  final DateTime Function() _clock;
  final _listService = const TransactionListService();

  final range = Rxn<DateRange>();
  final state = const ResourceState<List<TransactionModel>>.idle().obs;
  final categories = <CategoryModel>[].obs;
  final filter = TransactionTypeFilter.all.obs;
  final sort = TransactionSort.terbaru.obs;
  final query = ''.obs;

  /// Jatah belanja hari ini; null bila tidak ada anggaran aktif.
  final allowance = Rxn<DailyAllowance>();

  /// Saringan dari lembar "Urutkan & saring".
  final categoryIds = <int>{}.obs;
  final minAmount = RxnInt();
  final maxAmount = RxnInt();
  final filterRange = Rxn<DateRange>();

  int get activeFilterCount =>
      (categoryIds.isEmpty ? 0 : 1) +
      (minAmount.value != null || maxAmount.value != null ? 1 : 0) +
      (filterRange.value == null ? 0 : 1);
  final hasMore = true.obs;
  final isLoadingMore = false.obs;

  static const pageSize = 25;
  Timer? _queryDebounce;
  int _loadedCount = 0;

  Worker? _refreshWorker;
  int _requestId = 0;

  CategoryRepository? get _categoryRepository =>
      _categories ??
      (Get.isRegistered<CategoryRepository>()
          ? Get.find<CategoryRepository>()
          : null);

  TransactionPageRepository? get _pageRepository =>
      _repository is TransactionPageRepository
      ? _repository as TransactionPageRepository
      : null;

  /// Daftar yang sudah difilter, dicari, dan dikelompokkan per hari.
  TransactionListResult get list => _listService.build(
    transactions: state.value.data ?? const <TransactionModel>[],
    categories: categories.toList(),
    filter: filter.value,
    query: query.value,
    sort: sort.value,
  );

  @override
  void onInit() {
    super.onInit();
    if (Get.isRegistered<DataRefreshService>()) {
      _refreshWorker = ever<int>(
        Get.find<DataRefreshService>().version,
        (_) => load(silent: true),
      );
    }
    load();
  }

  @override
  void onClose() {
    _refreshWorker?.dispose();
    _queryDebounce?.cancel();
    super.onClose();
  }

  void setFilter(TransactionTypeFilter value) {
    if (filter.value == value) return;
    filter.value = value;
    _resetPagedLoad();
  }

  void setSort(TransactionSort value) {
    if (sort.value == value) return;
    sort.value = value;
    _resetPagedLoad();
  }

  /// Menerapkan urutan dan saringan sekaligus, lalu memuat ulang.
  void applySortFilter({
    required TransactionSort sort,
    required Set<int> categoryIds,
    int? minAmount,
    int? maxAmount,
    DateRange? range,
  }) {
    this.sort.value = sort;
    this.categoryIds.assignAll(categoryIds);
    this.minAmount.value = minAmount;
    this.maxAmount.value = maxAmount;
    filterRange.value = range;
    _resetPagedLoad();
  }

  /// Jumlah hasil bila saringan diterapkan (untuk tombol "Tampilkan N").
  Future<int?> countFor({
    required Set<int> categoryIds,
    int? minAmount,
    int? maxAmount,
    DateRange? range,
  }) async {
    final pageRepository = _pageRepository;
    if (pageRepository == null) return null;
    try {
      return await pageRepository.countPage(
        TransactionPageRequest(
          range: range ?? this.range.value,
          filter: filter.value,
          query: query.value,
          categoryIds: categoryIds,
          minAmount: minAmount,
          maxAmount: maxAmount,
        ),
      );
    } catch (_) {
      return null;
    }
  }

  void setQuery(String value) {
    query.value = value;
    if (_pageRepository == null) return;
    _queryDebounce?.cancel();
    _queryDebounce = Timer(const Duration(milliseconds: 300), () {
      load();
    });
  }

  TransactionModel? findById(int id) {
    for (final item in state.value.data ?? const <TransactionModel>[]) {
      if (item.id == id) return item;
    }
    return null;
  }

  BudgetRepository? get _budgetRepository =>
      _budgets ??
      (Get.isRegistered<BudgetRepository>()
          ? Get.find<BudgetRepository>()
          : null);

  /// Menghitung jatah hari ini. Gagal membaca tidak boleh mengganggu daftar.
  Future<void> _loadAllowance() async {
    final repository = _budgetRepository;
    if (repository == null) return;
    try {
      final now = _clock();
      final today = DateTime(now.year, now.month, now.day);
      final budgets = await repository.getAll();
      DateTime? earliest;
      for (final budget in budgets) {
        if (budget.isArchived || budget.endDate.isBefore(today)) continue;
        final start = DateTime(
          budget.startDate.year,
          budget.startDate.month,
          budget.startDate.day,
        );
        if (start.isAfter(today)) continue;
        if (earliest == null || start.isBefore(earliest)) earliest = start;
      }
      if (earliest == null) {
        allowance.value = null;
        return;
      }
      final spent = await _repository.getAll(
        range: DateRange(start: earliest, end: today),
      );
      allowance.value = DailyAllowanceService.compute(
        budgets: budgets,
        expenses: spent,
        now: now,
      );
    } catch (_) {
      allowance.value = null;
    }
  }

  Future<void> load({DateRange? selectedRange, bool silent = false}) async {
    unawaited(_loadAllowance());
    if (selectedRange != null) {
      DateRange.validateHistory(selectedRange);
      range.value = selectedRange;
    }
    final requestId = ++_requestId;
    if (!silent || state.value.status != ResourceStatus.success) {
      state.value = const ResourceState.loading();
    }
    try {
      final pageRepository = _pageRepository;
      if (pageRepository != null) {
        final page = await pageRepository.getPage(
          TransactionPageRequest(
            range: filterRange.value ?? range.value,
            filter: filter.value,
            query: query.value,
            sort: sort.value,
            limit: pageSize,
            categoryIds: {...categoryIds},
            minAmount: minAmount.value,
            maxAmount: maxAmount.value,
          ),
        );
        final categoryRepository = _categoryRepository;
        final loadedCategories = categoryRepository == null
            ? <CategoryModel>[]
            : await categoryRepository.getAll(includeArchived: true);
        if (requestId != _requestId) return;
        _loadedCount = page.length;
        hasMore.value = page.length == pageSize;
        categories.assignAll(loadedCategories);
        state.value = page.isEmpty
            ? const ResourceState.empty()
            : ResourceState.success(page);
        return;
      }
      final transactions = await _repository.getAll(range: range.value);
      final categoryRepository = _categoryRepository;
      final loadedCategories = categoryRepository == null
          ? <CategoryModel>[]
          : await categoryRepository.getAll(includeArchived: true);
      if (requestId != _requestId) return;
      categories.assignAll(loadedCategories);
      state.value = transactions.isEmpty
          ? const ResourceState.empty()
          : ResourceState.success(transactions);
    } catch (_) {
      if (requestId != _requestId) return;
      state.value = ResourceState.error('Gagal memuat transaksi.'.tr);
    }
  }

  Future<void> loadNextPage() async {
    final pageRepository = _pageRepository;
    if (pageRepository == null ||
        !hasMore.value ||
        isLoadingMore.value ||
        state.value.status != ResourceStatus.success) {
      return;
    }
    isLoadingMore.value = true;
    try {
      final page = await pageRepository.getPage(
        TransactionPageRequest(
          range: filterRange.value ?? range.value,
          filter: filter.value,
          query: query.value,
          sort: sort.value,
          limit: pageSize,
          offset: _loadedCount,
          categoryIds: {...categoryIds},
          minAmount: minAmount.value,
          maxAmount: maxAmount.value,
        ),
      );
      final current = state.value.data ?? const <TransactionModel>[];
      final combined = [...current, ...page];
      _loadedCount = combined.length;
      hasMore.value = page.length == pageSize;
      state.value = ResourceState.success(combined);
    } catch (_) {
      // Halaman yang sudah tampil tetap dipertahankan saat halaman berikutnya gagal.
    } finally {
      isLoadingMore.value = false;
    }
  }

  void _resetPagedLoad() {
    if (_pageRepository == null) return;
    load(silent: true);
  }

  Future<void> _afterMutation() async {
    if (Get.isRegistered<DataRefreshService>()) {
      Get.find<DataRefreshService>().bump();
    } else {
      await load(silent: true);
    }
  }

  Future<bool> save(TransactionModel transaction) async {
    final titleError = requiredText(
      transaction.title,
      fieldName: 'Nama transaksi'.tr,
    );
    final amountError = positiveAmount(transaction.amount);
    if (titleError != null ||
        amountError != null ||
        transaction.categoryId <= 0) {
      return false;
    }
    try {
      if (transaction.id == null) {
        await _repository.insert(transaction);
      } else {
        await _repository.update(transaction);
      }
      await _afterMutation();
      return true;
    } catch (_) {
      state.value = ResourceState.error('Gagal menyimpan transaksi.'.tr);
      return false;
    }
  }

  Future<bool> delete(int id) async {
    try {
      await _repository.delete(id);
      await _afterMutation();
      return true;
    } catch (_) {
      state.value = ResourceState.error('Gagal menghapus transaksi.'.tr);
      return false;
    }
  }

  /// Mengembalikan transaksi yang baru dihapus (tombol Urungkan).
  Future<bool> restore(TransactionModel transaction) async {
    try {
      await _repository.insert(transaction);
      await _afterMutation();
      return true;
    } catch (_) {
      state.value = ResourceState.error('Gagal mengembalikan transaksi.'.tr);
      return false;
    }
  }

  /// Menggandakan transaksi ke hari ini.
  Future<bool> duplicate(TransactionModel transaction) async {
    try {
      final now = DateTime.now();
      await _repository.insert(
        TransactionModel(
          type: transaction.type,
          title: transaction.title,
          amount: transaction.amount,
          currency: transaction.currency,
          transactionDate: now,
          categoryId: transaction.categoryId,
          merchantOrSource: transaction.merchantOrSource,
          paymentMethod: transaction.paymentMethod,
          paymentProvider: transaction.paymentProvider,
          note: transaction.note,
          receiptPath: transaction.receiptPath,
          createdAt: now,
          updatedAt: now,
        ),
      );
      await _afterMutation();
      return true;
    } catch (_) {
      state.value = ResourceState.error('Gagal menduplikasi transaksi.'.tr);
      return false;
    }
  }
}
