import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/constant/domain_enums.dart';
import '../../../core/i18n/app_language.dart';
import '../../../core/motion/dune_spring.dart';
import '../../../core/state/resource_state.dart';
import '../../../core/theme/category_style.dart';
import '../../../core/theme/dune/dune_category.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/date_label.dart';
import '../../../core/utils/date_range.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_large_title.dart';
import '../../../core/widgets/dune/dune_list.dart';
import '../../../core/widgets/dune/dune_note_flight.dart';
import '../../../core/widgets/dune/dune_page.dart';
import '../../../core/widgets/dune/dune_press.dart';
import '../../../core/widgets/dune/dune_refresh.dart';
import '../../../core/widgets/dune/dune_ring_chip.dart';
import '../../../core/widgets/dune/dune_round_button.dart';
import '../../../core/widgets/dune/dune_scene.dart';
import '../../../core/widgets/dune/dune_swipe_row.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/sort_filter_sheet.dart';
import '../../budget/services/daily_allowance_service.dart';
import '../../dashboard/models/dashboard_view_models.dart';
import '../../home/widgets/period_picker_sheet.dart';
import '../../shell/controllers/main_shell_controller.dart';
import '../controllers/transaction_controller.dart';
import '../models/transaction_model.dart';
import '../services/transaction_list_service.dart';
import '../widgets/active_filters.dart';
import '../widgets/dune_transaction_sheet.dart';
import '../widgets/transaction_form_sheet.dart';

