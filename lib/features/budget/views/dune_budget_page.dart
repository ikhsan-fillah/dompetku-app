import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/state/resource_state.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/i18n/app_language.dart';
import '../../../core/utils/budget_status.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_filter_button.dart';
import '../../../core/widgets/dune/dune_frames.dart';
import '../../../core/widgets/dune/dune_list.dart';
import '../../../core/widgets/dune/dune_page.dart';
import '../../../core/widgets/dune/dune_scene.dart';
import '../../../core/widgets/dune/dune_surface.dart';
import '../../../core/widgets/swipe_actions.dart';
import '../../shell/controllers/main_shell_controller.dart';
import '../../transaction/widgets/transaction_form_sheet.dart';
import '../controllers/budget_controller.dart';
import '../models/budget_view_model.dart';
import '../widgets/budget_sort_filter.dart';

/// Tab Anggaran bertema Dune: jam pasir untuk sisa batas bulan ini, jatah
/// sehari, dan daftar anggaran per kategori. Data dan aksi sama dengan tampilan
/// klasik (`BudgetPage`); yang berbeda hanya tata letak dan gayanya.
class DuneBudgetPage extends StatelessWidget {
  const DuneBudgetPage({super.key});

  BudgetController get _controller => Get.find<BudgetController>();

  /// Anggaran yang terlampaui membuka Tanda cacing; ubah lewat geser.
  void _openWorm(BudgetViewModel item) =>
      Get.toNamed(AppRoutes.wormAlert, arguments: {'budgetId': item.budget.id});

  Future<void> _openForm(BuildContext context, [BudgetViewModel? item]) async {
    await showTransactionSheet(
      context,
      editBudget: item?.budget,
      initialMode: FinancialInputMode.budget,
    );
    await _controller.load(silent: true);
  }

