import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constant/domain_enums.dart';
import '../../../core/state/resource_state.dart';
import '../../../core/theme/category_style.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/theme/duotone_icon.dart';
import '../../../core/utils/date_label.dart';
import '../../../core/utils/date_range.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_list.dart';
import '../../../core/widgets/dune/dune_page.dart';
import '../../../core/widgets/dune/dune_surface.dart';
import '../../../core/widgets/sort_filter_sheet.dart';
import '../../../core/widgets/swipe_actions.dart';
import '../../dashboard/models/dashboard_view_models.dart';
import '../controllers/transaction_controller.dart';
import '../services/transaction_list_service.dart';
import '../widgets/transaction_form_sheet.dart';

/// Tab Transaksi bertema Dune: pemandangan gurun, jatah hari ini, daftar tenang
/// per hari dengan total keluar tiap hari. Data, saringan, dan aksi sama
/// dengan tampilan klasik; yang berbeda hanya tata letak dan gayanya.
class DuneTransactionListPage extends StatefulWidget {
  const DuneTransactionListPage({super.key});

  @override
  State<DuneTransactionListPage> createState() =>
      _DuneTransactionListPageState();
}

class _DuneTransactionListPageState extends State<DuneTransactionListPage> {
  late final TransactionController _controller =
      Get.find<TransactionController>();
  final _search = TextEditingController();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 300) {
        _controller.loadNextPage();
      }
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _edit(int id) async {
    final model = _controller.findById(id);
    if (model == null) return;
    await showTransactionSheet(context, edit: model);
  }

  Future<void> _delete(int id) async {
    final removed = _controller.findById(id);
    final ok = await _controller.delete(id);
    if (!mounted) return;
    if (!ok) {
      AppToast.show(
        context: context,
        title: 'Gagal menghapus transaksi.'.tr,
        kind: ToastKind.error,
      );
      return;
    }
    if (removed == null) return;
    AppToast.show(
      context: context,
      title: 'Transaksi dihapus'.tr,
      message: '${removed.title} · ${formatIdr(removed.amount)}',
      kind: ToastKind.undo,
      actionLabel: 'Urungkan'.tr,
      onAction: () => _controller.restore(removed),
      duration: const Duration(seconds: 4),
    );
  }

  Future<void> _openSortFilter() async {
    final c = _controller;
    final type = c.filter.value;
    final categories = [
      for (final category in c.categories)
        if (!category.isArchived &&
            category.id != null &&
            (type == TransactionTypeFilter.all ||
                (type == TransactionTypeFilter.income) ==
                    (category.type == TransactionType.income)))
          FilterCategory(
            id: category.id!,
            name: category.displayName,
            iconKey: category.iconKey,
            color: CategoryStyle.color(category.colorValue),
            isIncome: category.type == TransactionType.income,
          ),
    ];
    final range = c.filterRange.value;
    DateRange? toRange(DateTimeRange? value) =>
        value == null ? null : DateRange(start: value.start, end: value.end);
    final result = await showSortFilterSheet<TransactionSort>(
      context,
      value: SortFilterValue(
        sort: c.sort.value,
        categoryIds: {...c.categoryIds},
        minAmount: c.minAmount.value,
        maxAmount: c.maxAmount.value,
        range: range == null
            ? null
            : DateTimeRange(start: range.start, end: range.end),
      ),
      defaultSort: TransactionSort.terbaru,
      sortOptions: _sortOrder,
      sortLabel: _sortLabel,
      categories: categories,
      countFor: (value) => c.countFor(
        categoryIds: value.categoryIds,
        minAmount: value.minAmount,
        maxAmount: value.maxAmount,
        range: toRange(value.range),
      ),
    );
    if (result == null) return;
    c.applySortFilter(
      sort: result.sort,
      categoryIds: result.categoryIds,
      minAmount: result.minAmount,
      maxAmount: result.maxAmount,
      range: toRange(result.range),
    );
  }

  static const _sortOrder = [
    TransactionSort.terbaru,
    TransactionSort.terlama,
    TransactionSort.namaAZ,
    TransactionSort.namaZA,
    TransactionSort.nominalTerbesar,
    TransactionSort.nominalTerkecil,
    TransactionSort.kategoriAZ,
  ];

  String _sortLabel(TransactionSort sort) => switch (sort) {
    TransactionSort.terbaru => 'Terbaru'.tr,
    TransactionSort.terlama => 'Terlama'.tr,
    TransactionSort.nominalTerbesar => 'Nominal terbesar'.tr,
    TransactionSort.nominalTerkecil => 'Nominal terkecil'.tr,
    TransactionSort.namaAZ => 'Nama A-Z'.tr,
    TransactionSort.namaZA => 'Nama Z-A'.tr,
    TransactionSort.kategoriAZ => 'Kategori A-Z'.tr,
  };

  String _groupLabel(DateTime date) {
    final relative = DateLabel.relativeDay(date);
    final full = DateLabel.day(date);
    return relative == full ? full : '$relative · $full';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Ukuran layar penuh: latar tidak ikut mengecil saat keyboard naik.
          Positioned(
            top: 0,
            left: 0,
            width: MediaQuery.sizeOf(context).width,
            height: MediaQuery.sizeOf(context).height,
            child: const DuneBackdrop(),
          ),
          SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 12, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            'Transaksi'.tr,
                            style: DuneText.title(context, size: 28),
                          ),
                        ),
                      ),
                      Obx(
                        () => _SortButton(
                          activeCount: _controller.activeFilterCount,
                          onTap: _openSortFilter,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                  child: TextField(
                    controller: _search,
                    onChanged: _controller.setQuery,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Cari transaksi…'.tr,
                      prefixIcon: Icon(
                        DuneIcons.cari,
                        size: 20,
                        color: tokens.textMuted,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: Obx(
                    () => SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      child: Row(
                        children: [
                          for (final entry in [
                            (TransactionTypeFilter.all, 'Semua'.tr),
                            (TransactionTypeFilter.expense, 'Pengeluaran'.tr),
                            (TransactionTypeFilter.income, 'Pemasukan'.tr),
                          ])
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: DuneChip(
                                label: entry.$2,
                                selected: _controller.filter.value == entry.$1,
                                onTap: () => _controller.setFilter(entry.$1),
                              ),
                            ),
                        ],
                      ),
                    ),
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
      case ResourceStatus.error:
        return Center(
          child: DuneMessage(
            icon: DuneIcons.peringatan,
            title: state.message ?? 'Gagal memuat transaksi.'.tr,
            action: DuneButton(
              label: 'Coba lagi'.tr,
              onPressed: () => _controller.load(),
            ),
          ),
        );
      case ResourceStatus.empty:
        return Center(
          child: DuneMessage(
            icon: DuneIcons.transaksi,
            title: 'Belum ada transaksi'.tr,
            message: 'Catat pengeluaran atau pemasukan pertamamu.'.tr,
            action: DuneButton(
              label: 'Tambah transaksi'.tr,
              icon: DuneIcons.tambah,
              onPressed: () => showTransactionSheet(context),
            ),
          ),
        );
      case ResourceStatus.success:
        final result = _controller.list;
        if (result.isEmpty) {
          return Center(
            child: DuneMessage(
              icon: DuneIcons.cari,
              title: 'Tidak ada hasil'.tr,
              message: 'Coba kata kunci atau filter lain.'.tr,
            ),
          );
        }
        final groups = result.isGrouped
            ? result.groups
            : [TransactionDayGroup(date: DateTime.now(), items: result.items)];
        final more = _controller.isLoadingMore.value ? 1 : 0;
        return ListView.builder(
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 130),
          itemCount: groups.length + 1 + more,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Column(
                children: [
                  const _AllowanceCard(),
                  _Summary(income: result.income, expense: result.expense),
                ],
              );
            }
            if (index == groups.length + 1) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final group = groups[index - 1];
            return _DayGroup(
              title: result.isGrouped ? _groupLabel(group.date) : null,
              group: group,
              onEdit: _edit,
              onDelete: _delete,
            );
          },
        );
    }
  }
}

