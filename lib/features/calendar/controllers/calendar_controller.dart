import 'package:get/get.dart';

import '../../../core/services/data_refresh_service.dart';
import '../../../core/state/resource_state.dart';
import '../../transaction/repositories/transaction_repository.dart';
import '../data/no_spend_repository.dart';
import '../services/spending_calendar_service.dart';

/// Kalender pengeluaran: satu bulan, hari yang dipilih, runtun, dan tambal
/// hari kosong sebagai "tidak belanja".
class CalendarController extends GetxController {
  CalendarController(
    this._transactions,
    this._noSpend, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final TransactionRepository _transactions;
  final NoSpendRepository _noSpend;
  final DateTime Function() _clock;

  final state = const ResourceState<List<CalendarDay>>.idle().obs;

  /// Tanggal pertama bulan yang ditampilkan.
  late final month = Rx<DateTime>(_firstOfMonth(_clock()));

  /// Yang tampil bulan berjalan: ikut pindah saat bulannya berganti.
  bool _followsCurrent = true;

  /// Hari yang dipilih untuk rincian; null bila belum ada.
  final selected = Rxn<DateTime>();

  /// Hari tercatat berurutan sampai hari ini.
  final streak = 0.obs;

  /// Gagal menyimpan tambalan, ditampilkan sebagai pesan singkat.
  final actionError = RxnString();

  Worker? _refreshWatcher;

  @override
  void onInit() {
    super.onInit();
    if (Get.isRegistered<DataRefreshService>()) {
      _refreshWatcher = ever(
        Get.find<DataRefreshService>().version,
        (_) => load(),
      );
    }
    load();
  }

  @override
  void onClose() {
    _refreshWatcher?.dispose();
    super.onClose();
  }

  static DateTime _firstOfMonth(DateTime value) =>
      DateTime(value.year, value.month);

  DateTime get today {
    final now = _clock();
    return DateTime(now.year, now.month, now.day);
  }

  /// Bulan berjalan tidak bisa dilewati ke depan.
  bool get canGoNext => month.value.isBefore(_firstOfMonth(today));

  Future<void> load() async {
    if (_followsCurrent) month.value = _firstOfMonth(today);
    state.value = const ResourceState.loading();
    try {
      final all = await _transactions.getAll();
      final patched = await _noSpend.getAll();
      final first = await _transactions.firstTransactionDate();
      final now = _clock();
      final days = SpendingCalendarService.month(
        month: month.value,
        transactions: all,
        noSpend: patched,
        now: now,
        firstRecord: first,
      );
      streak.value = SpendingCalendarService.streak(
        recorded: SpendingCalendarService.recordedDays(all, patched),
        now: now,
      );
      _keepSelection(days);
      state.value = ResourceState.success(days);
    } catch (_) {
      state.value = ResourceState.error('Gagal memuat kalender.'.tr);
    }
  }

  void _keepSelection(List<CalendarDay> days) {
    final current = selected.value;
    final stillHere =
        current != null &&
        current.year == month.value.year &&
        current.month == month.value.month;
    if (stillHere) return;
    final t = today;
    final inThisMonth =
        t.year == month.value.year && t.month == month.value.month;
    selected.value = inThisMonth ? t : days.last.date;
  }

  Future<void> previousMonth() async {
    month.value = DateTime(month.value.year, month.value.month - 1);
    _followsCurrent = false;
    selected.value = null;
    await load();
  }

  Future<void> nextMonth() async {
    if (!canGoNext) return;
    month.value = DateTime(month.value.year, month.value.month + 1);
    _followsCurrent = month.value == _firstOfMonth(today);
    selected.value = null;
    await load();
  }

  void select(DateTime day) =>
      selected.value = DateTime(day.year, day.month, day.day);

  CalendarDay? get selectedDay {
    final days = state.value.data;
    final pick = selected.value;
    if (days == null || pick == null) return null;
    for (final d in days) {
      if (d.date == pick) return d;
    }
    return null;
  }

  /// Menambal [day] sebagai "tidak belanja". Hanya hari yang boleh ditambal.
  Future<bool> patch(CalendarDay day) async {
    if (!day.canPatch) return false;
    return _run(() => _noSpend.add(day.date, at: _clock()));
  }

  /// Mengurungkan tambalan [day].
  Future<bool> unpatch(CalendarDay day) async {
    if (!day.noSpend) return false;
    return _run(() => _noSpend.remove(day.date));
  }

  Future<bool> _run(Future<void> Function() action) async {
    actionError.value = null;
    try {
      await action();
    } catch (_) {
      actionError.value = 'Gagal menyimpan perubahan.'.tr;
      return false;
    }
    await load();
    return true;
  }
}
