import 'package:get/get.dart';

import '../../../core/services/data_refresh_service.dart';
import '../../category/models/category_model.dart';
import '../../category/repositories/category_repository.dart';
import '../models/budget_model.dart';
import '../repositories/budget_repository.dart';

enum BudgetPeriodPreset { currentMonth, nextMonth }

class BudgetFormController extends GetxController {
  BudgetFormController(this._budgets, this._categories);

  final BudgetRepository _budgets;
  final CategoryRepository _categories;
  final name = ''.obs;
  final note = ''.obs;
  final amountDigits = ''.obs;
  final categoryId = Rxn<int>();
  final startDate = _day(DateTime.now()).obs;
  final endDate = _monthEnd(DateTime.now()).obs;
  final availableCategories = <CategoryModel>[].obs;
  final selectedPreset = Rxn<BudgetPeriodPreset>();
  final saving = false.obs;
  final error = Rxn<String>();
  BudgetModel? _editing;

  /// Batas anggaran kategori yang sama pada bulan sebelum periode ini; null
  /// bila tidak ada. Dipakai tombol "Sama dengan bulan lalu".
  final previousLimit = Rxn<int>();

  /// Ujung penggeser batas. Dinaikkan bila angka yang diketik lebih besar,
  /// tidak diturunkan saat digeser supaya penggeser tidak melompat.
  final limitCeiling = _minCeiling.obs;

  static const _minCeiling = 10000000;
  static const sliderStep = 50000;

  bool get isEditing => _editing != null;
  bool get isOverall => false;
  int? get amount => int.tryParse(amountDigits.value);

  /// Mencari batas kategori yang sama pada bulan kalender sebelum bulan mulai.
  Future<void> refreshPreviousLimit() async {
    final category = categoryId.value;
    final start = startDate.value;
    final from = DateTime(start.year, start.month - 1, 1);
    final to = DateTime(start.year, start.month, 0);
    try {
      final all = await _budgets.getAll(includeArchived: true);
      final matches = [
        for (final budget in all)
          if (budget.id != _editing?.id &&
              budget.categoryId == category &&
              !_day(budget.endDate).isBefore(from) &&
              !_day(budget.startDate).isAfter(to))
            budget,
      ]..sort((a, b) => b.startDate.compareTo(a.startDate));
      previousLimit.value = matches.firstOrNull?.amountLimit;
    } catch (_) {
      previousLimit.value = null;
    }
  }

  /// Mengisi batas dengan angka bulan lalu.
  void usePreviousLimit() {
    final value = previousLimit.value;
    if (value == null) return;
    amountDigits.value = value.toString();
    syncCeiling();
    error.value = null;
  }

  /// Dari penggeser: dibulatkan ke kelipatan [sliderStep].
  void setLimitFromSlider(double value) {
    final rounded = (value / sliderStep).round() * sliderStep;
    amountDigits.value = rounded.clamp(0, limitCeiling.value).toString();
    error.value = null;
  }

  /// Menaikkan ujung penggeser bila angka yang diketik melewatinya.
  void syncCeiling() {
    final value = amount ?? 0;
    if (value <= limitCeiling.value) return;
    limitCeiling.value = ((value * 2) / _minCeiling).ceil() * _minCeiling;
  }

