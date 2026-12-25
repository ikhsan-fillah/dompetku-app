import 'dart:async';

import 'package:get/get.dart';

import '../../../core/constant/domain_enums.dart';
import '../../../core/constant/payment_provider.dart';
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
    DateRange? initialRange,
    DateRangePreset? initialPreset,
  }) : _categories = categories,
       _budgets = budgets,
       _initialRange = initialRange,
       _preset = initialPreset ?? DateRangePreset.custom,
       _clock = clock ?? DateTime.now;

  final TransactionRepository _repository;
  final CategoryRepository? _categories;
  final BudgetRepository? _budgets;
  final DateTime Function() _clock;
  final DateRange? _initialRange;
  final _listService = const TransactionListService();

  /// Preset di balik [range]; [DateRangePreset.custom] = rentang tetap.
  DateRangePreset _preset;
  DateRangePreset get preset => _preset;
  bool _duplicating = false;

  final range = Rxn<DateRange>();
  final state = const ResourceState<List<TransactionModel>>.idle().obs;
  final categories = <CategoryModel>[].obs;
  final filter = TransactionTypeFilter.all.obs;
  final sort = TransactionSort.terbaru.obs;
  final query = ''.obs;

  /// Total masuk dan keluar periode ini (bukan hanya halaman yang termuat),
  /// dan jumlah catatannya. Null sampai terbaca, atau bila datanya tidak
  /// bisa dihitung per halaman.
  final summary = Rxn<TransactionSummary>();
  final noteCount = RxnInt();

  /// Chip metode pembayaran: "p:<penyedia>" atau "m:<metode>". Null = semua.
  final paymentKey = RxnString();

  /// Metode yang pernah muncul di daftar ini, untuk deretan chip. Dikumpulkan
  /// dari halaman yang termuat supaya chip tidak hilang saat disaring.
  final paymentOptions = <PaymentChoice>[].obs;

  /// Jatah belanja hari ini; null bila tidak ada anggaran aktif.
  final allowance = Rxn<DailyAllowance>();

  /// Saringan dari lembar "Urutkan & saring" (selain metode, [paymentKey]).
  final categoryIds = <int>{}.obs;
  final minAmount = RxnInt();
  final maxAmount = RxnInt();
  final filterRange = Rxn<DateRange>();

  int get activeFilterCount =>
      (categoryIds.isEmpty ? 0 : 1) +
      (minAmount.value != null || maxAmount.value != null ? 1 : 0) +
      (filterRange.value == null ? 0 : 1) +
      (paymentKey.value == null ? 0 : 1);

  /// Ada kata cari, jenis, metode, atau saringan lembar yang sedang aktif.
  bool get hasCriteria =>
      query.value.trim().isNotEmpty ||
      activeFilterCount > 0 ||
      filter.value != TransactionTypeFilter.all;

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
    range.value ??= _preset == DateRangePreset.custom
        ? _initialRange
        : DateRange.fromPreset(_preset, now: _clock());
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

  /// Mengganti periode (null = semua waktu) lalu memuat ulang.
  Future<void> setPeriod(DateRange? value) async {
    if (value != null) DateRange.validateHistory(value);
    _preset = DateRangePreset.custom;
    range.value = value;
    paymentOptions.clear();
    await load(silent: true);
  }

  /// Periode cepat (hari ini, bulan ini, ...). Rentangnya ikut maju saat hari
  /// berganti.
  Future<void> setPreset(DateRangePreset value) async {
    if (value == DateRangePreset.custom) return;
    _preset = value;
    range.value = DateRange.fromPreset(value, now: _clock());
    paymentOptions.clear();
    await load(silent: true);
  }

  /// Menghitung ulang rentang preset bila hari sudah berganti, supaya catatan
  /// hari ini tidak tersaring oleh "hari ini" yang lama.
  void _rollPeriod() {
    final current = range.value;
    if (_preset == DateRangePreset.custom || current == null) return;
    final next = DateRange.fromPreset(_preset, now: _clock());
    if (next.start != current.start || next.end != current.end) {
      range.value = next;
    }
  }

  /// [transaction] lolos periode, kata cari, dan semua saringan yang aktif.
  bool isShown(TransactionModel transaction) {
    final period = filterRange.value ?? range.value;
    if (period != null && !period.contains(transaction.transactionDate)) {
      return false;
    }
    final income = transaction.type == TransactionType.income;
    switch (filter.value) {
      case TransactionTypeFilter.income when !income:
      case TransactionTypeFilter.expense when income:
        return false;
      default:
    }
    if (categoryIds.isNotEmpty &&
        !categoryIds.contains(transaction.categoryId)) {
      return false;
    }
    final min = minAmount.value;
    if (min != null && transaction.amount < min) return false;
    final max = maxAmount.value;
    if (max != null && transaction.amount > max) return false;
    final key = paymentKey.value;
    if (key != null && PaymentChoice.of(transaction)?.key != key) return false;
    final words = query.value.trim().toLowerCase();
    if (words.isEmpty) return true;
    var category = '';
    for (final item in categories) {
      if (item.id == transaction.categoryId) category = item.name;
    }
    return '${transaction.title} ${transaction.note ?? ''} '
            '${transaction.merchantOrSource ?? ''} $category'
        .toLowerCase()
        .contains(words);
  }

  /// Memilih chip metode; memilih yang sama lagi melepasnya.
  void setPayment(String? key) {
    final next = paymentKey.value == key ? null : key;
    if (paymentKey.value == next) return;
    paymentKey.value = next;
    _resetPagedLoad();
  }

  /// Permintaan halaman dengan semua saringan yang sedang aktif.
  TransactionPageRequest _request({int offset = 0, int? limit}) {
    final key = paymentKey.value;
    return TransactionPageRequest(
      range: filterRange.value ?? range.value,
      filter: filter.value,
      query: query.value,
      sort: sort.value,
      limit: limit ?? pageSize,
      offset: offset,
      categoryIds: {...categoryIds},
      minAmount: minAmount.value,
      maxAmount: maxAmount.value,
      paymentProvider: key != null && key.startsWith('p:')
          ? key.substring(2)
          : null,
      paymentMethod: key != null && key.startsWith('m:')
          ? key.substring(2)
          : null,
    );
  }

  Future<void> _loadSummary() async {
    final pageRepository = _pageRepository;
    if (pageRepository == null) return;
    try {
      final period = filterRange.value ?? range.value;
      final totals = await pageRepository.getSummary(range: period);
      final count = await pageRepository.countPage(
        TransactionPageRequest(range: period),
      );
      summary.value = totals;
      noteCount.value = count;
    } catch (_) {
      summary.value = null;
      noteCount.value = null;
    }
  }

  void _collectPayments(Iterable<TransactionModel> items) {
    final known = {for (final option in paymentOptions) option.key};
    for (final item in items) {
      final option = PaymentChoice.of(item);
      if (option != null && known.add(option.key)) paymentOptions.add(option);
    }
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
    String? paymentKey,
  }) {
    this.paymentKey.value = paymentKey;
    this.sort.value = sort;
    this.categoryIds.assignAll(categoryIds);
    this.minAmount.value = minAmount;
    this.maxAmount.value = maxAmount;
    filterRange.value = range;
    _resetPagedLoad();
  }

  /// Melepas satu kategori dari saringan.
  void removeCategory(int id) {
    if (categoryIds.remove(id)) _resetPagedLoad();
  }

  /// Melepas batas nominal.
  void clearAmount() {
    minAmount.value = null;
    maxAmount.value = null;
    _resetPagedLoad();
  }

  /// Melepas rentang tanggal dari lembar saringan.
  void clearFilterRange() {
    filterRange.value = null;
    _resetPagedLoad();
  }

  /// Menghapus semua kriteria (kata cari, jenis, metode, kategori, nominal,
  /// rentang saringan) dan mengembalikan urutan, dengan satu kali muat ulang.
  void resetCriteria() {
    _queryDebounce?.cancel();
    sort.value = TransactionSort.terbaru;
    query.value = '';
    filter.value = TransactionTypeFilter.all;
    paymentKey.value = null;
    categoryIds.clear();
    minAmount.value = null;
    maxAmount.value = null;
    filterRange.value = null;
    _resetPagedLoad();
  }

  /// Jumlah hasil bila saringan diterapkan (untuk tombol "Tampilkan N").
  Future<int?> countFor({
    required Set<int> categoryIds,
    int? minAmount,
    int? maxAmount,
    DateRange? range,
    String? paymentKey,
  }) async {
    final pageRepository = _pageRepository;
    if (pageRepository == null) return null;
    try {
      final key = paymentKey;
      return await pageRepository.countPage(
        TransactionPageRequest(
          range: range ?? this.range.value,
          filter: filter.value,
          query: query.value,
          categoryIds: categoryIds,
          minAmount: minAmount,
          maxAmount: maxAmount,
          paymentProvider: key != null && key.startsWith('p:')
              ? key.substring(2)
              : null,
          paymentMethod: key != null && key.startsWith('m:')
              ? key.substring(2)
              : null,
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
      // Diam-diam: daftar yang sedang tampil tidak diganti kerangka saat
      // mengetik.
      load(silent: true);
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
      _preset = DateRangePreset.custom;
      range.value = selectedRange;
    } else {
      _rollPeriod();
    }
    final requestId = ++_requestId;
    if (!silent || state.value.status != ResourceStatus.success) {
      state.value = const ResourceState.loading();
    }
    try {
      final pageRepository = _pageRepository;
      if (pageRepository != null) {
        final page = await pageRepository.getPage(_request());
        final categoryRepository = _categoryRepository;
        final loadedCategories = categoryRepository == null
            ? <CategoryModel>[]
            : await categoryRepository.getAll(includeArchived: true);
        if (requestId != _requestId) return;
        _loadedCount = page.length;
        hasMore.value = page.length == pageSize;
        categories.assignAll(loadedCategories);
        _collectPayments(page);
        unawaited(_loadSummary());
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
      final page = await pageRepository.getPage(_request(offset: _loadedCount));
      _collectPayments(page);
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

  /// Menggandakan transaksi ke hari ini. Mengembalikan salinannya, atau null
  /// bila gagal atau penggandaan sebelumnya masih berjalan.
  Future<TransactionModel?> duplicate(TransactionModel transaction) async {
    if (_duplicating) return null;
    _duplicating = true;
    try {
      _rollPeriod();
      final now = _clock();
      TransactionModel copy([int? id]) => TransactionModel(
        id: id,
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
      );
      final id = await _repository.insert(copy());
      await _afterMutation();
      return copy(id);
    } catch (_) {
      state.value = ResourceState.error('Gagal menduplikasi transaksi.'.tr);
      return null;
    } finally {
      _duplicating = false;
    }
  }
}

/// Satu chip metode pembayaran di Transaksi.
class PaymentChoice {
  const PaymentChoice(this.key, this.label);

  /// "p:<penyedia>" untuk penyedia (GoPay, BCA, atau ketikan sendiri),
  /// "m:<metode>" untuk metode tanpa penyedia (Tunai).
  final String key;
  final String label;

  /// Chip untuk satu transaksi; null bila metode dan penyedianya kosong.
  static PaymentChoice? of(TransactionModel item) {
    final provider = item.paymentProvider?.trim();
    if (provider != null && provider.isNotEmpty) {
      return PaymentChoice(
        'p:$provider',
        PaymentProvider.byKey(provider)?.name ?? provider,
      );
    }
    final method = item.paymentMethod;
    if (method == null) return null;
    return PaymentChoice('m:${method.name}', methodLabel(method));
  }

  /// Nama metode untuk tampilan.
  static String methodLabel(PaymentMethod method) => switch (method) {
    PaymentMethod.cash => 'Tunai'.tr,
    PaymentMethod.eWallet => 'E-wallet'.tr,
    PaymentMethod.qris => 'QRIS',
    PaymentMethod.bankTransfer => 'Transfer'.tr,
    PaymentMethod.debitCard => 'Kartu debit'.tr,
    PaymentMethod.creditCard => 'Kartu kredit'.tr,
    PaymentMethod.other => 'Lainnya'.tr,
  };
}
