import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/dune/dune_assets.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_frames.dart';
import '../../../core/widgets/dune/dune_surface.dart';
import '../../../core/widgets/dune/dune_vessel.dart';
import '../../medals/widgets/dune_foil.dart';
import '../services/recap_calculation_service.dart';
import '../services/recap_data_loader.dart';
import 'dune_monthly_story.dart';
import 'dune_story_kit.dart';
import 'recap_widgets.dart';
import 'story_share.dart';

/// Data bersama kartu Rekap tahunan bertema Dune.
class YearCardData {
  YearCardData({required this.recap, required this.data, DateTime? now})
    : now = now ?? DateTime.now();

  final YearlyRecap recap;
  final RecapData data;
  final DateTime now;

  int get year => recap.year;

  /// Tahun berjalan: kata "sejauh ini" dan pembaruan 31 Desember berlaku.
  bool get soFar => year == now.year;

  /// Bulan yang belum dijalani di tahun berjalan.
  bool futureMonth(int index) => soFar && index + 1 > now.month;

  /// Dua bulan terberat, urut dari yang terberat.
  List<int> get heaviest {
    final order = [
      for (var i = 0; i < 12; i++)
        if (recap.months[i].spent > 0) i,
    ]..sort((a, b) => recap.months[b].spent.compareTo(recap.months[a].spent));
    return order.take(2).map((i) => i + 1).toList();
  }
}

/// Ringkasan teks belanja 12 bulan untuk pembaca layar.
String _monthsLabel(List<MonthlyRecap> months, List<String> names) {
  final items = [
    for (var i = 0; i < months.length; i++)
      if (months[i].spent > 0) '${names[i]} ${formatIdr(months[i].spent)}',
  ];
  if (items.isEmpty) return 'Belum ada belanja yang tercatat.'.tr;
  return 'Belanja per bulan: @items.'.trParams({
    'items': StoryChart.join(items),
  });
}

Widget _backdrop(
  BuildContext context, {
  required DuneArt art,
  required double x,
  required double y,
  required double w,
  required double h,
  List<double> stops = const [0, 1],
  List<Color>? night,
  List<Color>? day,
  bool? isDay,
}) => duneBackdrop(
  context,
  art: art,
  x: x,
  y: y,
  w: w,
  h: h,
  stops: stops,
  night: night,
  day: day,
  isDay: isDay,
);

/// Sampul tahun (L40): dua belas bulan sebagai bulan yang melingkar, besarnya
/// menurut pengeluaran.
class DuneYearCover extends StatelessWidget {
  const DuneYearCover({super.key, required this.card});

  final YearCardData card;

  static const _cx = 195.0;
  static const _cy = 330.0;
  static const _r = 128.0;