/// Tab Transaksi bertema Dune menurut prototipe (390 × 844): gurun senja di
/// atas dengan total keluar bulan ini, lembar gelap mulai y 300 berisi cari,
/// chip metode, dan daftar per hari, serta pita jatah hari ini di atas
/// navigasi. Data, saringan, dan aksi sama dengan tampilan klasik; yang
/// berbeda hanya tata letak dan gayanya.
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
  Worker? _querySync;
  final _scroll = ScrollController();
  final _searchFocus = FocusNode();

  /// Kolom cari melayang terbuka; ikon kaca pembesar saat tertutup (W14
  /// `cari`). Ikonnya baru muncul setelah kolom cari di daftar tergulir pergi.
  final _searchOpen = ValueNotifier<bool>(false);
  final _scrolled = ValueNotifier<bool>(false);

  /// Pita jatah melipat menjadi pil saat daftar digulir ke bawah.
  final _folded = ValueNotifier<bool>(false);
  double _anchor = 0;
  bool _lastSearching = false;

  /// Kolom cari dipindahkan antara daftar dan tampilan kosong tanpa kehilangan
  /// fokusnya.
  final _searchKey = GlobalKey();

  /// Batas bawah gulir "tarik untuk memuat halaman berikutnya".
  static const _loadMoreAt = 300.0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    // Kata cari yang dikosongkan dari luar (tombol kembali, chip filter) ikut
    // mengosongkan kolomnya.
    _querySync = ever<String>(_controller.query, (value) {
      if (value.isEmpty && _search.text.isNotEmpty) _search.clear();
    });
    _searchOpen.addListener(_onSearchToggled);
    _searchFocus.addListener(() {
      if (!_searchFocus.hasFocus && _search.text.isEmpty) {
        _searchOpen.value = false;
      }
    });
  }

  void _onSearchToggled() {
    AppHaptics.sel();
    if (!_searchOpen.value) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _searchOpen.value) _searchFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _searchOpen.dispose();
    _scrolled.dispose();
    _searchFocus.dispose();
    _querySync?.dispose();
    _search.dispose();
    _folded.dispose();
    super.dispose();
  }

  void _onScroll() {
    final p = _scroll.position;
    if (p.pixels >= p.maxScrollExtent - _loadMoreAt) {
      _controller.loadNextPage();
    }
    final y = p.pixels;
    _scrolled.value = y > 70;
    if (!_scrolled.value) _searchOpen.value = false;
    if ((y - _anchor).abs() <= 14) return;
    _folded.value = y > _anchor && y > 70;
    _anchor = y;
  }

  Future<void> _openSheet(int id) async {
    final model = _controller.findById(id);
    if (model == null) return;
    AppHaptics.sel();
    final action = await showDuneTransactionSheet(context, transaction: model);
    if (!mounted || action == null) return;
    switch (action) {
      case DuneEditTransaction():
        await showTransactionSheet(
          context,
          edit: model,
          revealCopy: _revealCopy,
        );
      case DuneMoveTransaction(:final date):
        await _move(model, date);
      case DuneDeleteTransaction():
        await _delete(id);
    }
  }

  Future<void> _move(TransactionModel model, DateTime day) async {
    final old = model.transactionDate.toLocal();
    final moved = DateTime(
      day.year,
      day.month,
      day.day,
      old.hour,
      old.minute,
      old.second,
    );
    final ok = await _controller.save(
      TransactionModel(
        id: model.id,
        type: model.type,
        title: model.title,
        amount: model.amount,
        currency: model.currency,
        transactionDate: moved,
        categoryId: model.categoryId,
        merchantOrSource: model.merchantOrSource,
        paymentMethod: model.paymentMethod,
        paymentProvider: model.paymentProvider,
        note: model.note,
        receiptPath: model.receiptPath,
        createdAt: model.createdAt,
        updatedAt: DateTime.now(),
      ),
    );
    if (!mounted) return;
    AppToast.show(
      context: context,
      title: ok ? 'Tanggal dipindah'.tr : 'Gagal memindahkan tanggal.'.tr,
      message: ok ? DateLabel.day(day) : null,
      kind: ok ? ToastKind.success : ToastKind.error,
    );
  }

  Future<bool> _delete(int id) async {
    final removed = _controller.findById(id);
    final ok = await _controller.delete(id);
    if (!mounted) return ok;
    if (!ok) {
      AppToast.show(
        context: context,
        title: 'Gagal menghapus transaksi.'.tr,
        kind: ToastKind.error,
      );
      return false;
    }
    if (removed == null) return true;
    AppToast.show(
      context: context,
      title: 'Transaksi dihapus'.tr,
      message: '${removed.title} · ${formatIdr(removed.amount)}',
      kind: ToastKind.undo,
      actionLabel: 'Urungkan'.tr,
      onAction: () {
        final id = removed.id;
        if (id != null) DuneFlight.expectRestore(id);
        _controller.restore(removed);
      },
      duration: const Duration(seconds: 5),
    );
    return true;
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
        paymentKey: c.paymentKey.value,
      ),
      defaultSort: TransactionSort.terbaru,
      sortOptions: _sortOrder,
      sortLabel: _sortLabel,
      categories: categories,
      payments: filterPaymentsOf(c),
      countFor: (value) => c.countFor(
        categoryIds: value.categoryIds,
        minAmount: value.minAmount,
        maxAmount: value.maxAmount,
        range: toRange(value.range),
        paymentKey: value.paymentKey,
      ),
    );
    if (result == null) return;
    c.applySortFilter(
      sort: result.sort,
      categoryIds: result.categoryIds,
      minAmount: result.minAmount,
      maxAmount: result.maxAmount,
      range: toRange(result.range),
      paymentKey: result.paymentKey,
    );
  }

  static const _sortOrder = [
    TransactionSort.terbaru,
    TransactionSort.terlama,
    TransactionSort.nominalTerbesar,
    TransactionSort.nominalTerkecil,
    TransactionSort.namaAZ,
    TransactionSort.namaZA,
    TransactionSort.kategoriAZ,
  ];

  String _sortLabel(TransactionSort sort) => switch (sort) {
    TransactionSort.terbaru => 'Terbaru'.tr,
    TransactionSort.terlama => 'Terlama'.tr,
    TransactionSort.nominalTerbesar => 'Terbesar'.tr,
    TransactionSort.nominalTerkecil => 'Terkecil'.tr,
    TransactionSort.namaAZ => 'Nama A-Z'.tr,
    TransactionSort.namaZA => 'Nama Z-A'.tr,
    TransactionSort.kategoriAZ => 'Kategori A-Z'.tr,
  };

  Future<void> _pickPeriod() async {
    await PeriodPickerSheet.showFor(
      context,
      PeriodSource.transactions(_controller),
    );
  }

  void _openCalendar() {
    AppHaptics.sel();
    Get.toNamed(AppRoutes.calendar);
  }

  void _openBudget() {
    if (Get.isRegistered<MainShellController>()) {
      Get.find<MainShellController>().select(2);
    }
  }

  void _clearSearch() {
    _search.clear();
    _controller.setQuery('');
  }

  /// Menghapus semua kriteria sekaligus, termasuk teks di kolom cari.
  void _resetCriteria() {
    AppHaptics.sel();
    _search.clear();
    _controller.resetCriteria();
  }

  String _periodLabel(DateRange? range) {
    if (range == null) return 'Keluar sepanjang waktu'.tr;
    final month = DateLabel.monthOf(range);
    if (month != null) {
      return 'Keluar sepanjang @month'.trParams({
        'month': AppLanguage.monthLong(month),
      });
    }
    return 'Keluar @range'.trParams({'range': DateLabel.range(range)});
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    // Prototipe menaruh judul di bawah bilah status setinggi 44.
    final inset = math.max(0.0, mq.viewPadding.top - 44);
    final compact = mq.size.height < 700;
    // Lembar daftar dinaikkan supaya lebih banyak catatan terlihat.
    final panelTop = (compact ? 184.0 : 212.0) + inset;
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Obx(() {
        final state = _controller.state.value;
        final criteria = _controller.hasCriteria;
        final loading =
            state.status == ResourceStatus.idle ||
            state.status == ResourceStatus.loading;
        var searching =
            (state.status == ResourceStatus.empty && criteria) ||
            (state.status == ResourceStatus.success &&
                _controller.list.isEmpty);
        // Selama memuat hasil baru, tampilan "tidak ada hasil" bertahan supaya
        // kolom cari dan papan ketiknya tidak hilang di tengah mengetik.
        if (loading && _lastSearching) searching = true;
        _lastSearching = searching;
        final empty = state.status == ResourceStatus.empty && !searching;
        return Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              top: 0,
              left: 0,
              width: mq.size.width,
              height: mq.size.height,
              child: DuneBackdrop(
                scene: empty ? DuneScene.kosongTransaksi : DuneScene.transaksi,
              ),
            ),
            if (empty)
              _EmptyTransactions(
                inset: inset,
                onAdd: () => showTransactionSheet(context),
              )
            else ...[
              _Header(
                scroll: _scroll,
                searchOpen: _searchOpen,
                inset: inset,
                compact: compact,
                label: _periodLabel(_controller.range.value),
                onCalendar: _openCalendar,
                onPeriod: _pickPeriod,
                expense: _expense(),
                income: _income(),
                count: _count(),
              ),
              Positioned(
                top: panelTop,
                left: 0,
                right: 0,
                bottom: 0,
                child: _Panel(
                  // Selagi memuat hasil baru dari keadaan tanpa hasil,
                  // kerangka tidak dipakai: kolom cari dan papan ketik tetap.
                  loading: loading && !searching,
                  error: state.status == ResourceStatus.error
                      ? state.message ?? 'Gagal memuat transaksi.'.tr
                      : null,
                  onRetry: () => _controller.load(),
                  content: () => Obx(_list),
                ),
              ),
              Positioned(
                top: 54 + inset,
                left: 20,
                right: 76,
                height: 46,
                child: _FloatingSearch(
                  scrolled: _scrolled,
                  open: _searchOpen,
                  controller: _search,
                  focus: _searchFocus,
                  onChanged: _controller.setQuery,
                  onClear: _clearSearch,
                ),
              ),
              if (_controller.allowance.value != null)
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 122 + math.max(0, mq.viewPadding.bottom - 10),
                  child: _AllowanceStrip(
                    allowance: _controller.allowance.value!,
                    folded: _folded,
                    onTap: _openBudget,
                  ),
                ),
            ],
          ],
        );
      }),
    );
  }

  int _expense() =>
      _controller.summary.value?.expense ?? _controller.list.expense;
  int _income() => _controller.summary.value?.income ?? _controller.list.income;
  int _count() {
    final known = _controller.noteCount.value;
    if (known != null) return known;
    final list = _controller.list;
    return list.isGrouped
        ? list.groups.fold<int>(0, (sum, g) => sum + g.items.length)
        : list.items.length;
  }

  Widget _list() {
    final result = _controller.list;
    final entries = <_Entry>[];
    if (result.isGrouped) {
      for (final group in result.groups) {
        final spent = group.items
            .where((item) => !item.isIncome)
            .fold<int>(0, (sum, item) => sum + item.amount);
        entries.add(_DayEntry(_groupLabel(group.date), spent));
        for (final (i, item) in group.items.indexed) {
          entries.add(_RowEntry(item, first: i == 0));
        }
      }
    } else {
      for (final (i, item) in result.items.indexed) {
        entries.add(_RowEntry(item, first: i == 0, withDate: true));
      }
    }
    final more = _controller.isLoadingMore.value ? 1 : 0;
    final byId = {
      for (final model
          in _controller.state.value.data ?? const <TransactionModel>[])
        if (model.id != null) model.id!: model,
    };
    return DuneRefresh(
      onRefresh: () => _controller.load(),
      top: 4,
      child: ListView.builder(
        controller: _scroll,
        physics: DuneRefresh.physics,
        padding: const EdgeInsets.only(top: 18, bottom: 190),
        itemCount: entries.length + 2 + more,
        itemBuilder: (context, index) {
          if (index == 0) {
            return _Filters(
              searchKey: _searchKey,
              search: _search,
              onSearch: _controller.setQuery,
              onClear: _clearSearch,
              onFilter: _openSortFilter,
              controller: _controller,
            );
          }
          if (index == entries.length + 1) {
            if (entries.isEmpty) {
              return _NoMatches(
                controller: _controller,
                onClearSearch: _clearSearch,
                onReset: _resetCriteria,
              );
            }
            return more == 1
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  )
                : const SizedBox.shrink();
          }
          final entry = entries[index - 1];
          return switch (entry) {
            _DayEntry() => _DayHeader(
              label: entry.label,
              spent: entry.spent,
              top: index == 1 ? 11 : 16,
            ),
            _RowEntry() => DuneFlightRow(
              key: ValueKey('tx-${entry.item.id}'),
              id: entry.item.id,
              child: _TransactionRow(
                item: entry.item,
                model: byId[entry.item.id],
                first: entry.first,
                withDate: entry.withDate,
                onOpen: () => _openSheet(entry.item.id),
                onEdit: () => _edit(entry.item.id),
                onDelete: () => _delete(entry.item.id),
              ),
            ),
          };
        },
      ),
    );
  }

  Future<void> _edit(int id) async {
    final model = _controller.findById(id);
    if (model == null) return;
    await showTransactionSheet(context, edit: model, revealCopy: _revealCopy);
  }

  /// Menggulir ke salinan hasil Duplikat setelah daftar memuatnya.
  Future<void> _revealCopy(int id) async {
    for (var i = 0; i < 40 && mounted; i++) {
      if (_controller.findById(id) != null) break;
      await WidgetsBinding.instance.endOfFrame;
    }
    if (!mounted || !_scroll.hasClients || _controller.findById(id) == null) {
      return;
    }
    final position = _scroll.position;
    final target = _offsetOf(id).clamp(0.0, position.maxScrollExtent);
    if (MediaQuery.disableAnimationsOf(context)) {
      _scroll.jumpTo(target);
    } else {
      await _scroll.animateTo(
        target,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

  /// Perkiraan posisi gulir baris [id]. Urutan terbaru: salinan paling atas.
  double _offsetOf(int id) {
    if (_controller.sort.value == TransactionSort.terbaru) return 0;
    final result = _controller.list;
    var y = 0.0;
    for (final group in result.groups) {
      y += 40;
      for (final item in group.items) {
        if (item.id == id) return y;
        y += 70;
      }
    }
    for (final item in result.items) {
      if (item.id == id) return y;
      y += 70;
    }
    return 0;
  }

  String _groupLabel(DateTime date) {
    final relative = DateLabel.relativeDay(date);
    final full = DateLabel.day(date);
    if (relative != full) return relative;
    return '${AppLanguage.weekdayLong(date.weekday)}, '
        '${date.day} ${AppLanguage.monthShort(date.month)}';
  }
}

sealed class _Entry {
  const _Entry();
}

final class _DayEntry extends _Entry {
  const _DayEntry(this.label, this.spent);

  final String label;
  final int spent;
}

final class _RowEntry extends _Entry {
  const _RowEntry(this.item, {required this.first, this.withDate = false});

  final RecentTransactionItem item;
  final bool first;

  /// Daftar tanpa kelompok hari: tanggal ikut di keterangan.
  final bool withDate;
}

/// Judul, tombol bulan kembar, dan total keluar periode. Letak mengikuti
/// prototipe; di layar pendek total mengecil dan naik supaya tidak tertutup
/// lembar daftar.
class _Header extends StatelessWidget {
  const _Header({
    required this.scroll,
    required this.searchOpen,
    required this.inset,
    required this.compact,
    required this.label,
    required this.onCalendar,
    required this.onPeriod,
    required this.expense,
    required this.income,
    required this.count,
  });

  /// Gulir daftar: judul besar menyusut ke bilah atas mengikutinya (W08).
  final ScrollController scroll;

  /// Kolom cari melayang terbuka: judul memudar supaya tidak terbaca di
  /// baliknya.
  final ValueListenable<bool> searchOpen;
  final double inset;
  final bool compact;
  final String label;
  final VoidCallback onCalendar;
  final VoidCallback onPeriod;
  final int expense;
  final int income;
  final int count;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final glow = [
      Shadow(
        color: Colors.black.withValues(alpha: tokens.isDay ? 0 : 0.55),
        blurRadius: 14,
      ),
    ];
    return Stack(
      children: [
        Positioned(
          left: 20,
          top: 64 + inset,
          child: _FadeForSearch(
            open: searchOpen,
            fadeKey: const ValueKey('transaksi-judul'),
            shift: 30,
            child: Semantics(
              header: true,
              child: Text(
                'Transaksi'.tr,
                style: DuneText.body(
                  context,
                  size: 17,
                  weight: FontWeight.w700,
                  height: 1.5,
                ),
              ),
            ),
          ),
        ),
        Positioned(
          right: 20,
          top: 54 + inset,
          child: DuneRoundButton(
            icon: DuneIcons.kalender,
            label: 'Kalender'.tr,
            onTap: onCalendar,
          ),
        ),
        Positioned(
          left: 20,
          top: (compact ? 90 : 102) + inset,
          right: 20,
          child: _FadeForSearch(
            open: searchOpen,
            child: Semantics(
              button: true,
              hint: 'Pilih periode'.tr,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onPeriod,
                child: DuneLargeTitle(
                  controller: scroll,
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DuneText.body(
                      context,
                      size: 13,
                      weight: FontWeight.w500,
                      color: tokens.isDay ? tokens.textSoft : tokens.text,
                      height: 1.5,
                    ).copyWith(shadows: glow),
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 20,
          top: (compact ? 110 : 122) + inset,
          right: 20,
          height: compact ? 42 : 50,
          child: DuneLargeTitle(
            controller: scroll,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: RollingText(
                formatIdr(expense),
                style: DuneText.amount(context, size: 42).copyWith(
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                  letterSpacing: -1,
                  shadows: glow,
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 20,
          right: 20,
          top: (compact ? 153 : 178) + inset,
          child: DuneLargeTitle(
            controller: scroll,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '${'Masuk'.tr} '),
                  TextSpan(
                    text: formatIdr(income),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: tokens.isDay ? tokens.text : tokens.earn,
                    ),
                  ),
                  TextSpan(
                    text:
                        ' ${'dari @count catatan'.trParams({'count': '$count'})}',
                  ),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: DuneText.body(
                context,
                size: 14,
                weight: FontWeight.w400,
                color: tokens.isDay ? tokens.textSoft : tokens.text,
                height: 1.6,
              ).copyWith(shadows: glow),
            ),
          ),
        ),
      ],
    );
  }
}

/// Lembar gelap berisi daftar: sudut atas 32 dan garis tepi terang.
class _Panel extends StatelessWidget {
  const _Panel({
    required this.loading,
    required this.error,
    required this.onRetry,
    required this.content,
  });

  final bool loading;
  final String? error;
  final VoidCallback onRetry;
  final Widget Function() content;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    const radius = BorderRadius.vertical(top: Radius.circular(32));
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        color: tokens.background,
        border: Border(top: BorderSide(color: tokens.panelRim)),
        boxShadow: tokens.isDay
            ? [
                BoxShadow(
                  color: tokens.shadow.withValues(alpha: 0.35),
                  blurRadius: 24,
                  spreadRadius: -8,
                  offset: const Offset(0, -6),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: error != null
            ? Center(
                child: DuneMessage(
                  icon: DuneIcons.peringatan,
                  title: error!,
                  action: DuneButton(label: 'Coba lagi'.tr, onPressed: onRetry),
                ),
              )
            : _SkeletonGate(
                loading: loading,
                skeleton: const _ListSkeleton(),
                content: content,
              ),
      ),
    );
  }
}

/// Kerangka melebur menjadi isi di tempat yang sama (W14, gerak `kerangka`).
/// Kerangka tampil paling cepat 0,75 detik bila data memang belum siap; data
/// yang sudah siap tidak ditunda.
class _SkeletonGate extends StatefulWidget {
  const _SkeletonGate({
    required this.loading,
    required this.skeleton,
    required this.content,
  });

  final bool loading;
  final Widget skeleton;
  final Widget Function() content;

  @override
  State<_SkeletonGate> createState() => _SkeletonGateState();
}

class _SkeletonGateState extends State<_SkeletonGate> {
  static const _minimum = Duration(milliseconds: 750);

  DateTime? _since;
  bool _holding = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.loading) _since = DateTime.now();
  }

  @override
  void didUpdateWidget(_SkeletonGate old) {
    super.didUpdateWidget(old);
    if (!old.loading && widget.loading) {
      _since = DateTime.now();
    } else if (old.loading && !widget.loading) {
      final since = _since;
      final left = since == null
          ? Duration.zero
          : _minimum - DateTime.now().difference(since);
      if (left > Duration.zero && !MediaQuery.disableAnimationsOf(context)) {
        _holding = true;
        _timer?.cancel();
        _timer = Timer(left, () {
          if (mounted) setState(() => _holding = false);
        });
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showSkeleton = widget.loading || _holding;
    final reduce = MediaQuery.disableAnimationsOf(context);
    return AnimatedSwitcher(
      duration: reduce ? Duration.zero : const Duration(milliseconds: 420),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: showSkeleton
          ? KeyedSubtree(
              key: const ValueKey('skeleton'),
              child: widget.skeleton,
            )
          : KeyedSubtree(
              key: const ValueKey('content'),
              child: widget.content(),
            ),
    );
  }
}

class _ListSkeleton extends StatelessWidget {
  const _ListSkeleton();

  @override
  Widget build(BuildContext context) => SkeletonShimmer(
    child: ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      children: [
        const SkeletonBox(height: 48, radius: 24),
        const SizedBox(height: 12),
        const Row(
          children: [
            SkeletonBox(width: 71, height: 36, radius: 18),
            SizedBox(width: 8),
            SkeletonBox(width: 108, height: 36, radius: 18),
            SizedBox(width: 8),
            SkeletonBox(width: 102, height: 36, radius: 18),
          ],
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < 6; i++)
          const SizedBox(
            height: 70,
            child: Row(
              children: [
                SkeletonBox(width: 40, height: 40, radius: 20),
                SizedBox(width: 13),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBox(width: 150, height: 14),
                      SizedBox(height: 8),
                      SkeletonBox(width: 90, height: 10),
                    ],
                  ),
                ),
                SkeletonBox(width: 70, height: 14),
              ],
            ),
          ),
      ],
    ),
  );
}

