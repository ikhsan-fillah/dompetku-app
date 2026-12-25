import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:dompetku_app/core/widgets/dune/dune_refresh.dart';
import 'package:get/get.dart';

import '../../../core/state/resource_state.dart';
import '../../../core/theme/dune/dune_category.dart';
import '../../../core/theme/dune/dune_assets.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/motion/dune_spring.dart';
import '../../../core/utils/budget_status.dart';
import '../../../core/utils/date_label.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_filter_button.dart';
import '../../../core/widgets/dune/dune_hourglass.dart';
import '../../../core/widgets/dune/dune_list.dart';
import '../../../core/widgets/dune/dune_page.dart';
import '../../../core/widgets/dune/dune_scene.dart';
import '../../../core/widgets/dune/dune_surface.dart';
import '../../../core/widgets/dune/dune_swipe_row.dart';
import '../../../core/widgets/motion.dart';
import '../../shell/controllers/main_shell_controller.dart';
import '../../transaction/widgets/transaction_form_sheet.dart';
import '../controllers/budget_controller.dart';
import '../models/budget_view_model.dart';
import '../widgets/budget_sort_filter.dart';

/// Tab Anggaran bertema Dune, menurut prototipe (layar 390 × 844): jam pasir
/// 196 × 334 di kanan atas dengan gundukan pasir di kakinya, sisa batas di kiri,
/// lalu daftar per kategori yang bergulir di bawahnya. Data dan aksi sama
/// dengan tampilan klasik (`BudgetPage`); yang berbeda hanya tata letak dan
/// gayanya.
class DuneBudgetPage extends StatelessWidget {
  const DuneBudgetPage({super.key});

  BudgetController get _controller => Get.find<BudgetController>();

  /// Di bawah tinggi ini kepalanya ikut bergulir supaya daftar punya ruang.
  static const _compactBelow = 700.0;

  /// Tempat daftar dimulai (judul "Per kategori" ada di sini), dari atas.
  static const _listTop = 412.5;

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

