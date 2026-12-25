import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:dompetku_app/features/trend/services/trend_summary.dart';
import 'package:dompetku_app/features/trend/services/trend_style_preference.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constant/domain_enums.dart';
import '../../../core/constant/payment_provider.dart';
import '../../../core/i18n/app_language.dart';
import '../../../core/motion/dune_spring.dart';
import '../../../core/state/resource_state.dart';
import '../../../core/theme/dune/dune_assets.dart';
import '../../../core/theme/dune/dune_category.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_chart.dart';
import '../../../core/widgets/dune/dune_donut.dart';
import '../../../core/widgets/dune/dune_page.dart';
import '../../../core/widgets/dune/dune_press.dart';
import '../../../core/widgets/dune/dune_refresh.dart';
import '../../../core/widgets/dune/dune_scene.dart';
import '../../../core/widgets/dune/dune_surface.dart';
import '../../../core/widgets/lift_segmented.dart';
import '../../../core/widgets/motion.dart';
import '../../transaction/widgets/payment_provider_picker.dart';
import '../../trend/models/monthly_trend.dart';
import '../controllers/report_controller.dart';
import '../services/payment_breakdown_service.dart';

/// Laporan bertema Dune (L24): donat pengeluaran per kategori yang bisa diketuk,
/// panel Masuk dan keluar, grafik harian (batang atau garis, bisa disusuri),
/// rincian kategori, metode pembayaran yang bisa dibuka, dan catatan lain.
/// Datanya sama dengan tampilan klasik (`ReportController`). Posisi mengikuti
/// prototipe (bingkai 390 × 844).
class DuneReportPage extends StatefulWidget {
  const DuneReportPage({super.key});

  @override
  State<DuneReportPage> createState() => _DuneReportPageState();
}

/// Gurun senja buram, lebih tinggi dari layar karena halamannya panjang.
const _scene = DuneScene(
  art: DuneArt.desertBlur,
  width: 520,
  dx: -65,
  dy: -250,
  stops: [0, 0.2, 0.5, 0.7],
  alphas: [0.55, 0.1, 0.45, 1],
  tintRgb: [24, 11, 5],
);

class _DuneReportPageState extends State<DuneReportPage> {
  ReportController get _controller => Get.find<ReportController>();

  int? _selected;
  bool _bars = true;
  int? _scrub;
  final Set<int> _closed = <int>{};
  final Set<int> _opened = <int>{};
  DateTime? _seenMonth;

  @override
  void initState() {
    super.initState();
    // Pilihan garis/batang bertahan antar buka, sama seperti di tema klasik.
    TrendStylePreference.loadAsLine().then((line) {
      if (mounted && line == _bars) setState(() => _bars = !line);
    });
  }

  bool _isCurrent(DateTime month) {
    final now = DateTime.now();
    return month.year == now.year && month.month == now.month;
  }

  void _shift(int delta) {
    AppHaptics.tick();
    final m = _controller.month.value;
    setState(() {
      _selected = null;
      _scrub = null;
    });
    _controller.loadMonth(DateTime(m.year, m.month + delta));
  }

