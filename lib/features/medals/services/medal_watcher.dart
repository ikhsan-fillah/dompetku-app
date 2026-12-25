import 'dart:async';

import 'package:get/get.dart';

import '../../../core/services/appearance_service.dart';
import '../../../core/services/data_refresh_service.dart';
import '../../../core/services/shared_prefs_service.dart';
import '../../../core/widgets/app_toast.dart';
import '../../budget/repositories/budget_repository.dart';
import '../widgets/dune_medal_celebration.dart';
import '../../calendar/data/no_spend_repository.dart';
import '../../category/repositories/category_repository.dart';
import '../../drafts/repositories/draft_repository.dart';
import '../../goals/data/goal_repository.dart';
import '../../goals/models/goal_entry.dart';
import '../../recurring/models/recurring_rule.dart';
import '../../transaction/repositories/transaction_repository.dart';
import '../data/medal_repository.dart';
import '../models/medal.dart';
import '../models/medal_info.dart';
import 'medal_facts_loader.dart';
import 'medal_service.dart';

/// Memeriksa medali setelah data berubah, menyimpan yang baru, dan merayakan
/// satu saja bila ada beberapa sekaligus. Sisanya ditandai baru di halaman
/// Medali.
class MedalWatcher extends GetxService {
  MedalWatcher({
    required this.medals,
    required this.transactions,
    required this.budgets,
    required this.categories,
    required this.goals,
    required this.rules,
    required this.noSpend,
    required this.drafts,
    required this.prefs,
    DateTime Function()? clock,
    this.celebrate,
  }) : _clock = clock ?? DateTime.now;

  final MedalRepository medals;
  final TransactionRepository transactions;
  final BudgetRepository budgets;
  final CategoryRepository categories;
  final GoalRepository goals;
  final Future<List<RecurringRule>> Function() rules;
  final NoSpendRepository noSpend;
  final DraftRepository drafts;
  final SharedPrefsService prefs;
  final DateTime Function() _clock;

  /// Pengganti perayaan bawaan (toast), untuk pengujian.
  final void Function(List<MedalKey> fresh)? celebrate;

  /// Kunci medali yang baru didapat dan belum dilihat.
  final newKeys = <String>{}.obs;

  Worker? _worker;
  bool _running = false;
  bool _again = false;

  @override
  void onInit() {
    super.onInit();
    unawaited(_loadNew());
    if (Get.isRegistered<DataRefreshService>()) {
      _worker = debounce<int>(
        Get.find<DataRefreshService>().version,
        (_) => check(),
        time: const Duration(seconds: 2),
      );
    }
  }

  @override
  void onClose() {
    _worker?.dispose();
    super.onClose();
  }

  Future<void> _loadNew() async {
    newKeys.assignAll(await prefs.getNewMedals());
  }

  /// Dipanggil saat rekap bulan [month] dibuka.
  Future<void> recapOpened(int year, int month) async {
    await prefs.addRecapOpened(
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}',
    );
    await check();
  }

  /// Halaman Medali sudah dilihat: tanda baru dihapus.
  Future<void> markSeen() async {
    if (newKeys.isEmpty) return;
    newKeys.clear();
    await prefs.setNewMedals(const {});
  }

  /// Mengevaluasi semua medali. Pemanggilan yang tumpang tindih digabung jadi
  /// satu putaran ulang.
  Future<List<MedalKey>> check() async {
    if (_running) {
      _again = true;
      return const [];
    }
    _running = true;
    final all = <MedalKey>[];
    try {
      do {
        _again = false;
        all.addAll(await _checkOnce());
      } while (_again);
    } catch (_) {
      // Medali tidak boleh mengganggu pencatatan.
    } finally {
      _running = false;
    }
    return all;
  }

  Future<List<MedalKey>> _checkOnce() async {
    final now = _clock();
    final goalList = await goals.getAll();
    final entries = <int, List<GoalEntry>>{};
    for (final g in goalList) {
      final id = g.id;
      if (id != null) entries[id] = await goals.entries(id);
    }
    final stats = await medals.draftStats();
    final pending = await drafts.getPending();
    final facts = MedalFactsBuilder.build(
      now: now,
      transactions: await transactions.getAll(),
      noSpend: await noSpend.getAll(),
      budgets: await budgets.getAll(includeArchived: true),
      categories: await categories.getAll(includeArchived: true),
      goals: goalList,
      goalEntries: entries,
      rules: await rules(),
      pendingRuleIds: {
        for (final d in pending)
          if (d.recurringRuleId != null) d.recurringRuleId!,
      },
      recapsOpened: await prefs.getRecapsOpened(),
      draftsDismissed: stats.dismissed,
      notificationDraftsConfirmed: stats.confirmedFromNotifications,
    );
    final fresh = await medals.award(MedalService.evaluate(facts), now);
    if (fresh.isEmpty) return fresh;
    newKeys.addAll(fresh.map((k) => k.asset));
    await prefs.setNewMedals(newKeys.toSet());
    _celebrate(fresh);
    return fresh;
  }

  void _celebrate(List<MedalKey> fresh) {
    final handler = celebrate;
    if (handler != null) {
      handler(fresh);
      return;
    }
    final dune =
        Get.isRegistered<AppearanceService>() &&
        Get.find<AppearanceService>().current.isDune;
    // Tema Dune merayakan satu medali dengan lapisan penuh (W19).
    if (dune && DuneMedalCelebration.show(fresh)) return;
    final first = fresh.first;
    final name = (dune ? first.duneName : first.classicName).tr;
    AppToast.show(
      title: 'Medali baru'.tr,
      message: fresh.length == 1
          ? name
          : '@name dan @count lainnya di halaman Medali'.trParams({
              'name': name,
              'count': '${fresh.length - 1}',
            }),
    );
  }
}