  Future<bool> _delete(BudgetViewModel item) async {
    final id = item.budget.id;
    if (id == null) return false;
    final ok = await _controller.delete(id);
    if (!ok) return false;
    AppToast.show(
      title: 'Anggaran dihapus'.tr,
      message: item.budget.name,
      kind: ToastKind.undo,
      actionLabel: 'Urungkan'.tr,
      onAction: () => _controller.restoreDeleted(item.budget),
      duration: const Duration(seconds: 4),
    );
    return true;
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
          Obx(() => _body(context)),
        ],
      ),
    );
  }

  /// Keadaan selain data: judul di atas, pesan di tengah.
  Widget _plain(BuildContext context, Widget child) => SafeArea(
    bottom: false,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
          child: Semantics(
            header: true,
            child: Text(
              'Anggaran'.tr,
              style: DuneText.body(
                context,
                size: 17,
                weight: FontWeight.w700,
                color: DuneTokens.of(context).text,
              ),
            ),
          ),
        ),
        Expanded(child: child),
      ],
    ),
  );

  /// Belum ada anggaran (L62): jam pasir penuh di tengah, lalu ajakan membuat.
  Widget _empty(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final mq = MediaQuery.of(context);
    final inset = math.max(0.0, mq.viewPadding.top - 44);
    final width = mq.size.width;
    return Stack(
      children: [
        _plain(context, const SizedBox.shrink()),
        Positioned(
          top: 92 + inset,
          left: (width - 206) / 2,
          width: 206,
          height: 352,
          child: ExcludeSemantics(
            child: Image.asset(
              DuneArt.hourglass(1),
              key: const ValueKey('empty-hourglass'),
              fit: BoxFit.contain,
              gaplessPlayback: true,
            ),
          ),
        ),
        Positioned(
          top: 462 + inset,
          left: 32,
          right: 32,
          child: Column(
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Belum ada anggaran'.tr,
                  textAlign: TextAlign.center,
                  style: DuneText.body(
                    context,
                    size: 26,
                    weight: FontWeight.w700,
                    color: tokens.text,
                    height: 1.2,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Text(
                  'Atur batas pengeluaran bulanan agar keuangan lebih terkendali.'
                      .tr,
                  textAlign: TextAlign.center,
                  style: DuneText.body(
                    context,
                    size: 15,
                    weight: FontWeight.w400,
                    color: tokens.isDay
                        ? const Color(0xFF432E1E)
                        : const Color(0xFFD9C2A2),
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: 190,
                child: DuneButton(
                  label: 'Buat anggaran'.tr,
                  icon: DuneIcons.tambah,
                  onPressed: () => _openForm(context),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _body(BuildContext context) {
    final state = _controller.state.value;
    switch (state.status) {
      case ResourceStatus.idle:
      case ResourceStatus.loading:
        return _plain(
          context,
          const ListSkeleton(),
        );
      case ResourceStatus.empty:
        return _empty(context);
      case ResourceStatus.error:
        return _plain(
          context,
          Center(
            child: DuneMessage(
              icon: DuneIcons.peringatan,
              title: state.message ?? 'Gagal memuat anggaran.'.tr,
              action: DuneButton(
                label: 'Coba lagi'.tr,
                onPressed: () => _controller.load(),
              ),
            ),
          ),
        );
      case ResourceStatus.success:
        return _content(context);
    }
  }

  Widget _content(BuildContext context) {
    final items = _controller.visibleItems;
    final totals = _totals(items);
    final mq = MediaQuery.of(context);
    // Prototipe menaruh jam di bawah bilah status setinggi 44.
    final inset = math.max(0.0, mq.viewPadding.top - 44);
    final compact = mq.size.height < _compactBelow;
    final header = SizedBox(
      height: _listTop + inset,
      child: _Header(
        inset: inset,
        limit: totals.limit,
        used: totals.used,
        until: _until(items),
        perDay: _controller.allowance.value?.perDay,
      ),
    );
    final rows = _rows(context, items, totals);
    if (compact) {
      return DuneRefresh(
        onRefresh: _controller.load,
        child: ListView(
          physics: DuneRefresh.physics,
          padding: const EdgeInsets.only(bottom: 130),
          children: [header, ...rows],
        ),
      );
    }
    return Stack(
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: _listTop + inset,
          bottom: 0,
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (rect) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x00000000), Color(0xFF000000)],
              stops: [0, 0.03],
            ).createShader(rect),
            child: DuneRefresh(
              onRefresh: _controller.load,
              child: ListView(
                physics: DuneRefresh.physics,
                padding: const EdgeInsets.only(bottom: 130),
                children: rows,
              ),
            ),
          ),
        ),
        Positioned(left: 0, right: 0, top: 0, child: header),
      ],
    );
  }

  List<Widget> _rows(
    BuildContext context,
    List<BudgetViewModel> items,
    ({int limit, int used}) totals,
  ) {
    return [
      _HeadingRow(
        activeFilters: _controller.categoryFilter.isEmpty ? 0 : 1,
        onFilter: () => openBudgetSortFilter(context, _controller),
        onArchive: () => Get.toNamed(AppRoutes.budgetArchive),
        onAdd: () => _openForm(context),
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
      if (items.isEmpty && _controller.categoryFilter.isNotEmpty)
        DuneMessage(
          icon: DuneIcons.filter,
          title: 'Tidak ada anggaran yang cocok'.tr,
          action: DuneButton(
            label: 'Atur ulang filter'.tr,
            onPressed: () =>
                _controller.applySortFilter(_controller.sort.value, <int>{}),
          ),
        ),
      for (var i = 0; i < items.length; i++)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: DuneSwipeRow(
            key: ValueKey('budget-${items[i].budget.id}'),
            height: null,
            confirmTitle: 'Hapus @name?'.trParams({
              'name': items[i].budget.name,
            }),
            onEdit: () => _openForm(context, items[i]),
            onDelete: () => _delete(items[i]),
            child: _Row(
              item: items[i],
              first: i == 0,
              categoryName: items[i].isOverall
                  ? 'Total'.tr
                  : items[i].budget.categoryId == null
                  ? null
                  : _controller.categoryNames[items[i].budget.categoryId!],
              style: items[i].budget.categoryId == null
                  ? null
                  : _controller.categoryStyles[items[i].budget.categoryId!],
              onWorm: () => _openWorm(items[i]),
              onEdit: () => _openForm(context, items[i]),
            ),
          ),
        ),
    ];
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

/// Akhir masa anggaran yang dihitung ("Sisa sampai 31 Des"): yang paling akhir.
DateTime? _until(List<BudgetViewModel> items) {
  final scoped = items.where((item) => !item.isOverall).toList();
  final basis = scoped.isEmpty ? items : scoped;
  DateTime? end;
  for (final item in basis) {
    if (end == null || item.budget.endDate.isAfter(end)) {
      end = item.budget.endDate;
    }
  }
  return end;
}

String _rp(int value) => 'Rp ${formatCompactIdr(value)}';

/// Bagian atas: judul, sisa batas, jam pasir, dan gundukan pasir. Letaknya
/// mengikuti prototipe (390 × 844); jam pasir menempel di tepi kanan.
class _Header extends StatelessWidget {
  const _Header({
    required this.inset,
    required this.limit,
    required this.used,
    required this.until,
    required this.perDay,
  });

  final double inset;
  final int limit;
  final int used;
  final DateTime? until;

  /// Null bila tidak ada anggaran yang sedang berjalan.
  final int? perDay;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final remaining = limit - used;
    final over = remaining < 0;
    final left = limit <= 0 ? 0.0 : (remaining / limit).clamp(0.0, 1.0);
    final percent = limit <= 0 ? 0 : (used * 100 / limit).round();
    final end = until;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          right: 0,
          top: 62 + inset,
          child: DuneHourglass(
            value: left,
            semanticLabel: 'Sisa anggaran @percent persen'.trParams({
              'percent': (left * 100).round().toString(),
            }),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 326 + inset,
          child: DuneSandMound(day: tokens.isDay),
        ),
        Positioned(
          left: 20,
          top: 54 + inset,
          child: Semantics(
            header: true,
            child: Text(
              'Anggaran'.tr,
              style: DuneText.body(
                context,
                size: 17,
                weight: FontWeight.w700,
                color: tokens.text,
              ),
            ),
          ),
        ),
        Positioned(
          left: 20,
          top: 158 + inset,
          width: 330,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 20,
                child: Text(
                  over
                      ? 'Melebihi batas'.tr
                      : end == null
                      ? 'Sisa batas'.tr
                      : 'Sisa sampai @date'.trParams({
                          'date': DateLabel.shortDay(end),
                        }),
                  style: DuneText.body(
                    context,
                    size: 13,
                    weight: FontWeight.w500,
                    color: tokens.textSoft,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              SizedBox(
                height: 50,
                width: 200,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: RollingText(
                    _rp(over ? -remaining : remaining),
                    style: DuneText.amount(
                      context,
                      size: 42,
                      color: over ? tokens.danger : null,
                    ).copyWith(fontWeight: FontWeight.w600, height: 1.2),
                  ),
                ),
              ),
              const SizedBox(height: 7),
              SizedBox(
                width: 176,
                height: 42,
                child: Text(
                  '@percent% dari @limit sudah terpakai'.trParams({
                    'percent': '$percent',
                    'limit': formatIdr(limit),
                  }),
                  style: DuneText.body(
                    context,
                    size: 13,
                    weight: FontWeight.w400,
                    color: tokens.textSoft,
                    height: 1.5,
                  ),
                ),
              ),
              if (perDay != null) ...[
                const SizedBox(height: 16),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: tokens.isDay
                        ? const Color(0x6BEAD7B9)
                        : const Color(0x6B140A05),
                    borderRadius: BorderRadius.circular(19),
                    border: Border.all(
                      color: tokens.text.withValues(alpha: 0.08),
                    ),
                  ),
                  child: SizedBox(
                    height: 38,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Center(
                        widthFactor: 1,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Jatah @amount sehari'.trParams({
                              'amount': _rp(perDay!),
                            }),
                            style: DuneText.body(
                              context,
                              size: 13,
                              weight: FontWeight.w600,
                              color: tokens.text,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// "Per kategori" di kiri; saring, arsip, dan Tambah di kanan.
class _HeadingRow extends StatelessWidget {
  const _HeadingRow({
    required this.activeFilters,
    required this.onFilter,
    required this.onArchive,
    required this.onAdd,
  });

  final int activeFilters;
  final VoidCallback onFilter;
  final VoidCallback onArchive;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 20, right: 12),
      child: SizedBox(
        height: 48,
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  'Per kategori'.tr,
                  style: DuneText.body(
                    context,
                    size: 16,
                    weight: FontWeight.w700,
                    color: tokens.text,
                  ),
                ),
              ),
            ),
            DuneFilterButton(activeCount: activeFilters, onTap: onFilter),
            Semantics(
              button: true,
              label: 'Anggaran terarsip'.tr,
              excludeSemantics: true,
              child: Tooltip(
                message: 'Anggaran terarsip'.tr,
                child: InkResponse(
                  key: const ValueKey('budget-archive'),
                  onTap: onArchive,
                  radius: 28,
                  child: SizedBox.square(
                    dimension: 48,
                    child: Icon(
                      DuneIcons.cadangan,
                      size: 24,
                      color: tokens.text,
                    ),
                  ),
                ),
              ),
            ),
            Semantics(
              button: true,
              child: Material(
                type: MaterialType.transparency,
                child: InkResponse(
                  key: const ValueKey('budget-add'),
                  onTap: onAdd,
                  radius: 32,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
                    child: Text(
                      'Tambah'.tr,
                      style: DuneText.body(
                        context,
                        size: 14,
                        weight: FontWeight.w600,
                        color: tokens.accent,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Peringatan saat total anggaran sudah melewati batas; di sini ada tindakan
/// lanjutnya. Sebelum itu sisa dan persennya sudah terbaca di atas.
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
    if (level != BudgetLevel.exceeded) return const SizedBox.shrink();
    final tokens = DuneTokens.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
      child: DunePanel(
        selected: true,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(DuneIcons.cacing, size: 24, color: tokens.danger),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Batas terlewati'.tr,
                        style: DuneText.body(
                          context,
                          weight: FontWeight.w700,
                          color: tokens.danger,
                        ),
                      ),
                      Text(
                        'Pengeluaran melewati batas bulan ini'.tr,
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
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                DuneButton(label: 'Atur ulang anggaran'.tr, onPressed: onReset),
                DuneButton(
                  label: 'Lihat transaksi'.tr,
                  kind: DuneButtonKind.ghost,
                  onPressed: onSeeTransactions,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String _date(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}';

/// Baris kategori: ikon, nama, sisa atau lewat, batang 12 piksel, dan persen.
/// Mengetuk membuka rincian (hari ini, pekan ini, rata-rata sehari); baris yang
/// sudah lewat batas membuka Tanda cacing.
class _Row extends StatefulWidget {
  const _Row({
    required this.item,
    required this.first,
    required this.categoryName,
    required this.style,
    required this.onWorm,
    required this.onEdit,
  });

  final BudgetViewModel item;
  final bool first;
  final String? categoryName;
  final ({String iconKey, int colorValue})? style;
  final VoidCallback onWorm;
  final VoidCallback onEdit;

  @override
  State<_Row> createState() => _RowState();
}

class _RowState extends State<_Row> {
  bool _open = false;

  bool get _exceeded => widget.item.remaining < 0;

  void _tap() {
    if (_exceeded) {
      widget.onWorm();
      return;
    }
    if (widget.item.pace == null) {
      widget.onEdit();
      return;
    }
    AppHaptics.sel();
    setState(() => _open = !_open);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final item = widget.item;
    final labels = item.labelsFor(widget.categoryName);
    final exceeded = _exceeded;
    final style = widget.style;
    final icon = item.isOverall || style == null
        ? DuneIcons.anggaran
        : DuneCategory.icon(style.iconKey);
    final iconColor = item.isOverall || style == null
        ? tokens.accent
        : DuneCategory.color(tokens, style.colorValue);
    final status = exceeded
        ? 'Lewat @amount'.trParams({'amount': formatIdr(-item.remaining)})
        : 'Sisa @amount'.trParams({'amount': formatIdr(item.remaining)});
    final canOpen = !exceeded && item.pace != null;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: widget.first
            ? null
            : Border(top: BorderSide(color: tokens.hairline)),
      ),
      child: MergeSemantics(
        child: Semantics(
          button: true,
          expanded: canOpen ? _open : null,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: _tap,
              child: Padding(
                padding: EdgeInsets.only(
                  top: widget.first ? 3.5 : 16,
                  bottom: 15,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 25,
                      child: Row(
                        children: [
                          Icon(icon, size: 22, color: iconColor),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              labels.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: DuneText.body(
                                context,
                                size: 16,
                                weight: FontWeight.w600,
                                color: tokens.text,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 190),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                status,
                                style: DuneText.body(
                                  context,
                                  size: 15,
                                  weight: FontWeight.w700,
                                  color: exceeded ? tokens.danger : tokens.text,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          AnimatedRotation(
                            turns: _open ? 0.25 : 0,
                            duration: const Duration(milliseconds: 200),
                            child: Icon(
                              DuneIcons.kanan,
                              size: 14,
                              color: tokens.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 11),
                    DuneMeter(
                      value: item.percent / 100,
                      height: 12,
                      // Merah prototipe di Malam lebih jenuh dari warna teks.
                      color: exceeded && !tokens.isDay
                          ? const Color(0xFFE8573F)
                          : null,
                    ),
                    const SizedBox(height: 7),
                    SizedBox(
                      height: 19,
                      child: Text(
                        '@percent% dari @limit'.trParams({
                          'percent': item.percent.toStringAsFixed(0),
                          'limit': formatIdr(item.budget.amountLimit),
                        }),
                        style: DuneText.body(
                          context,
                          size: 12.5,
                          weight: FontWeight.w400,
                          color: tokens.textMuted,
                          height: 1.4,
                        ),
                      ),
                    ),
                    DuneSpringBuilder(
                      target: _open ? 1 : 0,
                      spring: DuneSprings.lentur,
                      builder: (context, v, _) {
                        final factor = v.clamp(0.0, 1.0);
                        if (factor <= 0.001 && !_open) {
                          return const SizedBox.shrink();
                        }
                        return ClipRect(
                          child: Align(
                            alignment: Alignment.topCenter,
                            heightFactor: factor,
                            child: _Details(
                              item: item,
                              category: labels.category,
                            ),
                          ),
                        );
                      },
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

/// Rincian yang terbuka di bawah baris.
class _Details extends StatelessWidget {
  const _Details({required this.item, required this.category});

  final BudgetViewModel item;
  final String? category;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final pace = item.pace;
    final note = item.budget.note?.trim();
    final period = [
      ?category,
      '${_date(item.budget.startDate)} – ${_date(item.budget.endDate)}',
    ].join(' · ');
    Widget line(String label, int value) => SizedBox(
      height: 22,
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: DuneText.body(
                context,
                size: 14,
                weight: FontWeight.w400,
                color: tokens.textSoft,
                height: 1.4,
              ),
            ),
          ),
          Text(
            formatIdr(value),
            style: DuneText.body(
              context,
              size: 14,
              weight: FontWeight.w700,
              color: tokens.text,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: tokens.hairline)),
            ),
            child: const SizedBox(height: 13),
          ),
          if (pace != null) ...[
            line('Hari ini'.tr, pace.today),
            const SizedBox(height: 8),
            line('Minggu ini'.tr, pace.week),
            const SizedBox(height: 8),
            line('Rata-rata sehari'.tr, pace.perDay),
          ],
          const SizedBox(height: 8),
          Text(
            period,
            style: DuneText.body(
              context,
              size: 12,
              weight: FontWeight.w400,
              color: tokens.textMuted,
            ),
          ),
          if (note != null && note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                note,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: DuneText.body(
                  context,
                  size: 12,
                  weight: FontWeight.w400,
                  color: tokens.textMuted,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