  Future<void> _export() async {
    final error = await _controller.exportMonth();
    if (error != null) AppToast.show(title: error, kind: ToastKind.error);
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final inset = math.max(0.0, mq.viewPadding.top - 44);
    final tokens = DuneTokens.of(context);
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: 0,
            left: 0,
            width: mq.size.width,
            height: mq.size.height,
            child: const DuneBackdrop(scene: _scene),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 110 + inset,
            bottom: 0,
            child: ClipRect(child: Obx(() => _body(context, tokens))),
          ),
          Positioned(
            left: 8,
            top: 48 + inset,
            child: IconButton(
              tooltip: 'Kembali'.tr,
              onPressed: Get.back,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: Icon(DuneIcons.kembali, size: 22, color: tokens.text),
            ),
          ),
          Positioned(
            left: 62,
            top: 57 + inset,
            right: 70,
            child: Semantics(
              header: true,
              child: Text(
                'Laporan'.tr,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DuneText.title(context),
              ),
            ),
          ),
          Positioned(
            right: 20,
            top: 48 + inset,
            child: DuneIconButton(
              icon: DuneIcons.unduh,
              label: 'Ekspor laporan'.tr,
              onPressed: _export,
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, DuneTokens tokens) {
    final state = _controller.state.value;
    final month = _controller.month.value;
    if (_seenMonth != month) {
      _seenMonth = month;
      _closed.clear();
      _opened.clear();
    }
    final head = _MonthHead(
      month: month,
      canNext: !_isCurrent(month),
      onPrevious: () => _shift(-1),
      onNext: () => _shift(1),
    );
    switch (state.status) {
      case ResourceStatus.idle:
      case ResourceStatus.loading:
        return _Scroll(
          onRefresh: _controller.reload,
          children: [
            SizedBox(height: 388, child: Stack(children: [head])),
            _Panel(
              height: 347,
              title: 'Per hari'.tr,
              child: Padding(
                padding: const EdgeInsets.only(top: 22),
                child: DuneDayChart(
                  values: const [],
                  elapsed: 0,
                  bars: false,
                  waiting: true,
                  color: tokens.accent,
                  trackColor: tokens.hairline,
                  cursorColor: tokens.textMuted,
                  dotColor: tokens.text,
                ),
              ),
            ),
          ],
        );
      case ResourceStatus.empty:
      case ResourceStatus.error:
        return _Scroll(
          onRefresh: _controller.reload,
          children: [
            SizedBox(height: 388, child: Stack(children: [head])),
            _Panel(
              height: 150,
              title: 'Laporan'.tr,
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.status == ResourceStatus.error
                          ? (state.message ?? 'Gagal memuat laporan.'.tr)
                          : 'Belum ada transaksi pada bulan ini'.tr,
                      style: DuneText.body(
                        context,
                        size: 14,
                        weight: FontWeight.w400,
                        color: tokens.textSoft,
                      ),
                    ),
                    const SizedBox(height: 12),
                    DuneButton(
                      label: state.status == ResourceStatus.error
                          ? 'Coba lagi'.tr
                          : 'Muat ulang'.tr,
                      kind: DuneButtonKind.ghost,
                      onPressed: _controller.reload,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      case ResourceStatus.success:
        return _content(context, tokens, state.data!, month, head);
    }
  }

  Widget _content(
    BuildContext context,
    DuneTokens tokens,
    ReportData data,
    DateTime month,
    Widget head,
  ) {
    final summary = data.summary;
    final expense = summary.expense;
    final items = data.expensesByCategory;
    final slices = [
      for (final item in items)
        if (expense > 0)
          DuneDonutSlice(
            fraction: item.amount / expense,
            color: _sliceColor(tokens, item.colorValue),
          ),
    ];
    final selected = _selected != null && _selected! < items.length
        ? _selected
        : null;
    final trend = data.spendingTrend;
    final groups = data.paymentGroups;
    final showPayments = groups.any((g) => g.method != null);
    return _Scroll(
      onRefresh: _controller.reload,
      children: [
        SizedBox(
          height: 388,
          child: Stack(
            children: [
              head,
              Positioned(
                left: 0,
                right: 0,
                top: 75,
                child: Center(
                  child: DuneDonut(
                    slices: slices,
                    selected: selected,
                    onSelect: (i) => setState(() => _selected = i),
                    semanticLabel: 'Pengeluaran per kategori'.tr,
                    center: _DonutCenter(
                      label: selected == null
                          ? 'Total pengeluaran'.tr
                          : items[selected].name,
                      value: selected == null
                          ? formatIdr(expense)
                          : formatIdr(items[selected].amount),
                      hint: selected == null
                          ? (items.isEmpty ? '' : 'Ketuk potongan'.tr)
                          : '@percent% dari total'.trParams({
                              'percent':
                                  '${(items[selected].amount * 100 / math.max(1, expense)).round()}',
                            }),
                      valueColor: selected == null
                          ? tokens.text
                          : _sliceColor(tokens, items[selected].colorValue),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 24,
                right: 24,
                top: 341,
                child: _Insight(
                  data: data,
                  isCurrent: _isCurrent(month),
                ),
              ),
            ],
          ),
        ),
        _Panel(
          height: 218,
          title: 'Masuk dan keluar'.tr,
          child: _Flow(data: data),
        ),
        const SizedBox(height: 14),
        if (trend != null)
          _Panel(
            height: 347,
            title: 'Per hari'.tr,
            child: _Daily(
              trend: trend,
              bars: _bars,
              scrub: _scrub,
              onBars: (v) {
                setState(() => _bars = v);
                TrendStylePreference.saveAsLine(!v);
              },
              onScrub: (v) => setState(() => _scrub = v),
              month: month,
            ),
          ),
        if (trend != null) const SizedBox(height: 14),
        _Panel(
          title: 'Per kategori'.tr,
          titleHeight: 23,
          child: items.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    'Belum ada pengeluaran pada bulan ini.'.tr,
                    style: DuneText.body(
                      context,
                      size: 14,
                      weight: FontWeight.w400,
                      color: tokens.textSoft,
                    ),
                  ),
                )
              : Column(
                  children: [
                    for (var i = 0; i < items.length; i++)
                      _CategoryRow(
                        item: items[i],
                        total: expense,
                        first: i == 0,
                        dim: selected != null && selected != i,
                        onTap: () {
                          AppHaptics.tick();
                          setState(
                            () => _selected = _selected == i ? null : i,
                          );
                        },
                      ),
                  ],
                ),
        ),
        if (showPayments) ...[
          const SizedBox(height: 14),
          _Panel(
            title: 'Metode pembayaran'.tr,
            titleHeight: 25,
            child: Column(
              children: [
                for (var i = 0; i < groups.length; i++)
                  _PaymentRow(
                    group: groups[i],
                    total: expense,
                    first: i == 0,
                    index: i,
                    open: _isOpen(groups, i),
                    onToggle: () => setState(() {
                      if (_isOpen(groups, i)) {
                        _opened.remove(i);
                        _closed.add(i);
                      } else {
                        _closed.remove(i);
                        _opened.add(i);
                      }
                    }),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        _Panel(
          title: 'Catatan lain'.tr,
          titleHeight: 23,
          child: _Notes(data: data),
        ),
        const SizedBox(height: 40),
      ],
    );
  }

  /// Kelompok terbesar yang punya nama penyedia terbuka sejak awal; ketukan
  /// pengguna menimpa bawaannya.
  bool _isOpen(List<PaymentGroup> groups, int index) {
    if (_opened.contains(index)) return true;
    if (_closed.contains(index)) return false;
    final first = groups.indexWhere(
      (g) => g.providers.any((p) => p.provider != null),
    );
    return index == first;
  }
}

/// Warna potongan dan ikon kategori. Malam hari sedikit lebih terang dari
/// palet kategori supaya terbaca di atas gurun senja.
Color _sliceColor(DuneTokens tokens, int stored) {
  final base = DuneCategory.color(tokens, stored);
  if (tokens.isDay) return base;
  final hsl = HSLColor.fromColor(base);
  return hsl.withLightness((hsl.lightness + 0.07).clamp(0.0, 0.84)).toColor();
}

/// Daftar gulir dengan tanda tarik-muat ulang bulan/matahari.
class _Scroll extends StatelessWidget {
  const _Scroll({required this.children, required this.onRefresh});

  final List<Widget> children;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) => DuneRefresh(
    onRefresh: onRefresh,
    top: 4,
    child: ListView(
      physics: DuneRefresh.physics,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      children: children,
    ),
  );
}

/// Kepala bulan: panah, nama bulan dan tahun, rentang hari.
class _MonthHead extends StatelessWidget {
  const _MonthHead({
    required this.month,
    required this.canNext,
    required this.onPrevious,
    required this.onNext,
  });

  final DateTime month;
  final bool canNext;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final now = DateTime.now();
    final current = month.year == now.year && month.month == now.month;
    final lastDay = current ? now.day : DateTime(month.year, month.month + 1, 0).day;
    return SizedBox(
      height: 80,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 9,
            child: _Arrow(
              icon: DuneIcons.kembali,
              label: 'Bulan sebelumnya'.tr,
              onTap: onPrevious,
            ),
          ),
          Positioned(
            right: 0,
            top: 9,
            child: _Arrow(
              icon: DuneIcons.kanan,
              label: 'Bulan berikutnya'.tr,
              onTap: canNext ? onNext : null,
            ),
          ),
          Positioned(
            left: 60,
            right: 60,
            top: 4,
            child: Column(
              children: [
                SizedBox(
                  height: 25,
                  child: RollingText(
                    '${AppLanguage.monthLong(month.month)} ${month.year}',
                    style: DuneText.title(context, size: 18),
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  '1 sampai @day @month'.trParams({
                    'day': '$lastDay',
                    'month': AppLanguage.monthShort(month.month),
                  }),
                  style: DuneText.body(
                    context,
                    size: 12.5,
                    weight: FontWeight.w400,
                    color: tokens.isDay
                        ? const Color(0xFF533B29)
                        : const Color(0xFFFFF6E6),
                    height: 1.5,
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

class _Arrow extends StatelessWidget {
  const _Arrow({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      child: DunePress(
        onTap: onTap,
        child: Opacity(
          opacity: onTap == null ? 0.35 : 1,
          child: SizedBox.square(
            dimension: 44,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tokens.isDay
                    ? const Color(0x14000000)
                    : const Color(0x14FFE2BA),
              ),
              child: Icon(icon, size: 20, color: tokens.text),
            ),
          ),
        ),
      ),
    );
  }
}

class _DonutCenter extends StatelessWidget {
  const _DonutCenter({
    required this.label,
    required this.value,
    required this.hint,
    required this.valueColor,
  });

  final String label;
  final String value;
  final String hint;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 36),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DuneText.body(
              context,
              size: 13,
              weight: FontWeight.w400,
              color: tokens.textMuted,
              height: 1.55,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: RollingText(
              value,
              style: DuneText.body(
                context,
                size: 26,
                weight: FontWeight.w600,
                color: valueColor,
                height: 1.2,
              ).copyWith(letterSpacing: -0.8),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            hint,
            style: DuneText.body(
              context,
              size: 13,
              weight: FontWeight.w400,
              color: tokens.textSoft,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }
}

/// Kalimat perbandingan dengan awalnya (Turun 12%) tebal dan berwarna air.
class _Insight extends StatelessWidget {
  const _Insight({required this.data, required this.isCurrent});

  final ReportData data;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final water = tokens.isDay
        ? const Color(0xFF124A70)
        : const Color(0xFF8FD0F6);
    final plain = DuneText.body(
      context,
      size: 15,
      weight: FontWeight.w400,
      color: tokens.textSoft,
      height: 1.55,
    );
    final change = data.expenseChange;
    final neutral =
        data.isEmpty || data.previousExpense <= 0 || change.abs() < 0.005;
    if (neutral) {
      final text = data.isEmpty
          ? 'Belum ada transaksi pada bulan ini'.tr
          : data.previousExpense <= 0
          ? 'Belum ada pengeluaran bulan lalu sebagai pembanding.'.tr
          : (isCurrent
                ? 'Pengeluaran sama dengan periode yang sama bulan lalu.'.tr
                : 'Pengeluaran sama dengan bulan lalu.'.tr);
      return FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(text, textAlign: TextAlign.center, style: plain),
      );
    }
    final percent = '${(change.abs() * 100).round()}';
    final down = change < 0;
    final lead = (down ? 'Turun @percent%' : 'Naik @percent%').trParams({
      'percent': percent,
    });
    final rest = (isCurrent
            ? 'dari periode yang sama bulan lalu'
            : 'dari bulan lalu')
        .tr;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return AnimatedSwitcher(
      // Kalimat lama memudar habis dulu, baru kalimat baru muncul (W20 tren).
      duration: still ? Duration.zero : const Duration(milliseconds: 360),
      switchOutCurve: const Interval(0, 0.5),
      switchInCurve: const Interval(0.5, 1),
      child: FittedBox(
        key: ValueKey('$lead|$rest'),
        fit: BoxFit.scaleDown,
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: lead,
                style: plain.copyWith(
                  fontWeight: FontWeight.w700,
                  color: down ? water : tokens.accent,
                ),
              ),
              TextSpan(text: ' $rest'),
            ],
          ),
          textAlign: TextAlign.center,
          style: plain,
        ),
      ),
    );
  }
}

/// Panel kaca: judul 16/700 lalu isi. Tinggi bisa dikunci ([height]) supaya
/// pas dengan prototipe, atau mengikuti isi.
class _Panel extends StatelessWidget {
  const _Panel({
    required this.title,
    required this.child,
    this.height,
    this.titleHeight = 25,
  });

  final String title;
  final Widget child;
  final double? height;
  final double titleHeight;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final fill = tokens.isDay ? null : const Color(0x9E1F120B);
    final panel = DunePanel(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: titleHeight,
            child: Semantics(
              header: true,
              child: Text(
                title,
                maxLines: 1,
                style: DuneText.body(
                  context,
                  size: 16,
                  weight: FontWeight.w700,
                  height: 1.5,
                ),
              ),
            ),
          ),
          if (height != null) Expanded(child: child) else child,
        ],
      ),
    );
    final sized = height == null
        ? panel
        : SizedBox(height: height, child: panel);
    return fill == null
        ? sized
        : DecoratedBox(
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(24),
            ),
            child: sized,
          );
  }
}

/// Isi panel Masuk dan keluar.
class _Flow extends StatelessWidget {
  const _Flow({required this.data});

  final ReportData data;

  String _tag(int now, int before, {required bool income}) {
    if (before <= 0) return '';
    final change = (now - before) / before;
    if (change.abs() < 0.005) return '';
    final percent = '${(change.abs() * 100).round()}';
    return (change > 0 ? 'naik @percent%' : 'turun @percent%').trParams({
      'percent': percent,
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final income = data.summary.income;
    final expense = data.summary.expense;
    final peak = math.max(1, math.max(income, expense));
    final water = tokens.isDay
        ? const Color(0xFF124A70)
        : const Color(0xFF8FD0F6);
    final remaining = income - expense;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),
        _FlowRow(
          label: 'Pemasukan'.tr,
          amount: formatIdr(income),
          tag: _tag(income, data.previousIncome, income: true),
          tagColor: water,
        ),
        const SizedBox(height: 6),
        _FlowBar(
          fraction: income / peak,
          from: tokens.isDay ? const Color(0xFF2E6F98) : const Color(0xFF2F6F9C),
          to: tokens.isDay ? const Color(0xFF0E4672) : const Color(0xFF7CC8F4),
        ),
        const SizedBox(height: 14),
        _FlowRow(
          label: 'Pengeluaran'.tr,
          amount: formatIdr(expense),
          tag: _tag(expense, data.previousExpense, income: false),
          tagColor: water,
        ),
        const SizedBox(height: 6),
        _FlowBar(
          fraction: expense / peak,
          from: tokens.isDay ? const Color(0xFF9E4C1C) : const Color(0xFFA9531C),
          to: tokens.isDay ? const Color(0xFF7A3410) : tokens.accent,
          delay: const Duration(milliseconds: 90),
        ),
        const SizedBox(height: 14),
        if (income > 0 && remaining >= 0)
          _Remaining(
            amount: formatIdr(remaining),
            percent: ((remaining * 100) / income).round(),
          )
        else
          SizedBox(
            height: 22,
            child: Text(
              remaining < 0
                  ? 'Pengeluaran melebihi pemasukan @amount.'.trParams({
                      'amount': formatIdr(-remaining),
                    })
                  : 'Belum ada pemasukan bulan ini'.tr,
              style: DuneText.body(
                context,
                size: 14,
                weight: FontWeight.w400,
                color: tokens.textSoft,
                height: 1.55,
              ),
            ),
          ),
      ],
    );
  }
}

class _FlowRow extends StatelessWidget {
  const _FlowRow({
    required this.label,
    required this.amount,
    required this.tag,
    required this.tagColor,
  });

  final String label;
  final String amount;
  final String tag;
  final Color tagColor;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return SizedBox(
      height: 22,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            label,
            style: DuneText.body(
              context,
              size: 14,
              weight: FontWeight.w400,
              color: tokens.textSoft,
              height: 1.55,
            ),
          ),
          // Angka dan tag mengecil bila ruang tidak cukup (teks besar, layar
          // sempit) alih-alih meluap.
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      amount,
                      style: DuneText.body(
                        context,
                        size: 14,
                        weight: FontWeight.w700,
                        height: 1.55,
                      ),
                    ),
                    if (tag.isNotEmpty) ...[
                      const SizedBox(width: 10),
                      Text(
                        tag,
                        style: DuneText.body(
                          context,
                          size: 12.5,
                          weight: FontWeight.w600,
                          color: tagColor,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Mengisi dari nol ke [fraction] dengan pegas berat saat pertama tampil, dan
/// bergeser dengan pegas yang sama bila [fraction] berubah.
class _SpringFill extends StatefulWidget {
  const _SpringFill({
    required this.fraction,
    required this.builder,
    this.delay = Duration.zero,
  });

  final double fraction;
  final Widget Function(BuildContext context, double value) builder;

  /// Jeda sebelum mulai mengisi, supaya deretan batang terisi berurutan.
  final Duration delay;

  @override
  State<_SpringFill> createState() => _SpringFillState();
}

class _SpringFillState extends State<_SpringFill> {
  bool _go = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.delay == Duration.zero) {
        setState(() => _go = true);
      } else {
        _timer = Timer(widget.delay, () {
          if (mounted) setState(() => _go = true);
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Gerak dimatikan: batang langsung penuh sesuai nilainya.
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return DuneSpringBuilder(
      target: _go || still ? widget.fraction : 0,
      initial: still ? widget.fraction : 0,
      spring: DuneSprings.berat,
      builder: (context, value, _) => widget.builder(context, value),
    );
  }
}

class _FlowBar extends StatelessWidget {
  const _FlowBar({
    required this.fraction,
    required this.from,
    required this.to,
    this.delay = Duration.zero,
  });

  final double fraction;
  final Color from;
  final Color to;
  final Duration delay;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 16,
    child: _SpringFill(
      fraction: fraction.clamp(0.0, 1.0),
      delay: delay,
      builder: (context, value) => _FillBar(
        value: value,
        radius: 8,
        minFraction: 0.02,
        from: from,
        to: to,
      ),
    ),
  );
}

/// Batang terisi yang digambar langsung: isinya tumbuh tanpa mengubah ukuran
/// widget, jadi tidak memicu tata letak ulang, dan ujungnya tetap bulat.
class _FillBar extends StatelessWidget {
  const _FillBar({
    required this.value,
    required this.radius,
    required this.from,
    required this.to,
    this.track,
    this.minFraction = 0,
  });

  final double value;
  final double radius;
  final Color from;
  final Color to;
  final Color? track;
  final double minFraction;

  @override
  Widget build(BuildContext context) => SizedBox.expand(
    child: CustomPaint(
      painter: _FillBarPainter(
        value: value.clamp(minFraction, 1.0).toDouble(),
        radius: radius,
        from: from,
        to: to,
        track: track,
      ),
    ),
  );
}

class _FillBarPainter extends CustomPainter {
  const _FillBarPainter({
    required this.value,
    required this.radius,
    required this.from,
    required this.to,
    required this.track,
  });

  final double value;
  final double radius;
  final Color from;
  final Color to;
  final Color? track;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Radius.circular(radius);
    if (track != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Offset.zero & size, r),
        Paint()..color = track!,
      );
    }
    final fill = Rect.fromLTWH(0, 0, size.width * value, size.height);
    canvas.drawRRect(
      RRect.fromRectAndRadius(fill, r),
      Paint()
        ..shader = LinearGradient(colors: [from, to]).createShader(fill),
    );
  }

  @override
  bool shouldRepaint(_FillBarPainter old) =>
      old.value != value ||
      old.radius != radius ||
      old.from != from ||
      old.to != to ||
      old.track != track;
}

class _Remaining extends StatelessWidget {
  const _Remaining({required this.amount, required this.percent});

  final String amount;
  final int percent;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final full = 'Tersisa @amount, atau @percent% dari pemasukan.'.trParams({
      'amount': amount,
      'percent': '$percent',
    });
    final at = full.indexOf(amount);
    final base = DuneText.body(
      context,
      size: 14,
      weight: FontWeight.w400,
      color: tokens.textSoft,
      height: 1.55,
    );
    return SizedBox(
      height: 22,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: at < 0
            ? Text(full, style: base)
            : Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: full.substring(0, at)),
                    TextSpan(
                      text: amount,
                      style: base.copyWith(
                        fontWeight: FontWeight.w700,
                        color: tokens.text,
                      ),
                    ),
                    TextSpan(text: full.substring(at + amount.length)),
                  ],
                ),
                style: base,
              ),
      ),
    );
  }
}