  Future<void> _delete(BudgetViewModel item) async {
    final id = item.budget.id;
    if (id == null) return;
    final ok = await _controller.delete(id);
    if (!ok) return;
    AppToast.show(
      title: 'Anggaran dihapus'.tr,
      message: item.budget.name,
      kind: ToastKind.undo,
      actionLabel: 'Urungkan'.tr,
      onAction: () => _controller.restoreDeleted(item.budget),
      duration: const Duration(seconds: 4),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: 0,
            left: 0,
            width: MediaQuery.sizeOf(context).width,
            height: MediaQuery.sizeOf(context).height,
            child: const DuneBackdrop(scene: DuneScene.anggaran),
          ),
          SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 4, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            'Anggaran'.tr,
                            style: DuneText.title(context, size: 28),
                          ),
                        ),
                      ),
                      Obx(
                        () => DuneFilterButton(
                          activeCount: _controller.categoryFilter.isEmpty
                              ? 0
                              : 1,
                          onTap: () =>
                              openBudgetSortFilter(context, _controller),
                        ),
                      ),
                      DuneIconButton(
                        icon: DuneIcons.cadangan,
                        label: 'Anggaran terarsip'.tr,
                        onPressed: () => Get.toNamed(AppRoutes.budgetArchive),
                      ),
                    ],
                  ),
                ),
                Expanded(child: Obx(() => _body(context))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context) {
    final state = _controller.state.value;
    switch (state.status) {
      case ResourceStatus.idle:
      case ResourceStatus.loading:
        return const Center(child: CircularProgressIndicator());
      case ResourceStatus.empty:
        return Center(
          child: DuneMessage(
            icon: DuneIcons.anggaran,
            title: 'Belum ada anggaran'.tr,
            message:
                'Atur batas pengeluaran bulanan agar keuangan lebih terkendali.'
                    .tr,
            action: DuneButton(
              label: 'Buat anggaran'.tr,
              icon: DuneIcons.tambah,
              onPressed: () => _openForm(context),
            ),
          ),
        );
      case ResourceStatus.error:
        return Center(
          child: DuneMessage(
            icon: DuneIcons.peringatan,
            title: state.message ?? 'Gagal memuat anggaran.'.tr,
            action: DuneButton(
              label: 'Coba lagi'.tr,
              onPressed: () => _controller.load(),
            ),
          ),
        );
      case ResourceStatus.success:
        final items = _controller.visibleItems;
        final totals = _totals(items);
        return RefreshIndicator(
          onRefresh: _controller.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 130),
            children: [
              _Hero(
                limit: totals.limit,
                used: totals.used,
                perDay: _controller.allowance.value?.perDay,
              ),
              _Warning(
                limit: totals.limit,
                used: totals.used,
                onReset: () => _openForm(
                  context,
                  items.where((item) => item.isOverall).firstOrNull,
                ),
                onSeeTransactions: () {
                  if (Get.isRegistered<MainShellController>()) {
                    Get.find<MainShellController>().select(1);
                  }
                },
              ),
              const SizedBox(height: 14),
              DuneSectionTitle('Per kategori'.tr),
              const SizedBox(height: 8),
              DunePanel(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    for (var i = 0; i < items.length; i++)
                      SwipeActions(
                        key: ValueKey('budget-${items[i].budget.id}'),
                        groupTag: 'budgets',
                        radius: 8,
                        onEdit: () => _openForm(context, items[i]),
                        onDelete: () => _delete(items[i]),
                        child: _Row(
                          item: items[i],
                          first: i == 0,
                          categoryName: items[i].isOverall
                              ? 'Total'.tr
                              : _controller.categoryNames[items[i]
                                    .budget
                                    .categoryId],
                          onTap: () => items[i].remaining < 0
                              ? _openWorm(items[i])
                              : _openForm(context, items[i]),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
    }
  }
}

({int limit, int used}) _totals(List<BudgetViewModel> items) {
  final scoped = items.where((item) => !item.isOverall).toList();
  final basis = scoped.isEmpty ? items : scoped;
  return (
    limit: basis.fold<int>(0, (sum, item) => sum + item.budget.amountLimit),
    used: basis.fold<int>(0, (sum, item) => sum + item.used),
  );
}

/// Jam pasir dan angka sisa batas bulan ini, dengan jatah sehari di bawahnya.
class _Hero extends StatelessWidget {
  const _Hero({required this.limit, required this.used, required this.perDay});

  final int limit;
  final int used;

  /// Null bila tidak ada anggaran yang sedang berjalan.
  final int? perDay;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final remaining = limit - used;
    final over = remaining < 0;
    final left = limit <= 0 ? 0.0 : (remaining / limit).clamp(0.0, 1.0);
    return DunePanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              DuneFrames.hourglass(
                value: left,
                width: 96,
                semanticLabel: 'Sisa anggaran @percent persen'.trParams({
                  'percent': (left * 100).round().toString(),
                }),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Batas @month'.trParams({
                        'month': AppLanguage.monthLong(DateTime.now().month),
                      }),
                      style: DuneText.body(
                        context,
                        size: 12.5,
                        color: tokens.textMuted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        over ? formatIdr(-remaining) : formatIdr(remaining),
                        style: DuneText.amount(
                          context,
                          size: 30,
                          color: over ? tokens.danger : null,
                        ),
                      ),
                    ),
                    Text(
                      over ? 'Melebihi batas'.tr : 'Sisa batas'.tr,
                      style: DuneText.tale(context, size: 15),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '@used dari @limit'.trParams({
                        'used': formatIdr(used),
                        'limit': formatIdr(limit),
                      }),
                      style: DuneText.body(
                        context,
                        size: 12,
                        color: tokens.textSoft,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (perDay != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.only(top: 12),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: tokens.hairline)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Jatah sehari'.tr,
                      style: DuneText.body(
                        context,
                        size: 13,
                        color: tokens.textSoft,
                      ),
                    ),
                  ),
                  Text(
                    formatIdr(perDay!),
                    style: DuneText.amount(context, size: 16),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Peringatan saat total anggaran mendekati atau melewati batas. Merah hanya
/// untuk yang sudah lewat; di sana ada tindakan lanjut.
class _Warning extends StatelessWidget {
  const _Warning({
    required this.limit,
    required this.used,
    required this.onReset,
    required this.onSeeTransactions,
  });

  final int limit;
  final int used;
  final VoidCallback onReset;
  final VoidCallback onSeeTransactions;

  @override
  Widget build(BuildContext context) {
    final level = BudgetStatus.levelFor(
      BudgetStatus.percentUsed(used: used, limit: limit),
    );
    if (level == BudgetLevel.safe) return const SizedBox.shrink();
    final tokens = DuneTokens.of(context);
    final exceeded = level == BudgetLevel.exceeded;
    final (title, subtitle) = switch (level) {
      BudgetLevel.warning => (
        'Sudah 75% terpakai'.tr,
        'Masih ada waktu untuk mengatur ritme'.tr,
      ),
      BudgetLevel.critical => (
        'Hampir habis (90%)'.tr,
        'Kurangi pengeluaran non-esensial'.tr,
      ),
      _ => ('Batas terlewati'.tr, 'Pengeluaran melewati batas bulan ini'.tr),
    };
    final color = exceeded ? tokens.danger : tokens.accent;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: DunePanel(
        selected: exceeded,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  exceeded ? DuneIcons.cacing : DuneIcons.peringatan,
                  size: 24,
                  color: color,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: DuneText.body(
                          context,
                          weight: FontWeight.w700,
                          color: color,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: DuneText.body(
                          context,
                          size: 12.5,
                          color: tokens.textSoft,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (exceeded) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  DuneButton(
                    label: 'Atur ulang anggaran'.tr,
                    onPressed: onReset,
                  ),
                  DuneButton(
                    label: 'Lihat transaksi'.tr,
                    kind: DuneButtonKind.ghost,
                    onPressed: onSeeTransactions,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String _date(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}';

/// Baris anggaran: judul dan persen, keterangan, batang pemakaian.
class _Row extends StatelessWidget {
  const _Row({
    required this.item,
    required this.first,
    required this.categoryName,
    required this.onTap,
  });

  final BudgetViewModel item;
  final bool first;
  final String? categoryName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final labels = item.labelsFor(categoryName);
    final exceeded = item.level == BudgetLevel.exceeded;
    final status = switch (item.level) {
      BudgetLevel.safe => 'Sisa @amount'.trParams({
        'amount': formatIdr(item.remaining),
      }),
      BudgetLevel.warning => 'Mendekati batas • Sisa @amount'.trParams({
        'amount': formatIdr(item.remaining),
      }),
      BudgetLevel.critical => 'Hampir habis • Sisa @amount'.trParams({
        'amount': formatIdr(item.remaining),
      }),
      BudgetLevel.exceeded => 'Melebihi batas @amount'.trParams({
        'amount': formatIdr(-item.remaining),
      }),
    };
    final subtitle = [
      if (labels.category != null) labels.category!,
      '${_date(item.budget.startDate)} – ${_date(item.budget.endDate)}',
    ].join(' · ');
    final note = item.budget.note?.trim();
    return DecoratedBox(
      decoration: BoxDecoration(
        border: first ? null : Border(top: BorderSide(color: tokens.hairline)),
      ),
      child: MergeSemantics(
        child: Semantics(
          button: true,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            labels.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: DuneText.body(
                              context,
                              weight: FontWeight.w700,
                              height: 1.3,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${item.percent.toStringAsFixed(0)}%',
                          style: DuneText.amount(
                            context,
                            size: 14,
                            color: exceeded ? tokens.danger : null,
                          ),
                        ),
                      ],
                    ),
                    if (subtitle.isNotEmpty)
                      Text(
                        subtitle,
                        style: DuneText.body(
                          context,
                          size: 12,
                          color: tokens.textMuted,
                        ),
                      ),
                    const SizedBox(height: 8),
                    DuneMeter(value: item.percent / 100, height: 8),
                    const SizedBox(height: 6),
                    Text(
                      status,
                      style: DuneText.body(
                        context,
                        size: 12.5,
                        color: exceeded ? tokens.danger : tokens.textSoft,
                      ),
                    ),
                    if (note != null && note.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          note,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: DuneText.body(
                            context,
                            size: 12,
                            color: tokens.textMuted,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