/// Kolom cari, tombol saring, dan chip jenis. Ikut tergulir
/// bersama daftar.
class _Filters extends StatelessWidget {
  const _Filters({
    required this.searchKey,
    required this.search,
    required this.onSearch,
    required this.onClear,
    required this.onFilter,
    required this.controller,
  });

  final GlobalKey searchKey;
  final TextEditingController search;
  final ValueChanged<String> onSearch;
  final VoidCallback onClear;
  final VoidCallback onFilter;
  final TransactionController controller;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: DunePanel48(
            child: Row(
              children: [
                const SizedBox(width: 18),
                Icon(DuneIcons.cari, size: 20, color: tokens.textSoft),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    key: searchKey,
                    controller: search,
                    onChanged: onSearch,
                    textInputAction: TextInputAction.search,
                    cursorColor: tokens.accent,
                    style: DuneText.body(context, size: 15, height: 1.3),
                    decoration: InputDecoration(
                      isCollapsed: true,
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      hintText: 'Cari catatan atau toko'.tr,
                      hintStyle: DuneText.body(
                        context,
                        size: 15,
                        weight: FontWeight.w400,
                        color: tokens.textMuted,
                        height: 1.3,
                      ),
                    ),
                  ),
                ),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: search,
                  builder: (context, value, _) => value.text.isEmpty
                      ? const SizedBox.shrink()
                      : Semantics(
                          button: true,
                          label: 'Hapus teks cari'.tr,
                          excludeSemantics: true,
                          onTap: onClear,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: onClear,
                            child: SizedBox.square(
                              dimension: 44,
                              child: Icon(
                                DuneIcons.tutup,
                                size: 20,
                                color: tokens.text,
                              ),
                            ),
                          ),
                        ),
                ),
                Obx(
                  () => _RoundIcon(
                    icon: DuneIcons.filter,
                    label: 'Urutkan & saring'.tr,
                    badge: controller.activeFilterCount,
                    onTap: onFilter,
                  ),
                ),
                const SizedBox(width: 6),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        _TypeChips(controller: controller),
      ],
    );
  }
}