/// Isi panel Per hari: tertinggi, grafik, sumbu, lensa Batang/Garis.
class _Daily extends StatelessWidget {
  const _Daily({
    required this.trend,
    required this.bars,
    required this.scrub,
    required this.onBars,
    required this.onScrub,
    required this.month,
  });

  final MonthlyTrend trend;
  final bool bars;
  final int? scrub;
  final ValueChanged<bool> onBars;
  final ValueChanged<int?> onScrub;
  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final values = trend.daily;
    final elapsed = trend.elapsedDays;
    final peakIndex = trend.peakIndex;
    final monthShort = AppLanguage.monthShort(month.month);
    final shownIndex = scrub ?? peakIndex;
    final label = scrub != null
        ? '@day @month'.trParams({'day': '${scrub! + 1}', 'month': monthShort})
        : (peakIndex == null
              ? 'Belum ada pengeluaran'.tr
              : 'Tertinggi @day @month'.trParams({
                  'day': '${peakIndex + 1}',
                  'month': monthShort,
                }));
    final amount = shownIndex == null ? 0 : values[shownIndex];
    final thumb = tokens.isDay ? const Color(0xF2FFFFFF) : tokens.glassTop;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 6),
        SizedBox(
          height: 22,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DuneText.body(
                    context,
                    size: 14,
                    weight: FontWeight.w400,
                    color: tokens.textSoft,
                    height: 1.55,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (shownIndex != null)
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: RollingText(
                      formatIdr(amount),
                      style: DuneText.body(
                        context,
                        size: 16,
                        weight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        DuneDayChart(
          values: values,
          elapsed: elapsed,
          bars: bars,
          color: tokens.accent,
          trackColor: tokens.hairline,
          cursorColor: tokens.textMuted,
          dotColor: tokens.text,
          onScrub: onScrub,
          semanticLabel:
              '${trendSummary(trend)} ${'Seret untuk menyusuri tanggal.'.tr}',
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 19,
          child: Row(
            children: [
              Text('1', style: _axis(context, tokens)),
              Expanded(
                child: Center(
                  child: Text(
                    'Rata-rata @amount'.trParams({
                      'amount': formatIdr(trend.average.round()),
                    }),
                    style: _axis(context, tokens),
                  ),
                ),
              ),
              Text('${values.length}', style: _axis(context, tokens)),
            ],
          ),
        ),
        const SizedBox(height: 13),
        SizedBox(
          height: 50,
          child: LiftSegmented<bool>(
            selected: bars,
            onChanged: onBars,
            padding: 4,
            containerRadius: 25,
            containerBorderColor: tokens.panelRim,
            thumbRadius: 21,
            thumbBorderColor: tokens.panelRim,
            minHeight: 42,
            verticalPadding: 0,
            labelSize: 14,
            activeLabelColor: tokens.text,
            inactiveLabelColor: tokens.textSoft,
            activeWeight: FontWeight.w800,
            inactiveWeight: FontWeight.w600,
            segments: [
              LiftSegment(value: true, label: 'Batang'.tr, color: thumb),
              LiftSegment(value: false, label: 'Garis'.tr, color: thumb),
            ],
          ),
        ),
      ],
    );
  }

  TextStyle _axis(BuildContext context, DuneTokens tokens) => DuneText.body(
    context,
    size: 12,
    weight: FontWeight.w400,
    color: tokens.textMuted,
    height: 1.55,
  );
}