  @override
  Widget build(BuildContext context) {
    final m = StoryMetrics.of(context);
    final ink = StoryInk.of(context);
    final recap = card.recap;
    final spends = [for (final mo in recap.months) mo.spent];
    final positive = spends.where((v) => v > 0).toList();
    final lo = positive.isEmpty ? 0 : positive.reduce(math.min);
    final hi = positive.isEmpty ? 0 : positive.reduce(math.max);
    double sizeOf(int v) {
      if (v <= 0) return 16;
      if (hi == lo) return 38;
      return 23 + (v - lo) / (hi - lo) * 30;
    }

    final top = card.heaviest;
    final names = recapMonthShort;
    final labelColor = ink.isDay
        ? const Color(0xFF432E1E)
        : const Color(0xFFC9C3CF);
    final sentence = top.length >= 2
        ? 'Makin besar bulannya, makin banyak yang keluar. @a dan @b paling berat.'
              .trParams({
                'a': recapMonthNames[top[0] - 1],
                'b': recapMonthNames[top[1] - 1],
              })
        : 'Makin besar bulannya, makin banyak yang keluar.'.tr;
    return Stack(
      fit: StackFit.expand,
      children: [
        _backdrop(
          context,
          art: DuneArt.desertNight,
          x: -40,
          y: 0,
          w: 470,
          h: 1019,
          stops: const [0, 0.55, 1],
          night: const [
            Color(0x1A000000),
            Color(0x00000000),
            Color(0x66140A04),
          ],
          day: const [Color(0x00000000), Color(0x00000000), Color(0x00000000)],
        ),
        m.at(
          x: _cx - _r,
          y: _cy - _r,
          w: _r * 2,
          h: _r * 2,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: (ink.isDay ? Colors.black : Colors.white).withValues(
                  alpha: 0.12,
                ),
              ),
            ),
          ),
        ),
        m.at(
          x: 95,
          y: 296,
          w: 200,
          h: 66,
          child: DuneRollNumber(
            '${recap.year}',
            style: ink.body(
              context,
              size: 66,
              weight: FontWeight.w700,
              lineHeight: 66,
            ),
          ),
        ),
        Positioned.fill(
          child: StoryChart(
            label: _monthsLabel(recap.months, recapMonthNames),
            child: Stack(
              children: [
                for (var i = 0; i < 12; i++)
                  _moon(
                    context,
                    m,
                    ink,
                    i,
                    sizeOf(spends[i]),
                    top,
                    names,
                    labelColor,
                  ),
              ],
            ),
          ),
        ),
        m.at(
          x: 24,
          y: 562,
          w: 342,
          child: DuneWords(
            card.soFar
                ? 'Dua belas bulan,\nsejauh ini'.tr
                : 'Dua belas bulan,\nsatu tahun penuh'.tr,
            style: ink.body(
              context,
              size: 40,
              weight: FontWeight.w700,
              lineHeight: 44,
            ),
          ),
        ),
        m.at(
          x: 24,
          y: 664,
          w: 320,
          child: Text(
            sentence,
            style: ink.body(
              context,
              size: 16,
              color: ink.isDay ? ink.soft : const Color(0xFFCFC8D4),
              lineHeight: 24,
            ),
          ),
        ),
        m.at(
          x: 24,
          y: 735,
          w: 342,
          child: DuneTally(
            count: recap.activeMonths,
            color: ink.text,
            height: 26,
          ),
        ),
      ],
    );
  }

  Widget _moon(
    BuildContext context,
    StoryMetrics m,
    StoryInk ink,
    int i,
    double size,
    List<int> top,
    List<String> names,
    Color labelColor,
  ) {
    final angle = (-90 + 30.0 * i) * math.pi / 180;
    final cx = _cx + _r * math.cos(angle);
    final cy = _cy + _r * math.sin(angle);
    final lx = _cx + 163 * math.cos(angle);
    final ly = _cy + 163 * math.sin(angle);
    final hot = top.contains(i + 1);
    final future = card.futureMonth(i);
    final warm = ink.isDay ? const Color(0xFF7C3806) : const Color(0xFFFFC47C);
    return StoryProgress(
      delay: Duration(milliseconds: 40 * i),
      builder: (context, t) {
        final p = t.clamp(0.0, 1.0);
        return Stack(
          children: [
            m.at(
              x: cx - size / 2,
              y: cy - size / 2,
              w: size,
              h: size,
              child: Opacity(
                opacity: (future ? 0.3 : 1) * p,
                child: Transform.scale(
                  scale: 0.6 + 0.4 * p,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: hot
                          ? [
                              BoxShadow(
                                color: const Color(
                                  0xFFF0883A,
                                ).withValues(alpha: 0.7),
                                blurRadius: 18,
                              ),
                            ]
                          : null,
                    ),
                    child: ClipOval(
                      child: ColorFiltered(
                        colorFilter: hot
                            ? const ColorFilter.mode(
                                Color(0xFFFFB040),
                                BlendMode.modulate,
                              )
                            : ColorFilter.mode(
                                ink.isDay
                                    ? const Color(0xFFFFF0D8)
                                    : const Color(0xFFFFFFFF),
                                BlendMode.modulate,
                              ),
                        child: const DuneImage(
                          DuneArt.moonLargeFull,
                          isDay: false,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            m.at(
              x: lx - 18,
              y: ly - 9.5,
              w: 36,
              h: 19,
              child: Opacity(
                opacity: (future ? 0.4 : 1) * p,
                child: Text(
                  names[i],
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: ink.body(
                    context,
                    size: 12.5,
                    weight: FontWeight.w600,
                    lineHeight: 19,
                    color: hot ? warm : labelColor,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Masuk dan keluar (L41): bejana air untuk yang masuk, jam pasir untuk yang
/// keluar, lalu sisanya yang disimpan.
class DuneYearFlow extends StatelessWidget {
  const DuneYearFlow({super.key, required this.card});

  final YearCardData card;

  @override
  Widget build(BuildContext context) {
    final m = StoryMetrics.of(context);
    final ink = StoryInk.of(context);
    final recap = card.recap;
    final income = recap.totalIncome;
    final spent = recap.totalSpent;
    final net = recap.net;
    final spentShare = income <= 0 ? 0.0 : (spent / income).clamp(0.0, 1.0);
    final keptPct = income <= 0 ? 0 : (net * 100 / income).round();
    final cool = ink.isDay ? const Color(0xFF124A70) : const Color(0xFFA9DBF8);
    final warm = ink.isDay ? const Color(0xFF8A3A06) : const Color(0xFFFFC47C);
    return Stack(
      fit: StackFit.expand,
      children: [
        _backdrop(
          context,
          art: DuneArt.desert,
          x: -30,
          y: -60,
          w: 450,
          h: 975,
          stops: const [0, 0.5, 0.8, 1],
          night: const [
            Color(0x66140A04),
            Color(0x00140A04),
            Color(0x4D140A04),
            Color(0xE6140A04),
          ],
          day: const [
            Color(0x33FFF3DC),
            Color(0x00FFF3DC),
            Color(0x00FFF3DC),
            Color(0x33E8C890),
          ],
        ),
        m.at(
          x: 16,
          y: 138,
          w: 176,
          h: 300,
          child: DuneVessel(
            value: income > 0 ? 1 : 0,
            initial: 0,
            width: 176,
            rippleOnEnter: true,
          ),
        ),
        m.at(
          x: 198,
          y: 138,
          w: 176,
          h: 300,
          child: DuneFrames.hourglass(
            value: spentShare,
            width: 176,
            semanticLabel: null,
          ),
        ),
        _amount(
          context,
          m,
          ink,
          12,
          'Masuk'.tr,
          formatCompactIdr(income),
          cool,
        ),
        _amount(
          context,
          m,
          ink,
          195,
          'Keluar'.tr,
          formatCompactIdr(spent),
          warm,
        ),
        m.at(
          x: 24,
          y: 574,
          w: 342,
          h: 16,
          child: StoryProgress(
            builder: (context, t) {
              final p = t.clamp(0.0, 1.0);
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: math.max(1, (spentShare * 1000 * p).round()),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.horizontal(
                          left: Radius.circular(8),
                        ),
                        gradient: const LinearGradient(
                          colors: [Color(0xFFF2A55A), Color(0xFFE8862F)],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 3),
                  Expanded(
                    flex: math.max(1, ((1 - spentShare) * 1000 * p).round()),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.horizontal(
                          right: Radius.circular(8),
                        ),
                        gradient: const LinearGradient(
                          colors: [Color(0xFF8FD0F6), Color(0xFF6FBDEB)],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        m.at(
          x: 24,
          y: 620,
          w: 342,
          child: DuneWords(
            net >= 0
                ? 'Kamu menyimpan'.tr
                : 'Pengeluaranmu melebihi pemasukan sebesar'.tr,
            style: ink.body(
              context,
              size: 30,
              weight: FontWeight.w700,
              lineHeight: 33,
            ),
          ),
        ),
        m.at(
          x: 24,
          y: 653,
          w: 342,
          h: 33,
          child: DuneRollNumber(
            formatIdr(net.abs()),
            style: ink.body(
              context,
              size: 30,
              weight: FontWeight.w700,
              lineHeight: 33,
              color: cool,
            ),
          ),
        ),
        m.at(
          x: 24,
          y: 696,
          w: 342,
          child: Text(
            income <= 0
                ? 'Belum ada pemasukan tercatat tahun ini.'.tr
                : net >= 0
                ? '@pct% dari semua yang masuk tahun ini.'.trParams({
                    'pct': '$keptPct',
                  })
                : 'Tahun berikutnya bisa dimulai dari awal.'.tr,
            style: ink.body(context, size: 16, color: ink.soft, lineHeight: 24),
          ),
        ),
      ],
    );
  }

  Widget _amount(
    BuildContext context,
    StoryMetrics m,
    StoryInk ink,
    double x,
    String label,
    String value,
    Color color,
  ) => Stack(
    children: [
      m.at(
        x: x,
        y: 462,
        w: 183,
        h: 23,
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: ink.body(context, size: 15, color: ink.soft, lineHeight: 23),
        ),
      ),
      m.at(
        x: x,
        y: 487,
        w: 183,
        h: 40,
        child: Center(
          child: DuneRollNumber(
            value,
            style: ink.body(
              context,
              size: 38,
              weight: FontWeight.w600,
              lineHeight: 40,
              color: color,
            ),
          ),
        ),
      ),
    ],
  );
}

/// Bulan terberat (L42): dua belas batang, terberat jingga dan teringan biru.
class DuneYearMonths extends StatelessWidget {
  const DuneYearMonths({super.key, required this.card});

  final YearCardData card;

  static const _base = 579.0;
  static const _tall = 329.0;

  @override
  Widget build(BuildContext context) {
    final m = StoryMetrics.of(context);
    final ink = StoryInk.of(context);
    final recap = card.recap;
    final spends = [for (final mo in recap.months) mo.spent];
    final peak = math.max(1, spends.fold<int>(0, math.max));
    final heavy = recap.heaviestMonth;
    final light = recap.lightestMonth;
    final names = recapMonthNames;
    final short = recapMonthShort;
    final hot = ink.isDay ? const Color(0xFF8A2A10) : const Color(0xFFFFA27C);
    final cool = ink.isDay ? const Color(0xFF124A70) : const Color(0xFFA9DBF8);
    return Stack(
      fit: StackFit.expand,
      children: [
        _backdrop(
          context,
          art: DuneArt.desert,
          x: -30,
          y: 0,
          w: 450,
          h: 975,
          stops: const [0, 0.4, 0.8, 1],
          night: const [
            Color(0x66140A04),
            Color(0x1A140A04),
            Color(0x33140A04),
            Color(0xE6140A04),
          ],
          day: const [
            Color(0x33FFF3DC),
            Color(0x00FFF3DC),
            Color(0x00FFF3DC),
            Color(0x33E8C890),
          ],
        ),
        m.at(
          x: 24,
          y: 126,
          w: 342,
          child: DuneWords(
            'Bagian tahun yang\nterasa berat'.tr,
            style: ink.body(
              context,
              size: 36,
              weight: FontWeight.w700,
              lineHeight: 40,
            ),
          ),
        ),
        m.at(
          x: 0,
          y: 0,
          w: 390,
          h: 620,
          child: StoryChart(
            label: _monthsLabel(recap.months, names),
            child: StoryScrub(
              count: 12,
              left: 16,
              pitch: 29.8,
              builder: (context, active) => StoryProgress(
                builder: (context, t) => Stack(
                  children: [
                    for (var i = 0; i < 12; i++)
                      _bar(
                        i,
                        spends[i],
                        peak,
                        heavy == i + 1,
                        light == i + 1,
                        ((t * 1.5) - i * 0.05).clamp(0.0, 1.0),
                        ink,
                      ),
                    if (active != null)
                      ...storyScrubReadout(
                        context,
                        cx: 19.5 + 29.8 * active + 12,
                        top: _base - _tall - 14,
                        bottom: _base,
                        text:
                            '${names[active]}  ·  ${formatIdr(spends[active])}',
                        ink: ink,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        for (var i = 0; i < 12; i++)
          m.at(
            x: 16 + 29.8 * i,
            y: 589,
            w: 30,
            h: 19,
            child: Text(
              short[i],
              textAlign: TextAlign.center,
              maxLines: 1,
              style: ink.body(
                context,
                size: 12,
                weight: FontWeight.w600,
                lineHeight: 19,
                color: ink.soft,
              ),
            ),
          ),
        if (heavy != null)
          m.at(
            x: 24,
            y: 662,
            w: 170,
            child: _extreme(
              context,
              ink,
              'Terberat, @month'.trParams({'month': names[heavy - 1]}),
              formatIdr(recap.months[heavy - 1].spent),
              hot,
            ),
          ),
        if (light != null && light != heavy)
          m.at(
            x: 205,
            y: 662,
            w: 170,
            child: _extreme(
              context,
              ink,
              'Teringan, @month'.trParams({'month': names[light - 1]}),
              formatIdr(recap.months[light - 1].spent),
              cool,
            ),
          ),
      ],
    );
  }

  Widget _extreme(
    BuildContext context,
    StoryInk ink,
    String label,
    String value,
    Color color,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: ink.body(context, size: 14, color: ink.soft, lineHeight: 22),
      ),
      Text(
        value,
        style: ink.body(
          context,
          size: 24,
          weight: FontWeight.w700,
          lineHeight: 37,
          color: color,
        ),
      ),
    ],
  );

  Widget _bar(
    int i,
    int spent,
    int peak,
    bool heavy,
    bool light,
    double p,
    StoryInk ink,
  ) {
    final full = spent <= 0 ? 4.0 : math.max(4.0, spent / peak * _tall);
    final h = full * p;
    final colors = heavy
        ? const [Color(0xFFFF9A72), Color(0xFFD8482A)]
        : light
        ? const [Color(0xFF8FD0F6), Color(0xFF3F92CC)]
        : ink.isDay
        ? const [Color(0xFFFFF4E4), Color(0xFFB69672)]
        : const [Color(0xFFF1D9B8), Color(0xFF8A6A48)];
    return Positioned(
      left: 19.5 + 29.8 * i,
      top: _base - h,
      width: 24,
      height: h,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: colors,
          ),
        ),
      ),
    );
  }
}

/// Lima kategori (L43): bulan besar di sudut, lima baris dengan batang tipis.
class DuneYearCategories extends StatelessWidget {
  const DuneYearCategories({super.key, required this.card});

  final YearCardData card;

  static const _ys = [246.0, 391.0, 497.0, 603.0, 709.0];

  @override
  Widget build(BuildContext context) {
    final m = StoryMetrics.of(context);
    final ink = StoryInk.of(context);
    final recap = card.recap;
    final cats = recap.topCategories.take(5).toList();
    final total = math.max(1, recap.totalSpent);
    final topTotal = cats.isEmpty ? 1 : math.max(1, cats.first.total);
    final fallback = duneCategoryColors(isDay: false);
    Color colorOf(int i) {
      final model = card.data.categories[cats[i].categoryId];
      final base = model == null ? fallback[i % 5] : Color(model.colorValue);
      return ink.isDay ? Color.lerp(base, Colors.black, 0.35)! : base;
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        _backdrop(
          context,
          art: DuneArt.desertNight,
          x: -40,
          y: -120,
          w: 470,
          h: 1019,
          stops: const [0, 1],
          night: const [Color(0x40000000), Color(0x66140A04)],
          day: const [Color(0x00000000), Color(0x00000000)],
        ),
        Positioned(
          left: 210 * m.k,
          top: 60 * m.k,
          width: 300 * m.k,
          height: 300 * m.k,
          child: IgnorePointer(
            child: ClipOval(
              child: ColorFiltered(
                colorFilter: ColorFilter.mode(
                  ink.isDay ? const Color(0xFFE6CDB8) : const Color(0xFFB59A88),
                  BlendMode.modulate,
                ),
                child: const DuneImage(DuneArt.moonLargeFull, isDay: false),
              ),
            ),
          ),
        ),
        m.at(
          x: 24,
          y: 126,
          w: 342,
          child: DuneWords(
            'Tahunmu dalam\nlima kategori'.tr,
            style: ink.body(
              context,
              size: 36,
              weight: FontWeight.w700,
              lineHeight: 40,
            ),
          ),
        ),
        if (cats.isEmpty)
          m.at(
            x: 24,
            y: 246,
            w: 342,
            child: Text(
              'Tidak ada pengeluaran tahun ini.'.tr,
              style: ink.body(context, size: 16, color: ink.soft),
            ),
          )
        else
          m.at(
            x: 0,
            y: 0,
            w: 390,
            h: 820,
            child: StoryProgress(
              builder: (context, t) => Stack(
                children: [
                  for (var i = 0; i < cats.length; i++)
                    _row(
                      context,
                      ink,
                      i,
                      cats[i],
                      total,
                      topTotal,
                      colorOf(i),
                      ((t * 1.5) - i * 0.12).clamp(0.0, 1.0),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _row(
    BuildContext context,
    StoryInk ink,
    int i,
    CategorySpend cat,
    int total,
    int topTotal,
    Color color,
    double p,
  ) {
    final y = _ys[i];
    final first = i == 0;
    final nameH = first ? 59.0 : 31.0;
    final size = first ? 38.0 : 20.0;
    final barY = first ? 316.0 : y + 43;
    final barH = first ? 10.0 : 5.0;
    final amountY = first ? 337.0 : y + 56;
    final pct = (cat.total * 100 / total).round();
    return Opacity(
      opacity: p,
      child: Stack(
        children: [
          Positioned(
            left: 24,
            top: y,
            width: 252,
            height: nameH,
            child: Text(
              card.data.categoryName(cat.categoryId),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ink.body(
                context,
                size: size,
                weight: FontWeight.w700,
                lineHeight: nameH,
              ),
            ),
          ),
          Positioned(
            right: 24,
            top: y,
            height: nameH,
            child: Text(
              '$pct%',
              style: ink.body(
                context,
                size: size,
                weight: FontWeight.w700,
                lineHeight: nameH,
                color: color,
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            top: barY,
            height: barH,
            child: Stack(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: (ink.isDay ? Colors.black : Colors.white).withValues(
                      alpha: 0.14,
                    ),
                    borderRadius: BorderRadius.circular(barH),
                  ),
                  child: const SizedBox.expand(),
                ),
                FractionallySizedBox(
                  widthFactor: (cat.total / topTotal * p).clamp(0.0, 1.0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(barH),
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            top: amountY,
            height: 21,
            child: Text(
              formatIdr(cat.total),
              style: ink.body(
                context,
                size: 13.5,
                color: ink.isDay ? ink.soft : const Color(0xFFCFC8D4),
                lineHeight: 21,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Paling sering didatangi (L44): kartu terang di kedua tema.
class DuneYearMerchant extends StatelessWidget {
  const DuneYearMerchant({super.key, required this.card});

  final YearCardData card;

  @override
  Widget build(BuildContext context) {
    final m = StoryMetrics.of(context);
    final ink = StoryInk.of(context, fixedDay: true);
    final merchant = card.recap.topMerchant;
    final big = card.recap.biggestExpense;
    const lead = Color(0xFF5A3B22);
    return Stack(
      fit: StackFit.expand,
      children: [
        _backdrop(
          context,
          art: DuneArt.desertDay,
          x: -15,
          y: -20,
          w: 420,
          h: 910,
          isDay: true,
        ),
        m.at(
          x: 24,
          y: 126,
          w: 342,
          h: 25,
          child: Text(
            'Paling sering kamu datangi'.tr,
            style: ink.body(context, size: 16, color: lead, lineHeight: 25),
          ),
        ),
        if (merchant == null)
          m.at(
            x: 24,
            y: 155,
            w: 342,
            child: Text(
              'Belum ada merchant tahun ini.'.tr,
              style: ink.body(context, size: 20, color: lead),
            ),
          )
        else ...[
          m.at(
            x: 24,
            y: 155,
            w: 342,
            child: DuneWords(
              merchant.name,
              style: ink.body(
                context,
                size: 44,
                weight: FontWeight.w700,
                lineHeight: 48,
              ),
            ),
          ),
          m.at(
            x: 24,
            y: 213,
            w: 342,
            h: 25,
            child: Text(
              '@count kali, total @total'.trParams({
                'count': '${merchant.visits}',
                'total': formatIdr(merchant.total),
              }),
              style: ink.body(context, size: 16, color: lead, lineHeight: 25),
            ),
          ),
          m.at(
            x: 24,
            y: 262,
            w: 342,
            child: DuneTally(
              count: merchant.visits,
              color: ink.text,
              height: 28,
              rowGap: 0.6,
            ),
          ),
        ],
        if (big != null)
          m.at(
            x: 16,
            y: 560,
            w: 358,
            h: 159,
            child: DuneScope(
              isDay: true,
              child: DunePanel(
                radius: 28,
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 0),
                child: SizedBox.expand(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pengeluaran tunggal terbesar'.tr,
                        style: ink.body(
                          context,
                          size: 15,
                          color: ink.soft,
                          lineHeight: 23,
                        ),
                      ),
                      Text(
                        formatIdr(big.amount),
                        style: ink.body(
                          context,
                          size: 38,
                          weight: FontWeight.w700,
                          lineHeight: 59,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '@name, @date'.trParams({
                          'name': big.name,
                          'date':
                              '${big.date.day} ${recapMonthNames[big.date.month - 1]}',
                        }),
                        style: ink.body(
                          context,
                          size: 15,
                          color: ink.soft,
                          lineHeight: 23,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Rentetan tenang (L45): bulan besar berisi hitungan hari berturut-turut
/// tanpa belanja.
class DuneYearQuiet extends StatelessWidget {
  const DuneYearQuiet({super.key, required this.card});

  final YearCardData card;

  @override
  Widget build(BuildContext context) {
    final m = StoryMetrics.of(context);
    final ink = StoryInk.of(context);
    final recap = card.recap;
    return Stack(
      fit: StackFit.expand,
      children: [
        _backdrop(
          context,
          art: DuneArt.desertNight,
          x: -40,
          y: 0,
          w: 470,
          h: 1019,
          stops: const [0, 1],
          night: const [Color(0x33000000), Color(0x66140A04)],
          day: const [Color(0x00000000), Color(0x00000000)],
        ),
        Positioned(
          left: 55 * m.k,
          top: 140 * m.k,
          width: 280 * m.k,
          height: 280 * m.k,
          child: const ClipOval(
            child: DuneImage(DuneArt.moonLargeFull, isDay: false),
          ),
        ),
        m.at(
          x: 0,
          y: 172,
          w: 390,
          h: 210,
          child: Center(
            child: DuneRollNumber(
              '${recap.quietStreak}',
              style: ink.body(
                context,
                size: 210,
                weight: FontWeight.w700,
                lineHeight: 210,
                color: ink.isDay
                    ? const Color(0xFF2B1D14)
                    : const Color(0xFFFBF6EC),
              ),
            ),
          ),
        ),
        m.at(
          x: 24,
          y: 478,
          w: 342,
          child: DuneWords(
            'hari berturut-turut\ntanpa belanja'.tr,
            textAlign: WrapAlignment.center,
            style: ink.body(
              context,
              size: 36,
              weight: FontWeight.w700,
              lineHeight: 40,
            ),
          ),
        ),
        m.at(
          x: 50,
          y: 573,
          w: 290,
          child: Text(
            'Itu rentetan terpanjangmu tahun ini. Totalnya ada @days hari tanpa belanja.'
                .trParams({'days': '${recap.quietDays}'}),
            textAlign: TextAlign.center,
            style: ink.body(
              context,
              size: 16,
              color: ink.isDay ? ink.soft : const Color(0xFFCFC8D4),
              lineHeight: 24,
            ),
          ),
        ),
      ],
    );
  }
}

/// Bulan dalam batas anggaran (L46): dua belas petak jam pasir.
class DuneYearBudget extends StatelessWidget {
  const DuneYearBudget({super.key, required this.card});

  final YearCardData card;

  @override
  Widget build(BuildContext context) {
    final m = StoryMetrics.of(context);
    final ink = StoryInk.of(context);
    final recap = card.recap;
    final red = ink.isDay ? const Color(0xFFB02E12) : const Color(0xFFFFA27C);
    return Stack(
      fit: StackFit.expand,
      children: [
        _backdrop(
          context,
          art: DuneArt.desert,
          x: -30,
          y: -90,
          w: 450,
          h: 975,
          stops: const [0, 0.4, 0.8, 1],
          night: const [
            Color(0x66140A04),
            Color(0x1A140A04),
            Color(0x66140A04),
            Color(0xF2140A04),
          ],
          day: const [
            Color(0x33FFF3DC),
            Color(0x00FFF3DC),
            Color(0x00FFF3DC),
            Color(0x44E8C890),
          ],
        ),
        m.at(
          x: 24,
          y: 118,
          w: 80,
          h: 92,
          child: DuneRollNumber(
            '${recap.budgetMonthsInside}',
            style: ink.body(
              context,
              size: 112,
              weight: FontWeight.w600,
              lineHeight: 92,
            ),
          ),
        ),
        m.at(
          x: 101,
          y: 162,
          w: 230,
          child: Text(
            'dari @total bulan di dalam batas anggaranmu'.trParams({
              'total': '${recap.budgetMonthsWithData}',
            }),
            style: ink.body(
              context,
              size: 21,
              weight: FontWeight.w700,
              lineHeight: 24,
            ),
          ),
        ),
        m.at(
          x: 0,
          y: 0,
          w: 390,
          h: 800,
          child: StoryProgress(
            builder: (context, t) => Stack(
              children: [
                for (var i = 0; i < 12; i++)
                  _tile(
                    context,
                    ink,
                    i,
                    red,
                    ((t * 1.6) - i * 0.07).clamp(0.0, 1.0),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _tile(BuildContext context, StoryInk ink, int i, Color red, double p) {
    final mo = card.recap.months[i];
    final status = card.futureMonth(i)
        ? BudgetMonthStatus.noData
        : mo.budgetStatus;
    final col = i % 3;
    final row = i ~/ 3;
    final x = const [16.0, 138.0, 261.0][col];
    final y = 236.0 + 140 * row;
    final over = status == BudgetMonthStatus.over;
    final none = status == BudgetMonthStatus.noData;
    final remaining = none || mo.overallBudget <= 0
        ? 1.0
        : (1 - mo.spent / mo.overallBudget).clamp(0.0, 1.0);
    final label = switch (status) {
      BudgetMonthStatus.inside => 'Aman'.tr,
      BudgetMonthStatus.over => 'Lewat'.tr,
      BudgetMonthStatus.noData => 'Tanpa data'.tr,
    };
    return Positioned(
      left: x,
      top: y + StoryMetrics.of(context).inset,
      width: 113,
      height: 131,
      child: Opacity(
        opacity: p,
        child: Transform.scale(
          scale: 0.92 + 0.08 * p,
          child: Stack(
            children: [
              Positioned.fill(
                child: over
                    ? DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(
                            0xFFF0603C,
                          ).withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(20),
                        ),
                      )
                    : DunePanel(
                        radius: 20,
                        padding: EdgeInsets.zero,
                        child: const SizedBox.expand(),
                      ),
              ),
              Positioned(
                left: 38,
                top: 8,
                width: 38,
                height: 64,
                child: none
                    ? Center(
                        child: Text(
                          '—',
                          style: ink.body(context, size: 24, color: ink.soft),
                        ),
                      )
                    : ExcludeSemantics(
                        child: Image.asset(
                          DuneArt.hourglass(remaining),
                          fit: BoxFit.contain,
                          cacheWidth: 120,
                        ),
                      ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: 81,
                height: 22,
                child: Text(
                  recapMonthShort[i],
                  textAlign: TextAlign.center,
                  style: ink.body(
                    context,
                    size: 14,
                    weight: FontWeight.w700,
                    lineHeight: 22,
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: 103,
                height: 19,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: ink.body(
                    context,
                    size: 12,
                    color: over ? red : ink.soft,
                    lineHeight: 19,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Penutup tahun (L47): bulan besar berisi jumlah yang disimpan.
class DuneYearSaved extends StatefulWidget {
  const DuneYearSaved({super.key, required this.card});

  final YearCardData card;

  @override
  State<DuneYearSaved> createState() => _DuneYearSavedState();
}

class _DuneYearSavedState extends State<DuneYearSaved> {
  final _shareKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final m = StoryMetrics.of(context);
    final ink = StoryInk.of(context);
    final card = widget.card;
    final recap = card.recap;
    final net = recap.net;
    final lead = ink.isDay ? ink.text : const Color(0xFFFFF6E6);
    final big = ink.isDay ? ink.text : const Color(0xFFFFF3DC);
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          key: _shareKey,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _backdrop(
                context,
                art: DuneArt.moonrise,
                x: -20,
                y: -14,
                w: 430,
                h: 932,
                stops: const [0, 0.5, 1],
                night: const [
                  Color(0x33140A04),
                  Color(0x00140A04),
                  Color(0x99140A04),
                ],
                day: const [
                  Color(0x00FFF3DC),
                  Color(0x00FFF3DC),
                  Color(0x33E8C890),
                ],
              ),
              m.at(
                x: 24,
                y: 336,
                w: 342,
                h: 26,
                child: Text(
                  net >= 0
                      ? 'Kamu menyimpan'.tr
                      : 'Pengeluaranmu melebihi pemasukan sebesar'.tr,
                  textAlign: TextAlign.center,
                  style: ink.body(
                    context,
                    size: 17,
                    weight: FontWeight.w600,
                    lineHeight: 26,
                    color: lead,
                  ),
                ),
              ),
              m.at(
                x: 24,
                y: 366,
                w: 342,
                h: 85,
                child: Center(
                  child: DuneRollNumber(
                    formatCompactIdr(net.abs()),
                    style: ink.body(
                      context,
                      size: 82,
                      weight: FontWeight.w600,
                      lineHeight: 85,
                      color: big,
                    ),
                  ),
                ),
              ),
              m.at(
                x: 24,
                y: 546,
                w: 342,
                child: DuneWords(
                  net >= 0
                      ? 'Satu tahun gurun,\ndan airmu bertambah'.tr
                      : 'Satu tahun gurun,\ndan kamu bertahan'.tr,
                  textAlign: WrapAlignment.center,
                  style: ink.body(
                    context,
                    size: 32,
                    weight: FontWeight.w700,
                    lineHeight: 35,
                  ),
                ),
              ),
              m.at(
                x: 24,
                y: 628,
                w: 342,
                h: 24,
                child: Text(
                  card.soFar
                      ? 'Rekap ini diperbarui lagi pada 31 Desember.'.tr
                      : 'Itulah satu tahun penuh.'.tr,
                  textAlign: TextAlign.center,
                  style: ink.body(
                    context,
                    size: 16,
                    color: ink.soft,
                    lineHeight: 24,
                  ),
                ),
              ),
            ],
          ),
        ),
        m.at(
          x: 24,
          y: 690,
          w: 342,
          h: 52,
          child: DuneFoil(
            child: DuneButton(
              label: 'Simpan sebagai gambar'.tr,
              icon: DuneIcons.bagikan,
              onPressed: () => StoryShare.shareImage(
                key: _shareKey,
                fileName: 'tally-recap-${recap.year}',
                text: 'Tally · ${recap.year}',
              ),
            ),
          ),
        ),
        m.at(
          x: 24,
          y: 752,
          w: 342,
          h: 52,
          child: DuneButton(
            label: 'Kembali ke Tally'.tr,
            kind: DuneButtonKind.ghost,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ),
      ],
    );
  }
}
