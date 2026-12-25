import 'dart:io';

import 'package:get/get.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constant/domain_enums.dart';
import '../../../core/services/data_refresh_service.dart';
import '../../../core/state/resource_state.dart';
import '../../../core/i18n/app_language.dart';
import '../../../core/utils/date_range.dart';
import '../../backup/services/excel_export.dart';
import '../../category/repositories/category_repository.dart';
import '../../dashboard/models/dashboard_summary_model.dart';
import '../../dashboard/services/financial_calculation_service.dart';
import '../../transaction/repositories/transaction_repository.dart';
import '../../trend/models/monthly_trend.dart';
import '../../trend/services/monthly_trend_service.dart';
import '../services/payment_breakdown_service.dart';

class ReportData {
  const ReportData({
    required this.summary,
    required this.expensesByCategory,
    required this.expenseChange,
    required this.dailyAverage,
    this.highestSpendingDay,
    this.highestSpendingDayAmount = 0,
    this.topMerchant,
    this.topMerchantCount = 0,
    this.previousExpense = 0,
    this.previousIncome = 0,
    this.spendingTrend,
    this.incomeTrend,
    this.paymentGroups = const [],
    this.isEmpty = false,
  });

  final DashboardSummaryModel summary;
  final List<ReportCategoryTotal> expensesByCategory;
  final double expenseChange;
  final double dailyAverage;
  final DateTime? highestSpendingDay;
  final int highestSpendingDayAmount;
  final String? topMerchant;
  final int topMerchantCount;

  final int previousExpense;

  /// Pemasukan bulan pembanding, untuk perbandingan di kartu Pemasukan.
  final int previousIncome;

  /// Pengeluaran per hari pada bulan laporan, untuk kartu Tren pengeluaran.
  final MonthlyTrend? spendingTrend;

  /// Pemasukan per hari pada bulan laporan, untuk kartu Tren pemasukan.
  final MonthlyTrend? incomeTrend;

  /// Pengeluaran bulan laporan per metode pembayaran, terbesar dulu.
  final List<PaymentGroup> paymentGroups;

  /// Tidak ada transaksi sama sekali pada periode. Laporan tetap tampil
  /// dengan isi kosong, bukan pesan saja.
  final bool isEmpty;
}

class ReportCategoryTotal {
  const ReportCategoryTotal({
    required this.categoryId,
    required this.name,
    required this.colorValue,
    required this.amount,
    this.iconKey = '',
  });

  final int categoryId;
  final String name;
  final int colorValue;
  final int amount;

  /// Kunci ikon kategori (untuk tampilan Dune); kosong bila tidak diketahui.
  final String iconKey;
}