/// Baris chip jenis (Semua/Pengeluaran/Pemasukan). Saringan metode pembayaran
/// ada di lembar "Urutkan & saring".
class _TypeChips extends StatelessWidget {
  const _TypeChips({required this.controller});

  final TransactionController controller;

  @override
  Widget build(BuildContext context) => Obx(() {
    final type = controller.filter.value;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          for (final entry in [
            (TransactionTypeFilter.all, 'Semua'.tr),
            (TransactionTypeFilter.expense, 'Pengeluaran'.tr),
            (TransactionTypeFilter.income, 'Pemasukan'.tr),
          ])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: DuneRingChip(
                label: entry.$2,
                selected: type == entry.$1,
                onTap: () => controller.setFilter(entry.$1),
              ),
            ),
        ],
      ),
    );
  });
}

/// Kolom cari 48 piksel: kaca tipis bersudut bulat penuh.
class DunePanel48 extends StatelessWidget {
  const DunePanel48({super.key, required this.child, this.height = 48});

  final Widget child;
  final double height;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(height / 2),
        color: tokens.panelTop,
        border: tokens.isDay
            ? Border.all(color: tokens.controlRim.withValues(alpha: 0.12))
            : null,
        boxShadow: tokens.isDay
            ? [
                BoxShadow(
                  color: tokens.shadow.withValues(alpha: 0.25),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                  spreadRadius: -4,
                ),
              ]
            : null,
      ),
      child: child,
    );
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Semantics(
      button: true,
      label: badge > 0 ? '$label ($badge)' : label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox.square(
            dimension: 48,
            child: Center(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: tokens.isDay
                          ? tokens.panelTop
                          : tokens.panelTop.withValues(alpha: 0.12),
                      border: tokens.isDay
                          ? Border.all(color: tokens.controlRim)
                          : null,
                    ),
                    child: Icon(icon, size: 20, color: tokens.text),
                  ),
                  if (badge > 0)
                    Positioned(
                      top: -2,
                      right: -2,
                      child: Container(
                        width: 16,
                        height: 16,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: tokens.accent,
                        ),
                        child: Text(
                          '$badge',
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
      ),
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({
    required this.label,
    required this.spent,
    required this.top,
  });

  final String label;
  final int spent;
  final double top;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final style = DuneText.body(
      context,
      size: 13,
      weight: FontWeight.w600,
      color: tokens.textMuted,
      height: 1.5,
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(20, top, 20, 0),
      child: SizedBox(
        height: 20,
        child: Semantics(
          header: true,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style,
                ),
              ),
              if (spent > 0)
                Text(
                  'Keluar @amount'.trParams({'amount': formatIdrPlain(spent)}),
                  style: style,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({
    required this.item,
    required this.model,
    required this.first,
    required this.withDate,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
  });

  final RecentTransactionItem item;
  final TransactionModel? model;
  final bool first;
  final bool withDate;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final Future<bool> Function() onDelete;

  String get _subtitle {
    final d = item.date;
    final time =
        '${d.hour.toString().padLeft(2, '0')}.${d.minute.toString().padLeft(2, '0')}';
    final method = model == null ? null : PaymentChoice.of(model!)?.label;
    final parts = [if (withDate) DateLabel.shortDay(d), time, ?method];
    return parts.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final color = DuneCategory.color(tokens, item.colorValue);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: first
              ? null
              : Border(top: BorderSide(color: tokens.hairline)),
        ),
        child: DuneSwipeRow(
          onEdit: onEdit,
          onDelete: onDelete,
          sandColor: color,
          confirmTitle: 'Hapus @name?'.trParams({'name': item.title}),
          child: MergeSemantics(
            child: Semantics(
              button: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onOpen,
                child: SizedBox(
                  height: 70,
                  child: Row(
                    children: [
                      DuneIconDisc(
                        icon: DuneCategory.icon(item.iconKey),
                        color: color,
                        size: 40,
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: DuneText.body(
                                context,
                                size: 15,
                                weight: FontWeight.w600,
                                height: 1.5,
                              ),
                            ),
                            Text(
                              _subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: DuneText.body(
                                context,
                                size: 12.5,
                                weight: FontWeight.w400,
                                color: tokens.textMuted,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 140),
                        child: DuneRowAmount(
                          formatIdr(item.amount),
                          isIncome: item.isIncome,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pita jatah hari ini di atas navigasi. Saat daftar digulir ke bawah pita
/// melipat menjadi pil 78 piksel di kanan (W14 `strip`); digulir naik, pita
/// melebar lagi. Mengetuknya membuka Anggaran.
class _AllowanceStrip extends StatelessWidget {
  const _AllowanceStrip({
    required this.allowance,
    required this.folded,
    required this.onTap,
  });

  final DailyAllowance allowance;
  final ValueNotifier<bool> folded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final over = allowance.isOver;
    final value = over ? -allowance.leftToday : allowance.leftToday;
    final fill = tokens.isDay
        ? const Color(0xFFF0DFC2)
        : const Color(0xFF2A1C13);
    return ValueListenableBuilder<bool>(
      valueListenable: folded,
      builder: (context, isFolded, _) => DuneSpringBuilder(
        target: isFolded ? 1 : 0,
        spring: DuneSprings.lentur,
        builder: (context, v, _) {
          final t = v.clamp(0.0, 1.0);
          return LayoutBuilder(
            builder: (context, box) {
              final full = box.maxWidth;
              final width = full + (78 - full) * t;
              return Align(
                alignment: Alignment.centerRight,
                child: Semantics(
                  button: true,
                  label: over
                      ? 'Lewat @amount dari jatah'.trParams({
                          'amount': formatIdr(value),
                        })
                      : '${'Jatah hari ini masih'.tr} ${formatIdr(value)}',
                  excludeSemantics: true,
                  child: DunePress(
                    onTap: onTap,
                    child: Container(
                      width: width,
                      height: 46,
                      padding: EdgeInsets.symmetric(horizontal: 18 + (-6) * t),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(23),
                        color: fill,
                        border: Border.all(color: tokens.panelRim),
                        boxShadow: [
                          BoxShadow(
                            color: tokens.shadow.withValues(alpha: 0.35),
                            blurRadius: 20,
                            spreadRadius: -8,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ClipRect(
                        child: Row(
                          children: [
                            if (t < 0.5)
                              Expanded(
                                child: Opacity(
                                  opacity: (1 - t * 2).clamp(0.0, 1.0),
                                  child: Text(
                                    over
                                        ? 'Lewat dari jatah hari ini'.tr
                                        : 'Jatah hari ini masih'.tr,
                                    maxLines: 1,
                                    overflow: TextOverflow.clip,
                                    softWrap: false,
                                    style: DuneText.body(
                                      context,
                                      size: 14,
                                      weight: FontWeight.w400,
                                      color: tokens.textSoft,
                                      height: 1.6,
                                    ),
                                  ),
                                ),
                              )
                            else
                              const Spacer(),
                            Text(
                              t > 0.5
                                  ? formatCompactIdr(value)
                                  : formatIdr(value),
                              maxLines: 1,
                              softWrap: false,
                              style: DuneText.body(
                                context,
                                size: 16,
                                weight: FontWeight.w700,
                                color: over ? tokens.danger : tokens.text,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// Transaksi kosong (L60): gurun senja penuh dengan ajakan mencatat.
class _EmptyTransactions extends StatelessWidget {
  const _EmptyTransactions({required this.inset, required this.onAdd});

  final double inset;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final h = MediaQuery.sizeOf(context).height;
    return Stack(
      children: [
        Positioned(
          left: 20,
          top: 54 + inset,
          child: Semantics(
            header: true,
            child: Text(
              'Transaksi'.tr,
              style: DuneText.body(
                context,
                size: 17,
                weight: FontWeight.w700,
                height: 2.6,
              ),
            ),
          ),
        ),
        Positioned(
          left: 32,
          right: 32,
          top: math.min(476.0, h * 0.56) + inset,
          child: Column(
            children: [
              Text(
                'Belum ada transaksi'.tr,
                textAlign: TextAlign.center,
                style: DuneText.title(context, size: 26),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Text(
                  'Catat pengeluaran atau pemasukan pertamamu.'.tr,
                  textAlign: TextAlign.center,
                  style: DuneText.body(
                    context,
                    size: 15,
                    weight: FontWeight.w400,
                    color: tokens.textSoft,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: 212,
                child: DuneButton(
                  label: 'Tambah transaksi'.tr,
                  icon: DuneIcons.tambah,
                  onPressed: onAdd,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Pencarian tanpa hasil (L61): kolom cari tetap terisi dan bisa dihapus.
/// Tanpa hasil: hanya daftar yang diganti (kolom cari, tombol saring, dan chip
/// tetap di tempatnya). Filter aktif ditulis sebagai chip yang bisa dilepas
/// satu per satu.
class _NoMatches extends StatelessWidget {
  const _NoMatches({
    required this.controller,
    required this.onClearSearch,
    required this.onReset,
  });

  final TransactionController controller;
  final VoidCallback onClearSearch;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) => Obx(() {
    final filters = activeFiltersOf(controller);
    // Tanpa kriteria (hasil sedang dimuat ulang): tidak ada yang ditawarkan.
    if (filters.isEmpty) return const SizedBox.shrink();
    final onlyQuery = onlyQueryActive(filters);
    return DuneMessage(
      icon: DuneIcons.cari,
      title: 'Tidak ada catatan yang cocok'.tr,
      action: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final filter in filters)
                _FilterPill(
                  key: ValueKey('filter-${filter.key}'),
                  label: filter.label,
                  onRemove: () {
                    AppHaptics.sel();
                    filter.remove();
                  },
                ),
            ],
          ),
          const SizedBox(height: 20),
          DuneButton(
            label: onlyQuery ? 'Hapus pencarian'.tr : 'Hapus semua filter'.tr,
            onPressed: onlyQuery ? onClearSearch : onReset,
          ),
        ],
      ),
    );
  });
}

/// Chip filter aktif dengan tanda silang untuk melepasnya.
class _FilterPill extends StatelessWidget {
  const _FilterPill({super.key, required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Semantics(
      button: true,
      label: 'Lepas filter @label'.trParams({'label': label}),
      excludeSemantics: true,
      onTap: onRemove,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onRemove,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: tokens.panelRim),
            color: tokens.panelTop,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DuneText.body(context, size: 14, height: 1.3),
                ),
              ),
              const SizedBox(width: 8),
              Icon(DuneIcons.tutup, size: 16, color: tokens.textSoft),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ikon cari yang muncul di bilah atas setelah kolom cari di daftar tergulir
/// pergi, lalu melebar menjadi kolom saat diketuk (W14, gerak `cari`) dan
/// mengecil lagi bila kosong dan tak difokus. Tanpa gerak sistem: langsung
/// terbuka dan tertutup.
class _FloatingSearch extends StatelessWidget {
  const _FloatingSearch({
    required this.scrolled,
    required this.open,
    required this.controller,
    required this.focus,
    required this.onChanged,
    required this.onClear,
  });

  final ValueListenable<bool> scrolled;
  final ValueNotifier<bool> open;
  final TextEditingController controller;
  final FocusNode focus;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([scrolled, open]),
      builder: (context, _) {
        final isOpen = open.value;
        final shown = scrolled.value || isOpen;
        return DuneSpringBuilder(
          target: shown ? 1 : 0,
          spring: DuneSprings.lentur,
          builder: (context, appear, _) {
            if (appear <= 0.001 && !shown) return const SizedBox.shrink();
            return DuneSpringBuilder(
              target: isOpen ? 1 : 0,
              spring: DuneSprings.lentur,
              builder: (context, v, _) => LayoutBuilder(
                builder: (context, box) {
                  const icon = 46.0;
                  final width =
                      icon + (box.maxWidth - icon) * v.clamp(0.0, 1.0);
                  return Align(
                    alignment: Alignment.centerRight,
                    child: Opacity(
                      opacity: appear.clamp(0.0, 1.0),
                      child: Transform.scale(
                        scale: 0.8 + 0.2 * appear.clamp(0.0, 1.0),
                        child: SizedBox(
                          width: width,
                          height: icon,
                          child: v < 0.02
                              ? DuneRoundButton(
                                  icon: DuneIcons.cari,
                                  label: 'Cari'.tr,
                                  onTap: () => open.value = true,
                                )
                              : _expanded(context, tokens, v, box.maxWidth),
                        ),
                      ),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget _expanded(
    BuildContext context,
    DuneTokens tokens,
    double v,
    double full,
  ) => _SearchPill(
    child: ClipRect(
      // Isi selalu selebar kolom penuh; panel yang masih sempit hanya
      // menyingkapnya sedikit demi sedikit.
      child: OverflowBox(
        alignment: Alignment.centerLeft,
        minWidth: 0,
        maxWidth: full,
        child: SizedBox(
          width: full,
          child: Row(
            children: [
              const SizedBox(width: 14),
              Icon(DuneIcons.cari, size: 20, color: tokens.text),
              const SizedBox(width: 10),
              Expanded(
                child: Opacity(
                  opacity: ((v - 0.3) / 0.7).clamp(0.0, 1.0),
                  child: TextField(
                    controller: controller,
                    focusNode: focus,
                    onChanged: onChanged,
                    textInputAction: TextInputAction.search,
                    cursorColor: tokens.accent,
                    style: DuneText.body(context, size: 15, height: 1.3),
                    decoration: InputDecoration(
                      isCollapsed: true,
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      hintText: 'Cari catatan atau toko'.tr,
                      hintStyle: DuneText.body(
                        context,
                        size: 15,
                        weight: FontWeight.w400,
                        color: tokens.textMuted,
                        height: 1.3,
                      ),
                    ),
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: 'Tutup pencarian'.tr,
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    onClear();
                    open.value = false;
                    focus.unfocus();
                  },
                  child: SizedBox.square(
                    dimension: 44,
                    child: Icon(DuneIcons.tutup, size: 20, color: tokens.text),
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

/// Memudarkan isi kepala halaman mengikuti bukanya kolom cari, dan
/// menggesernya [shift] piksel ke kiri.
class _FadeForSearch extends StatelessWidget {
  const _FadeForSearch({
    required this.open,
    required this.child,
    this.fadeKey,
    this.shift = 0,
  });

  final ValueListenable<bool> open;
  final Widget child;
  final Key? fadeKey;
  final double shift;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: open,
    child: child,
    builder: (context, isOpen, child) => DuneSpringBuilder(
      target: isOpen ? 1 : 0,
      spring: DuneSprings.lentur,
      child: child,
      builder: (context, v, child) => IgnorePointer(
        ignoring: isOpen,
        child: Transform.translate(
          offset: Offset(-shift * v.clamp(0.0, 1.0), 0),
          child: Opacity(
            key: fadeKey,
            opacity: 1 - (v * 1.6).clamp(0.0, 1.0),
            child: child,
          ),
        ),
      ),
    ),
  );
}

/// Latar pekat kolom cari melayang (angka prototipe). [DunePanel48] terlalu
/// tembus di Malam: judul halaman terbaca di baliknya.
class _SearchPill extends StatelessWidget {
  const _SearchPill({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final day = tokens.isDay;
    final base = Color(day ? 0xFFF0DFC2 : 0xFF2A1C13);
    Color over(int argb) => Color.alphaBlend(Color(argb), base);
    return Container(
      key: const ValueKey('kolom-cari-melayang'),
      height: 46,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(23),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: day ? const [0, 0.45, 1] : null,
          colors: day
              ? [over(0xB8FFFFFF), over(0x66FFFAF0), over(0x8FFFFFFF)]
              : [over(0x1FFFE2BA), over(0x08FFE2BA)],
        ),
        boxShadow: day
            ? [
                BoxShadow(
                  color: tokens.shadow.withValues(alpha: 0.25),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                  spreadRadius: -4,
                ),
              ]
            : null,
      ),
      // Cincin 1 px di atas isi, tidak menggeser isinya.
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: Color(day ? 0x52784A1E : 0x2EFFE2BA)),
      ),
      child: child,
    );
  }
}