  static DateTime _day(DateTime value) {
    final local = value.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  static DateTime _monthEnd(DateTime value) =>
      DateTime(value.year, value.month + 1, 0);

  Future<void> _loadCategories() async {
    try {
      final all = await _categories.getAll();
      availableCategories.assignAll(
        all.where(
          (item) =>
              !item.isArchived &&
              item.type.name == 'expense' &&
              item.id != null,
        ),
      );
    } catch (_) {
      error.value = 'Gagal memuat kategori.'.tr;
    }
  }

  /// Memuat ulang kategori dan memilih yang pertama bila pilihan saat ini
  /// kosong atau sudah tidak ada. Dipanggil saat lembar input pindah ke tab
  /// Anggaran tanpa lewat [startNew] (mis. dibuka dari tab Pengeluaran).
  Future<void> ensureCategories() async {
    await _loadCategories();
    final ids = availableCategories.map((c) => c.id).toSet();
    if (!ids.contains(categoryId.value)) {
      categoryId.value = availableCategories.firstOrNull?.id;
    }
  }

  Future<void> startNew({DateTime? now}) async {
    final today = _day(now ?? DateTime.now());
    _editing = null;
    name.value = '';
    note.value = '';
    amountDigits.value = '';
    categoryId.value = null;
    startDate.value = DateTime(today.year, today.month, 1);
    endDate.value = _monthEnd(today);
    error.value = null;
    saving.value = false;
    selectedPreset.value = BudgetPeriodPreset.currentMonth;
    limitCeiling.value = _minCeiling;
    previousLimit.value = null;
    await _loadCategories();
    if (availableCategories.isNotEmpty) {
      categoryId.value = availableCategories.first.id;
    }
    await refreshPreviousLimit();
  }

  Future<void> startEdit(BudgetModel budget) async {
    _editing = budget;
    name.value = budget.name;
    note.value = budget.note ?? '';
    amountDigits.value = budget.amountLimit.toString();
    categoryId.value = budget.categoryId;
    startDate.value = _day(budget.startDate);
    endDate.value = _day(budget.endDate);
    error.value = null;
    saving.value = false;
    selectedPreset.value = null;
    limitCeiling.value = _minCeiling;
    syncCeiling();
    previousLimit.value = null;
    await _loadCategories();
    await refreshPreviousLimit();
  }

  void setDates({DateTime? start, DateTime? end}) {
    if (start != null) startDate.value = _day(start);
    if (end != null) endDate.value = _day(end);
    error.value = null;
    refreshPreviousLimit();
  }

  void setCategory(int? value) {
    categoryId.value = value;
    error.value = null;
    refreshPreviousLimit();
  }

  @Deprecated('Anggaran keseluruhan tidak lagi didukung.')
  void setOverall(bool value) {
    if (!value) return;
    categoryId.value = null;
    error.value = null;
  }

  void setPreset(BudgetPeriodPreset preset, {DateTime? now}) {
    selectedPreset.value = preset;
    final today = _day(now ?? DateTime.now());
    switch (preset) {
      case BudgetPeriodPreset.currentMonth:
        startDate.value = DateTime(today.year, today.month, 1);
        endDate.value = _monthEnd(today);
      case BudgetPeriodPreset.nextMonth:
        final nextMonth = DateTime(today.year, today.month + 1, 1);
        startDate.value = nextMonth;
        endDate.value = _monthEnd(nextMonth);
    }
    error.value = null;
    refreshPreviousLimit();
  }

  String? _validate() {
    if (amount == null || amount! <= 0) {
      return 'Batas anggaran harus lebih dari nol.'.tr;
    }
    if (categoryId.value == null ||
        !availableCategories.any(
          (category) => category.id == categoryId.value,
        )) {
      return 'Pilih kategori pengeluaran aktif.'.tr;
    }
    if (startDate.value.isAfter(endDate.value)) {
      return 'Tanggal selesai tidak boleh sebelum tanggal mulai.'.tr;
    }
    return null;
  }

  Future<bool> _hasOverlappingBudget() async {
    final budgets = await _budgets.getAll();
    return budgets.any((budget) {
      if (budget.id == _editing?.id ||
          budget.isArchived ||
          budget.categoryId != categoryId.value) {
        return false;
      }
      return !budget.endDate.isBefore(startDate.value) &&
          !budget.startDate.isAfter(endDate.value);
    });
  }

  Future<bool> save() async {
    final problem = _validate();
    if (problem != null) {
      error.value = problem;
      return false;
    }
    saving.value = true;
    try {
      if (await _hasOverlappingBudget()) {
        error.value =
            'Sudah ada anggaran aktif untuk kategori ini pada periode yang tumpang tindih. Edit anggaran sebelumnya atau pilih periode lain.'
                .tr;
        return false;
      }
      final now = DateTime.now();
      final categoryName = availableCategories
          .firstWhere((category) => category.id == categoryId.value)
          .displayName;
      final budget = BudgetModel(
        id: _editing?.id,
        name: name.value.trim().isEmpty
            ? 'Anggaran @name'.trParams({'name': categoryName})
            : name.value.trim(),
        amountLimit: amount!,
        categoryId: categoryId.value,
        note: note.value.trim().isEmpty ? null : note.value.trim(),
        startDate: startDate.value,
        endDate: endDate.value,
        isArchived: _editing?.isArchived ?? false,
        createdAt: _editing?.createdAt ?? now,
        updatedAt: now,
      );
      if (_editing == null) {
        await _budgets.insert(budget);
      } else {
        await _budgets.update(budget);
      }
      if (Get.isRegistered<DataRefreshService>()) {
        Get.find<DataRefreshService>().bump();
      }
      return true;
    } catch (_) {
      error.value = 'Gagal menyimpan anggaran.'.tr;
      return false;
    } finally {
      saving.value = false;
    }
  }
}