class _SortButton extends StatelessWidget {
  const _SortButton({required this.activeCount, required this.onTap});

  final int activeCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final tooltip = 'Urutkan & saring'.tr;
    return Semantics(
      button: true,
      label: activeCount > 0 ? '$tooltip ($activeCount)' : tooltip,
      excludeSemantics: true,
      child: Tooltip(
        message: tooltip,
        child: InkResponse(
          onTap: onTap,
          radius: 28,
          child: SizedBox.square(
            dimension: 48,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(DuneIcons.filter, size: 24, color: tokens.text),
                if (activeCount > 0)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      width: 16,
                      height: 16,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: tokens.accent,
                      ),
                      child: Text(
                        '$activeCount',
                        style: DuneText.body(
                          context,
                          size: 10,
                          weight: FontWeight.w800,
                          color: const Color(0xFF1A0F08),
                          height: 1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Jatah belanja hari ini dari anggaran aktif. Merah hanya saat hari ini
/// sudah lewat jatah.
class _AllowanceCard extends StatelessWidget {
  const _AllowanceCard();

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<TransactionController>();
    return Obx(() {
      final allowance = controller.allowance.value;
      if (allowance == null) return const SizedBox.shrink();
      final tokens = DuneTokens.of(context);
      final over = allowance.isOver;
      final value = over ? -allowance.leftToday : allowance.leftToday;
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: MergeSemantics(
          child: DunePanel(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Jatah hari ini'.tr,
                        style: DuneText.body(
                          context,
                          size: 12,
                          color: tokens.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        over
                            ? 'Lewat @amount dari jatah'.trParams({
                                'amount': formatIdr(value),
                              })
                            : 'Sisa @amount'.trParams({
                                'amount': formatIdr(value),
                              }),
                        style: DuneText.amount(
                          context,
                          size: 22,
                          color: over ? tokens.danger : null,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '${'Jatah'.tr} ${formatIdr(allowance.perDay)}',
                  textAlign: TextAlign.end,
                  style: DuneText.body(
                    context,
                    size: 12,
                    color: tokens.textSoft,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.income, required this.expense});

  final int income;
  final int expense;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    Widget cell(String label, int amount, Color? color) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: DuneText.body(context, size: 12, color: tokens.textMuted),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatIdr(amount),
              maxLines: 1,
              style: DuneText.amount(context, size: 20, color: color),
            ),
          ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 4),
      child: Row(
        children: [
          cell('Pemasukan'.tr, income, tokens.earn),
          const SizedBox(width: 16),
          cell('Pengeluaran'.tr, expense, null),
        ],
      ),
    );
  }
}

/// Satu hari: judul dengan total keluar, lalu barisnya dalam satu panel.
class _DayGroup extends StatelessWidget {
  const _DayGroup({
    required this.title,
    required this.group,
    required this.onEdit,
    required this.onDelete,
  });

  final String? title;
  final TransactionDayGroup group;
  final ValueChanged<int> onEdit;
  final ValueChanged<int> onDelete;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final spent = group.items
        .where((item) => !item.isIncome)
        .fold<int>(0, (sum, item) => sum + item.amount);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title!,
                      style: DuneText.body(
                        context,
                        size: 12.5,
                        weight: FontWeight.w700,
                        color: tokens.textSoft,
                      ),
                    ),
                  ),
                  if (spent > 0)
                    Text(
                      'Keluar @amount'.trParams({'amount': formatIdr(spent)}),
                      style: DuneText.body(
                        context,
                        size: 12,
                        color: tokens.textMuted,
                      ),
                    ),
                ],
              ),
            ),
          DunePanel(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            radius: 22,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Column(
                children: [
                  for (final (i, item) in group.items.indexed)
                    SwipeActions(
                      key: ValueKey('tx-${item.id}'),
                      groupTag: 'transactions',
                      radius: 0,
                      onEdit: () => onEdit(item.id),
                      onDelete: () => onDelete(item.id),
                      child: _TransactionRow(
                        item: item,
                        first: i == 0,
                        onTap: () => onEdit(item.id),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({
    required this.item,
    required this.first,
    required this.onTap,
  });

  final RecentTransactionItem item;
  final bool first;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final color = item.isIncome
        ? tokens.earn
        : CategoryStyle.color(item.colorValue);
    return ColoredBox(
      // Latar tipis supaya tombol geser tidak tembus ke bawahnya.
      color: Colors.transparent,
      child: DuneRow(
        first: first,
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        leading: item.isIncome
            ? DuneIconDisc(icon: DuneIcons.masuk, color: color, size: 40)
            : _CategoryDisc(iconKey: item.iconKey, color: color),
        title: item.title,
        subtitle: item.categoryName,
        trailing: DuneRowAmount(
          formatIdr(item.amount),
          isIncome: item.isIncome,
        ),
      ),
    );
  }
}

class _CategoryDisc extends StatelessWidget {
  const _CategoryDisc({required this.iconKey, required this.color});

  final String iconKey;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: color.withValues(alpha: 0.15),
    ),
    child: DuotoneIconView(
      CategoryStyle.duotone(iconKey),
      color: color,
      size: 20,
    ),
  );
}