/// Lingkaran 40 berisi ikon, dipakai tiap baris panel.
class _Disc extends StatelessWidget {
  const _Disc({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 40,
    child: DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.18),
      ),
      child: Icon(icon, size: 20, color: color),
    ),
  );
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 1,
    width: double.infinity,
    child: ColoredBox(
      color: DuneTokens.of(context).text.withValues(alpha: 0.16),
    ),
  );
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.item,
    required this.total,
    required this.first,
    required this.dim,
    required this.onTap,
  });

  final ReportCategoryTotal item;
  final int total;
  final bool first;
  final bool dim;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final color = _sliceColor(tokens, item.colorValue);
    final share = total <= 0 ? 0 : (item.amount * 100 / total).round();
    return Semantics(
      button: true,
      label: '@name, @amount, @percent% dari pengeluaran'.trParams({
        'name': item.name,
        'amount': formatIdr(item.amount),
        'percent': '$share',
      }),
      excludeSemantics: true,
      child: DunePress(
        onTap: onTap,
        pressedScale: 0.98,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: dim ? 0.5 : 1,
          child: Column(
            children: [
              if (!first) const _Divider(),
              ConstrainedBox(
                constraints: BoxConstraints(minHeight: first ? 70 : 69),
                child: Row(
                  children: [
                    _Disc(icon: DuneCategory.icon(item.iconKey), color: color),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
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
                            '@percent% dari pengeluaran'.trParams({
                              'percent': '$share',
                            }),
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
                    const SizedBox(width: 8),
                    Text(
                      formatIdr(item.amount),
                      style: DuneText.body(
                        context,
                        size: 15,
                        weight: FontWeight.w600,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

IconData _methodIcon(PaymentMethod? method) => switch (method) {
  PaymentMethod.eWallet => LucideIcons.wallet300,
  PaymentMethod.qris => LucideIcons.qrCode300,
  PaymentMethod.bankTransfer => LucideIcons.arrowLeftRight300,
  PaymentMethod.cash => LucideIcons.banknote300,
  PaymentMethod.debitCard || PaymentMethod.creditCard => LucideIcons.creditCard300,
  PaymentMethod.other => LucideIcons.ellipsis300,
  null => LucideIcons.circleQuestionMark300,
};

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({
    required this.group,
    required this.total,
    required this.first,
    required this.index,
    required this.open,
    required this.onToggle,
  });

  final PaymentGroup group;
  final int total;
  final bool first;
  final int index;
  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final share = total <= 0 ? 0.0 : group.total / total;
    final named = [
      for (final p in group.providers)
        if (p.provider != null) p,
    ];
    final expandable = named.isNotEmpty;
    final label = paymentLabel(group.method, null).tr;
    final row = SizedBox(
      height: 88,
      child: Row(
        children: [
          _Disc(icon: _methodIcon(group.method), color: tokens.accent),
          const SizedBox(width: 13),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 23,
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: DuneText.body(
                              context,
                              size: 15,
                              weight: FontWeight.w600,
                              height: 1.5,
                            ),
                          ),
                        ),
                        Text(
                          formatIdr(group.total),
                          style: DuneText.body(
                            context,
                            size: 15,
                            weight: FontWeight.w600,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 7),
                  _MiniBar(
                    fraction: share,
                    color: tokens.accent,
                    delay: Duration(milliseconds: 90 * index),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 20,
                    child: Row(
                      children: [
                        Text(
                          '@count catatan'.trParams({'count': '${group.count}'}),
                          style: _soft(context, tokens),
                        ),
                        const Spacer(),
                        Text('${(share * 100).round()}%', style: _soft(context, tokens)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: 24,
            child: expandable
                ? AnimatedRotation(
                    turns: open ? 0.25 : 0,
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOutCubic,
                    child: Icon(
                      DuneIcons.kanan,
                      size: 17,
                      color: tokens.textSoft,
                    ),
                  )
                : null,
          ),
        ],
      ),
    );
    return Column(
      children: [
        if (!first) const _Divider(),
        if (expandable)
          Semantics(
            button: true,
            expanded: open,
            label: label,
            child: DunePress(onTap: onToggle, pressedScale: 0.99, child: row),
          )
        else
          row,
        AnimatedSize(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: open && expandable
              ? Padding(
                  padding: const EdgeInsets.only(top: 9, bottom: 3),
                  child: Column(
                    children: [for (final p in named) _ProviderRow(p: p)],
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  TextStyle _soft(BuildContext context, DuneTokens tokens) => DuneText.body(
    context,
    size: 13,
    weight: FontWeight.w400,
    color: tokens.isDay ? const Color(0xFF533B29) : const Color(0xFFBFA789),
    height: 1.5,
  );
}

class _ProviderRow extends StatelessWidget {
  const _ProviderRow({required this.p});

  final ({String? provider, int count, int total}) p;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final name = PaymentProvider.label(p.provider!);
    final known = PaymentProvider.byKey(p.provider);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 38),
      child: Row(
        children: [
          const SizedBox(width: 6),
          ProviderLogo(name: name, asset: known?.logoAsset, size: 28),
          const SizedBox(width: 19),
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DuneText.body(
                      context,
                      size: 14,
                      weight: FontWeight.w600,
                      height: 1.55,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                  '@count catatan'.trParams({'count': '${p.count}'}),
                  maxLines: 1,
                  overflow: TextOverflow.fade,
                  softWrap: false,
                  style: DuneText.body(
                    context,
                    size: 13,
                    weight: FontWeight.w400,
                    color: tokens.isDay
                        ? const Color(0xFF533B29)
                        : const Color(0xFFBFA789),
                    height: 1.5,
                  ),
                  ),
                ),
              ],
            ),
          ),
          Text(
            formatIdr(p.total),
            style: DuneText.body(
              context,
              size: 14,
              weight: FontWeight.w600,
              height: 1.55,
            ),
          ),
          const SizedBox(width: 24),
        ],
      ),
    );
  }
}

class _MiniBar extends StatelessWidget {
  const _MiniBar({
    required this.fraction,
    required this.color,
    this.delay = Duration.zero,
  });

  final double fraction;
  final Color color;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return SizedBox(
      height: 6,
      child: _SpringFill(
        fraction: fraction.clamp(0.0, 1.0),
        delay: delay,
        builder: (context, value) => _FillBar(
          value: value,
          radius: 3,
          minFraction: 0.03,
          from: color,
          to: color,
          track: tokens.panelRim.withValues(alpha: 0.5),
        ),
      ),
    );
  }
}

/// Isi panel Catatan lain: sisa anggaran dan tempat paling sering dikunjungi.
class _Notes extends StatelessWidget {
  const _Notes({required this.data});

  final ReportData data;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final remaining = data.summary.remainingBudget;
    final rows = <Widget>[];
    if (remaining != null) {
      final used = data.summary.expense;
      final budget = used + remaining;
      final percent = budget <= 0 ? 0 : (used * 100 / budget).round();
      rows.add(
        _NoteRow(
          icon: DuneIcons.anggaran,
          title: 'Sisa anggaran'.tr,
          sub: '@percent% sudah terpakai'.trParams({'percent': '$percent'}),
          value: formatIdr(remaining),
          negative: remaining < 0,
        ),
      );
    }
    if (data.topMerchant != null) {
      rows.add(
        _NoteRow(
          icon: DuneIcons.belanja,
          title: 'Paling sering dikunjungi'.tr,
          sub: data.topMerchant!,
          value: '@count kali'.trParams({'count': '${data.topMerchantCount}'}),
          negative: false,
        ),
      );
    }
    if (rows.isEmpty) {
      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(
            'Belum ada catatan lain.'.tr,
            style: DuneText.body(
              context,
              size: 14,
              weight: FontWeight.w400,
              color: tokens.textSoft,
            ),
          ),
        ),
      );
    }
    return Column(
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) const _Divider(),
          rows[i],
        ],
      ],
    );
  }
}

class _NoteRow extends StatelessWidget {
  const _NoteRow({
    required this.icon,
    required this.title,
    required this.sub,
    required this.value,
    required this.negative,
  });

  final IconData icon;
  final String title;
  final String sub;
  final String value;
  final bool negative;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return SizedBox(
      height: 70,
      child: Row(
        children: [
          _Disc(icon: icon, color: tokens.textSoft),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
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
                  sub,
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
          const SizedBox(width: 8),
          Text(
            value,
            style: DuneText.body(
              context,
              size: 15,
              weight: FontWeight.w600,
              color: negative ? tokens.danger : tokens.text,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