class ReportController extends GetxController {
  ReportController(
    this._transactions,
    this._categories,
    this._calculations, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final TransactionRepository _transactions;
  final CategoryRepository _categories;
  final FinancialCalculationService _calculations;
  final DateTime Function() _clock;
  late final range = DateRange.fromPreset(
    DateRangePreset.currentMonth,
    now: _clock(),
  ).obs;
  late final month = _firstOfMonth(_clock()).obs;
  final state = const ResourceState<ReportData>.idle().obs;

  /// Yang dilihat adalah bulan berjalan: ikut maju saat hari atau bulan
  /// berganti. Bulan lain pilihan pengguna tidak diubah.
  bool _followsCurrent = true;
  DateRange? _previousRange;
  int _requestId = 0;
  Worker? _refreshWorker;

  @override
  void onInit() {
    super.onInit();
    if (Get.isRegistered<DataRefreshService>()) {
      _refreshWorker = ever<int>(
        Get.find<DataRefreshService>().version,
        (_) => _refresh(),
      );
    }
  }

  @override
  void onClose() {
    _refreshWorker?.dispose();
    super.onClose();
  }

  /// Data berubah atau hari berganti selagi laporan terbuka.
  Future<void> _refresh() async {
    if (state.value.status == ResourceStatus.idle) return;
    await (_followsCurrent
        ? loadMonth(_clock(), silent: true)
        : _load(range.value, _previousRange, silent: true));
  }

  static DateTime _firstOfMonth(DateTime value) =>
      DateTime(value.year, value.month);

  /// Rentang satu bulan kalender; bulan berjalan berakhir hari ini.
  static DateRange monthRange(DateTime month, {DateTime? now}) {
    final today = now ?? DateTime.now();
    final start = _firstOfMonth(month);
    final last = DateTime(start.year, start.month + 1, 0);
    final isCurrent = start.year == today.year && start.month == today.month;
    return DateRange(
      start: start,
      end: isCurrent ? DateTime(today.year, today.month, today.day) : last,
    );
  }

  /// Rentang bulan sebelumnya dengan jumlah hari yang sama dengan [current],
  /// supaya bulan berjalan dibandingkan dengan hari yang setara.
  static DateRange previousMonthRange(DateRange current) {
    final start = DateTime(current.start.year, current.start.month - 1);
    final last = DateTime(start.year, start.month + 1, 0);
    final endDay = current.end.day < last.day ? current.end.day : last.day;
    return DateRange(
      start: start,
      end: DateTime(start.year, start.month, endDay),
    );
  }

  Future<void> loadMonth(DateTime selectedMonth, {bool silent = false}) {
    month.value = _firstOfMonth(selectedMonth);
    _followsCurrent = month.value == _firstOfMonth(_clock());
    final selected = monthRange(month.value, now: _clock());
    return _load(selected, previousMonthRange(selected), silent: silent);
  }

  Future<void> reload() =>
      loadMonth(_followsCurrent ? _clock() : month.value);

  /// Membuat .xlsx berisi transaksi bulan yang sedang dilihat lalu membuka
  /// lembar bagikan. Mengembalikan pesan galat, atau null bila berhasil.
  Future<String?> exportMonth() async {
    try {
      final selected = month.value;
      final range = DateRange(
        start: DateTime(selected.year, selected.month),
        end: DateTime(selected.year, selected.month + 1, 0),
      );
      final transactions = await _transactions.getAll(range: range)
        ..sort((a, b) => a.transactionDate.compareTo(b.transactionDate));
      final categories = {
        for (final c in await _categories.getAll(includeArchived: true))
          if (c.id != null) c.id!: c,
      };
      final now = DateTime.now();
      final bytes = const ExcelWorkbookBuilder().build(
        title: 'Laporan @month @year'.trParams({
          'month': AppLanguage.monthLong(selected.month),
          'year': '${selected.year}',
        }),
        range: range,
        exportedAt: now,
        transactions: transactions,
        categories: categories,
        budgets: const [],
      );
      final directory = await getTemporaryDirectory();
      final name =
          'laporan-${selected.year}-${selected.month.toString().padLeft(2, '0')}.xlsx';
      final file = File(path.join(directory.path, name));
      await file.writeAsBytes(bytes, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile(
              file.path,
              mimeType:
                  'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
            ),
          ],
          subject: 'Laporan @month @year'.trParams({
            'month': AppLanguage.monthLong(selected.month),
            'year': '${selected.year}',
          }),
        ),
      );
      return null;
    } catch (_) {
      return 'Gagal mengekspor ke Excel.'.tr;
    }
  }

  /// Memuat rentang pilihan sendiri; tidak ikut bergeser saat hari berganti.
  Future<void> load(DateRange selectedRange, {DateRange? previousRange}) {
    _followsCurrent = false;
    return _load(selectedRange, previousRange);
  }

  Future<void> _load(
    DateRange selectedRange,
    DateRange? previousRange, {
    bool silent = false,
  }) async {
    range.value = selectedRange;
    _previousRange = previousRange;
    final requestId = ++_requestId;
    if (!silent || state.value.status != ResourceStatus.success) {
      state.value = const ResourceState.loading();
    }
    try {
      // Hanya periode terpilih dan pembandingnya yang dibaca dari database.
      final comparison =
          previousRange ?? selectedRange.previousEquivalentPeriod;
      final transactions = await _transactions.getAll(
        range: DateRange(
          start: comparison.start.isBefore(selectedRange.start)
              ? comparison.start
              : selectedRange.start,
          end: comparison.end.isAfter(selectedRange.end)
              ? comparison.end
              : selectedRange.end,
        ),
      );
      final isEmpty = !transactions.any(
        (transaction) => selectedRange.contains(transaction.transactionDate),
      );

      final categories = await _categories.getAll(includeArchived: true);
      final categoriesById = {
        for (final category in categories)
          if (category.id != null) category.id!: category,
      };
      final totals = _calculations.categoryTotals(transactions, selectedRange);
      final expensesByCategory = totals.entries.map((entry) {
        final category = categoriesById[entry.key];
        return ReportCategoryTotal(
          categoryId: entry.key,
          name: category?.displayName ?? 'Kategori diarsipkan'.tr,
          colorValue: category?.colorValue ?? 0xFF64748B,
          amount: entry.value,
          iconKey: category?.iconKey ?? '',
        );
      }).toList()..sort((a, b) => b.amount.compareTo(a.amount));

      final highDay = _calculations.highestSpendingDay(
        transactions,
        selectedRange,
      );
      final highDayAmount = highDay == null
          ? 0
          : _calculations.expenseOnDay(transactions, highDay);
      final merchant = _calculations.topMerchant(transactions, selectedRange);
      final summary = _calculations.summary(transactions, selectedRange);
      final previous = _calculations.summary(transactions, comparison);
      final previousExpense = previous.expense;
      final reportMonth = DateTime(
        selectedRange.start.year,
        selectedRange.start.month,
      );
      const trends = MonthlyTrendService();
      if (requestId != _requestId) return;

      state.value = ResourceState.success(
        ReportData(
          summary: summary,
          expensesByCategory: expensesByCategory,
          expenseChange: previousExpense == 0
              ? (summary.expense == 0 ? 0 : 1)
              : (summary.expense - previousExpense) / previousExpense,
          previousExpense: previousExpense,
          previousIncome: previous.income,
          spendingTrend: trends.build(transactions, reportMonth),
          incomeTrend: trends.build(
            transactions,
            reportMonth,
            type: TransactionType.income,
          ),
          paymentGroups: PaymentBreakdownService.build(
            transactions.where(
              (t) =>
                  t.type == TransactionType.expense &&
                  selectedRange.contains(t.transactionDate),
            ),
          ),
          isEmpty: isEmpty,
          dailyAverage: _calculations.dailyAverage(transactions, selectedRange),
          highestSpendingDay: highDay,
          highestSpendingDayAmount: highDayAmount,
          topMerchant: merchant?.key,
          topMerchantCount: merchant?.value ?? 0,
        ),
      );
    } catch (_) {
      if (requestId == _requestId) {
        state.value = ResourceState.error('Gagal memuat laporan.'.tr);
      }
    }
  }
}
