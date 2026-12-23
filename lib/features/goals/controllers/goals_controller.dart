import 'package:get/get.dart';

import '../../../core/constant/domain_enums.dart';
import '../../../core/state/resource_state.dart';
import '../../../core/utils/date_range.dart';
import '../../transaction/repositories/transaction_repository.dart';
import '../data/goal_repository.dart';
import '../models/goal_entry.dart';
import '../models/savings_goal.dart';

/// Daftar tujuan tabungan, setoran, dan perayaan saat target tercapai.
class GoalsController extends GetxController {
  GoalsController(
    this._repository, {
    TransactionRepository? transactions,
    DateTime Function()? clock,
  }) : _transactions = transactions,
       _clock = clock ?? DateTime.now;

  final GoalRepository _repository;
  final TransactionRepository? _transactions;
  final DateTime Function() _clock;
  final state = const ResourceState<List<SavingsGoal>>.idle().obs;

  /// Riwayat tujuan yang baru dihapus, untuk Urungkan.
  final _removedEntries = <int, List<GoalEntry>>{};

  /// Pemasukan tiap bulan penuh terakhir (paling lama tiga), dari yang
  /// terlama. Bulan sebelum catatan pertama tidak dihitung supaya rata-rata
  /// tidak menyusut.
  final monthlyIncomes = <int>[].obs;

  /// Rencana sisihkan per bulan untuk [goal]; null bila tidak memakai rencana
  /// atau belum ada pemasukan untuk dihitung.
  int? planFor(SavingsGoal goal) {
    final percent = goal.monthlyPercent;
    if (percent == null) return null;
    return monthlyPlan(percent: percent, lastIncomes: monthlyIncomes.toList());
  }

  /// Riwayat setoran satu tujuan, terbaru dulu.
  Future<List<GoalEntry>> entriesOf(SavingsGoal goal) async {
    final id = goal.id;
    if (id == null) return const [];
    try {
      return await _repository.entries(id);
    } catch (_) {
      return const [];
    }
  }

  Future<void> _loadIncomes() async {
    final repository =
        _transactions ??
        (Get.isRegistered<TransactionRepository>()
            ? Get.find<TransactionRepository>()
            : null);
    if (repository == null) {
      monthlyIncomes.clear();
      return;
    }
    try {
      final now = _clock();
      final first = DateTime(now.year, now.month - 3, 1);
      final last = DateTime(now.year, now.month, 0);
      final all = await repository.getAll(
        range: DateRange(start: first, end: last),
      );
      final income = List<int>.filled(3, 0);
      final seen = List<bool>.filled(3, false);
      for (final item in all) {
        final date = item.transactionDate.toLocal();
        final index = (date.year - first.year) * 12 + date.month - first.month;
        if (index < 0 || index > 2) continue;
        seen[index] = true;
        if (item.type == TransactionType.income) income[index] += item.amount;
      }
      final start = seen.indexOf(true);
      monthlyIncomes.assignAll(start < 0 ? const [] : income.sublist(start));
    } catch (_) {
      monthlyIncomes.clear();
    }
  }

  List<SavingsGoal> get goals => state.value.data ?? const <SavingsGoal>[];

  int get totalSaved => goals.fold(0, (sum, g) => sum + g.savedAmount);

  int get totalTarget => goals.fold(0, (sum, g) => sum + g.targetAmount);

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    if (state.value.status != ResourceStatus.success) {
      state.value = const ResourceState.loading();
    }
    try {
      final goals = await _repository.getAll();
      await _loadIncomes();
      state.value = goals.isEmpty
          ? const ResourceState.empty()
          : ResourceState.success(goals);
    } catch (_) {
      state.value = ResourceState.error('Gagal memuat tabungan.'.tr);
    }
  }

  /// Menyimpan tujuan baru atau yang diubah.
  Future<bool> save(SavingsGoal goal) async {
    try {
      final now = _clock();
      final reached = goal.isReached;
      final stamped = goal.copyWith(
        updatedAt: now,
        completedAt: reached ? goal.completedAt ?? now : null,
        clearCompletedAt: !reached,
      );
      if (goal.id == null) {
        await _repository.insert(stamped);
      } else {
        await _repository.update(stamped);
      }
      await load();
      return true;
    } catch (_) {
      state.value = ResourceState.error('Gagal menyimpan tabungan.'.tr);
      return false;
    }
  }

  /// Menambah (positif) atau mengambil (negatif) uang dari tujuan.
  /// Mengembalikan true bila tujuan baru saja mencapai target.
  Future<bool> deposit(SavingsGoal goal, int amount) async {
    final wasReached = goal.completedAt != null;
    try {
      final now = _clock();
      final moved = await _repository.move(goal, amount, at: now);
      final reached = moved.isReached;
      if (reached != (moved.completedAt != null)) {
        await _repository.update(
          moved.copyWith(
            updatedAt: now,
            completedAt: reached ? now : null,
            clearCompletedAt: !reached,
          ),
        );
      }
      await load();
      return !wasReached && reached;
    } catch (_) {
      state.value = ResourceState.error('Gagal menyimpan tabungan.'.tr);
      return false;
    }
  }

  Future<bool> delete(int id) async {
    try {
      final removed = await _repository.remove(id);
      _removedEntries[id] = removed.entries;
      await load();
      return true;
    } catch (_) {
      state.value = ResourceState.error('Gagal menghapus tabungan.'.tr);
      return false;
    }
  }

  /// Mengembalikan tujuan yang baru dihapus (tombol Urungkan).
  Future<bool> restore(SavingsGoal goal) async {
    try {
      final id = goal.id;
      final entries =
          (id == null ? null : _removedEntries.remove(id)) ??
          [
            if (id != null && goal.savedAmount > 0)
              GoalEntry(
                goalId: id,
                amount: goal.savedAmount,
                kind: GoalEntryKind.opening,
                createdAt: goal.createdAt,
              ),
          ];
      if (id == null) {
        await _repository.insert(goal);
      } else {
        await _repository.putBack(goal, entries);
      }
      await load();
      return true;
    } catch (_) {
      state.value = ResourceState.error('Gagal mengembalikan tabungan.'.tr);
      return false;
    }
  }
}
