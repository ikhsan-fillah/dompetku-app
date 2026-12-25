import 'dart:math' as math;

import '../../../core/widgets/dune/dune_motion.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/i18n/app_language.dart';
import '../../../core/theme/dune/dune_assets.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/budget_status.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_surface.dart';
import '../../../core/widgets/dune/dune_vessel.dart';
import '../../medals/data/medal_repository.dart';
import '../../medals/models/medal.dart';
import '../../medals/models/medal_info.dart';
import '../../medals/widgets/dune_coin.dart';
import '../../medals/widgets/dune_foil.dart';
import '../pages/yearly_recap_page.dart';
import '../services/recap_calculation_service.dart';
import 'dune_monthly_card_data.dart';
import 'dune_monthly_story.dart';
import 'dune_story_kit.dart';
import 'story_share.dart';

/// Bayangan lembut berbentuk lonjong di bawah benda yang melayang.
class _GroundShadow extends StatelessWidget {
  const _GroundShadow({required this.opacity, this.tint = Colors.black});

  final double opacity;
  final Color tint;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Transform.scale(
      scaleY: box.maxHeight / box.maxWidth,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              tint.withValues(alpha: opacity),
              tint.withValues(alpha: opacity * 0.5),
              tint.withValues(alpha: 0),
            ],
            stops: const [0, 0.55, 1],
          ),
        ),
        child: SizedBox(width: box.maxWidth, height: box.maxWidth),
      ),
    ),
  );
}

/// Struk (L34): bulan sebagai struk kertas miring dengan tepi bergerigi.
class DuneMonthReceipt extends StatelessWidget {
  const DuneMonthReceipt({super.key, required this.card});

  final MonthlyCardData card;

  static const _w = 297.0;
  static const _h = 548.0;

  @override
  Widget build(BuildContext context) {
    final m = StoryMetrics.of(context);
    final ink = StoryInk.of(context);
    final recap = card.recap;
    final mm = recap.month.toString().padLeft(2, '0');
    final last = recap.elapsedDays.toString().padLeft(2, '0');
    final items = recap.topCategories.fold<int>(0, (a, c) => a + c.count);
    final cats = recap.topCategories.take(5).toList();
    const paperText = Color(0xFF2B2520);
    const paperSoft = Color(0xFF5A4F46);
    TextStyle style(double size, [FontWeight w = FontWeight.w500, Color? c]) =>
        ink.body(
          context,
          size: size,
          weight: w,
          color: c ?? paperText,
          lineHeight: size * 1.25,
        );
    Widget row(double y, String left, String right, {TextStyle? s}) {
      final st = s ?? style(14.5);
      return Positioned(
        left: 28,
        right: 27,
        top: y - 16,
        height: 32,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(left, style: st),
            Text(
              right,
              style: st.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      );
    }

    final footer = recap.isSoFar
        ? 'Terima kasih. Bersambung.'.tr
        : 'Terima kasih. Sampai jumpa di @month.'.trParams({
            'month': card.nextName,
          });
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: Stack(
            fit: StackFit.expand,
            children: [
              DuneImage(DuneArt.sandTexture, isDay: ink.isDay),
              if (!ink.isDay)
                const ColoredBox(color: Color(0xB3281A0E))
              else
                const ColoredBox(color: Color(0x33F6E6C8)),
            ],
          ),
        ),
        Positioned(
          left: 48 * m.k,
          top: (140 * m.k) + m.inset,
          width: _w,
          height: _h,
          child: StoryProgress(
            builder: (context, t) {
              final p = t.clamp(0.0, 1.0);
              return Opacity(
                opacity: p,
                child: Transform.translate(
                  offset: Offset(0, (1 - p) * 40),
                  child: Transform.rotate(
                    angle: -0.049,
                    child: CustomPaint(
                      painter: const _PaperPainter(),
                      child: Stack(
                        children: [
                          Positioned(
                            left: 0,
                            right: 0,
                            top: 31,
                            child: Text(
                              'TALLY',
                              textAlign: TextAlign.center,
                              style: style(
                                22,
                                FontWeight.w800,
                              ).copyWith(letterSpacing: 4),
                            ),
                          ),
                          Positioned(
                            left: 0,
                            right: 0,
                            top: 67,
                            child: Text(
                              '01.$mm.${recap.year} ${'sampai'.tr} $last.$mm.${recap.year}',
                              textAlign: TextAlign.center,
                              style: style(13, FontWeight.w500, paperSoft),
                            ),
                          ),
                          const _Dash(y: 105),
                          for (var i = 0; i < cats.length; i++)
                            row(
                              125 + 34.0 * i,
                              '${card.categoryName(cats[i].categoryId)} x${cats[i].count}',
                              formatIdrPlain(cats[i].total),
                            ),
                          const _Dash(y: 288),
                          row(308, 'Jumlah barang'.tr, '$items'),
                          row(
                            342,
                            'Per hari'.tr,
                            formatIdrPlain(recap.dailyAverage),
                          ),
                          row(
                            386,
                            'TOTAL',
                            formatIdrPlain(recap.spent),
                            s: style(22, FontWeight.w800),
                          ),
                          const _Dash(y: 419),
                          Positioned(
                            left: 0,
                            right: 0,
                            top: 435,
                            child: Text(
                              footer,
                              textAlign: TextAlign.center,
                              style: style(13, FontWeight.w500, paperSoft),
                            ),
                          ),
                          Positioned(
                            left: 67 - 45 + 12,
                            top: 466,
                            width: 207,
                            height: 48,
                            child: CustomPaint(
                              painter: _BarcodePainter(
                                seed: recap.year * 12 + recap.month,
                                color: paperText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Dash extends StatelessWidget {
  const _Dash({required this.y});

  final double y;

  @override
  Widget build(BuildContext context) => Positioned(
    left: 28,
    right: 27,
    top: y,
    height: 1,
    child: const CustomPaint(painter: _DashLinePainter()),
  );
}

class _DashLinePainter extends CustomPainter {
  const _DashLinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF5A4F46)
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 5) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(math.min(x + 3, size.width), 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashLinePainter old) => false;
}

class _PaperPainter extends CustomPainter {
  const _PaperPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const tooth = 14.0;
    const depth = 9.0;
    final bottom = size.height - depth;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0);
    path.lineTo(size.width, bottom);
    final teeth = (size.width / tooth).floor();
    final step = size.width / teeth;
    for (var i = 0; i < teeth; i++) {
      final x = size.width - i * step;
      path.lineTo(x - step / 2, bottom + depth);
      path.lineTo(x - step, bottom);
    }
    path.close();
    canvas.drawShadow(path, const Color(0xFF000000), 8, true);
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFF8EA), Color(0xFFE6D8BC)],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_PaperPainter old) => false;
}

class _BarcodePainter extends CustomPainter {
  const _BarcodePainter({required this.seed, required this.color});

  final int seed;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rand = math.Random(seed);
    final paint = Paint()..color = color;
    var x = 0.0;
    while (x < size.width) {
      final bar = 1.0 + rand.nextInt(3);
      canvas.drawRect(
        Rect.fromLTWH(x, 0, math.min(bar, size.width - x), size.height),
        paint,
      );
      x += bar + 1.0 + rand.nextInt(3);
    }
  }

  @override
  bool shouldRepaint(_BarcodePainter old) => old.seed != seed;
}

/// Tempat langganan (L35): koin pintu sietch dan tiga tempat teratas dengan
/// goresan tally per kunjungan.
class DuneMonthRegulars extends StatelessWidget {
  const DuneMonthRegulars({super.key, required this.card});

  final MonthlyCardData card;

  @override
  Widget build(BuildContext context) {
    final m = StoryMetrics.of(context);
    final ink = StoryInk.of(context);
    final tokens = DuneTokens.of(context);
    final top = card.recap.merchants.take(3).toList();
    return Stack(
      fit: StackFit.expand,
      children: [
        duneBackdrop(
          context,
          art: DuneArt.desert,
          x: -30,
          y: -40,
          w: 450,
          h: 975,
          stops: const [0, 0.5, 0.8, 1],
          night: const [
            Color(0x66140A04),
            Color(0x00140A04),
            Color(0x66140A04),
            Color(0xE6140A04),
          ],
          day: const [
            Color(0x33FFF3DC),
            Color(0x00FFF3DC),
            Color(0x00FFF3DC),
            Color(0x44E8C890),
          ],
        ),
        m.at(
          x: 90,
          y: 330,
          w: 210,
          h: 34,
          child: const _GroundShadow(opacity: 0.4),
        ),
        m.at(
          x: 105,
          y: 142,
          w: 180,
          h: 180,
          child: const DuneCoin(medal: MedalKey.pintuSietch, size: 180),
        ),
        m.at(
          x: 24,
          y: 378,
          w: 342,
          h: 35,
          child: DuneWords(
            'Tempat langgananmu'.tr,
            style: ink.body(
              context,
              size: 32,
              weight: FontWeight.w700,
              lineHeight: 35,
            ),
          ),
        ),
        m.at(
          x: 16,
          y: 434,
          w: 358,
          h: 351,
          child: DuneGlass(
            radius: 28,
            padding: EdgeInsets.zero,
            child: top.isEmpty
                ? Center(
                    child: Text(
                      'Belum ada merchant bulan ini.'.tr,
                      style: ink.body(context, size: 15, color: ink.soft),
                    ),
                  )
                : Stack(
                    children: [
                      for (var i = 0; i < top.length; i++)
                        _regularRow(context, i, top[i], ink, tokens),
                      for (var i = 1; i < 3; i++)
                        Positioned(
                          left: 0,
                          right: 0,
                          top: 117.0 * i - 1,
                          height: 1,
                          child: ColoredBox(color: tokens.hairline),
                        ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _regularRow(
    BuildContext context,
    int i,
    MerchantSpend spend,
    StoryInk ink,
    DuneTokens tokens,
  ) {
    final y = 117.0 * i;
    final accent = i == 0 ? ink.warm : ink.soft;
    return Stack(
      children: [
        Positioned(
          left: 20,
          top: y + 29,
          width: 28,
          height: 59,
          child: Text(
            '${i + 1}',
            textAlign: TextAlign.center,
            style: ink.body(
              context,
              size: 38,
              weight: FontWeight.w700,
              lineHeight: 59,
              color: accent,
            ),
          ),
        ),
        Positioned(
          left: 64,
          right: 20,
          top: y + 19,
          height: 26,
          child: Text(
            spend.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ink.body(
              context,
              size: 17,
              weight: FontWeight.w700,
              lineHeight: 26,
            ),
          ),
        ),
        Positioned(
          left: 64,
          right: 20,
          top: y + 48,
          height: 21,
          child: Text(
            '@count kunjungan, @total'.trParams({
              'count': '${spend.visits}',
              'total': formatIdr(spend.total),
            }),
            style: ink.body(
              context,
              size: 13.5,
              color: ink.soft,
              lineHeight: 21,
            ),
          ),
        ),
        Positioned(
          left: 64,
          right: 20,
          top: y + 74,
          child: DuneTally(count: spend.visits, color: accent, height: 20),
        ),
      ],
    );
  }
}

/// Batas harian (L36): batang tiap hari, garis batas biru, dan hitungan hari
/// di bawah batas.
class DuneMonthLimit extends StatelessWidget {
  const DuneMonthLimit({super.key, required this.card});

  final MonthlyCardData card;

  static const _base = 629.0;
  static const _peakHeight = 299.0;

  @override
  Widget build(BuildContext context) {
    final m = StoryMetrics.of(context);
    final ink = StoryInk.of(context);
    final recap = card.recap;
    final limit = recap.dailyLimit ?? 0;
    final values = recap.dailySpend.take(recap.elapsedDays).toList();
    final peak = values.fold<int>(math.max(limit, 1), (a, b) => b > a ? b : a);
    final days = recap.daysInMonth;
    final pitch = 360 / days;
    final lineY = _base - limit / peak * _peakHeight;
    final over = ink.isDay
        ? const [Color(0xFFF08C60), Color(0xFFD05030)]
        : const [Color(0xFFFF9A72), Color(0xFFD8482A)];
    final under = ink.isDay
        ? const [Color(0xFFCDB38E), Color(0xFF8E6D48)]
        : const [Color(0xFFD8BC96), Color(0xFF9A7650)];
    final lineColor = ink.isDay
        ? const Color(0xFF3E87B8)
        : const Color(0xFFA9DBF8);
    return Stack(
      fit: StackFit.expand,
      children: [
        duneBackdrop(
          context,
          art: DuneArt.desert,
          x: -30,
          y: 0,
          w: 450,
          h: 975,
          stops: const [0, 0.35, 0.75, 1],
          night: const [
            Color(0xF21A0E08),
            Color(0x4D301A0E),
            Color(0x00140A04),
            Color(0xE6140A04),
          ],
          day: const [
            Color(0x66FFF3DC),
            Color(0x00FFF3DC),
            Color(0x00FFF3DC),
            Color(0x55E8C890),
          ],
        ),
        m.at(
          x: 24,
          y: 126,
          w: 160,
          h: 108,
          child: DuneRollNumber(
            '${recap.daysUnderLimit}',
            style: ink.body(
              context,
              size: 132,
              weight: FontWeight.w600,
              lineHeight: 108,
            ),
          ),
        ),
        m.at(
          x: 185,
          y: 185,
          w: 180,
          h: 50,
          child: Text(
            'dari @days hari\ndi bawah batas'.trParams({
              'days': '${recap.elapsedDays}',
            }),
            style: ink.body(
              context,
              size: 22,
              weight: FontWeight.w700,
              lineHeight: 25,
            ),
          ),
        ),
        m.at(
          x: 0,
          y: 0,
          w: 390,
          h: 700,
          child: StoryChart(
            label:
                'Belanja harian dibanding batas @limit: @under dari @days hari di bawah batas. Geser jari untuk melihat tiap hari.'
                    .trParams({
                      'limit': formatIdr(limit),
                      'under': '${recap.daysUnderLimit}',
                      'days': '${recap.elapsedDays}',
                    }),
            child: StoryScrub(
              count: values.length,
              left: 18,
              pitch: pitch,
              builder: (context, active) => StoryProgress(
                builder: (context, t) => Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (var i = 0; i < values.length; i++)
                      _bar(
                        i: i,
                        pitch: pitch,
                        value: values[i],
                        peak: peak,
                        limit: limit,
                        p: ((t * 1.6) - i * 0.022).clamp(0.0, 1.0),
                        colors: values[i] > limit ? over : under,
                      ),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: lineY,
                      height: 2,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: lineColor,
                          boxShadow: [
                            BoxShadow(
                              color: lineColor.withValues(alpha: 0.6),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 182,
                      top: lineY - 40,
                      height: 30,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: ink.isDay
                              ? const Color(0xE6FFF8EC)
                              : const Color(0xE612202E),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Center(
                            child: Text(
                              formatIdr(limit),
                              style: ink.body(
                                context,
                                size: 13,
                                weight: FontWeight.w700,
                                lineHeight: 18,
                                color: ink.isDay
                                    ? const Color(0xFF124A70)
                                    : const Color(0xFFDDF2FF),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (active != null)
                      ...storyScrubReadout(
                        context,
                        cx: 18 + pitch * active + pitch * 0.375,
                        top: _base - _peakHeight - 10,
                        bottom: _base,
                        text:
                            '${active + 1} ${card.short}  ·  ${formatIdr(values[active])}',
                        ink: ink,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        m.at(
          x: 16,
          y: 642,
          w: 100,
          h: 20,
          child: Text(
            '1 ${card.short}',
            style: ink.body(context, size: 13, color: ink.soft, lineHeight: 20),
          ),
        ),
        m.at(
          x: 274,
          y: 642,
          w: 100,
          h: 20,
          child: Text(
            '${recap.elapsedDays} ${card.short}',
            textAlign: TextAlign.right,
            style: ink.body(context, size: 13, color: ink.soft, lineHeight: 20),
          ),
        ),
        m.at(
          x: 24,
          y: 690,
          w: 342,
          child: Text(
            'Batas harian dihitung dari anggaran bulanmu dibagi jumlah hari.'
                .tr,
            style: ink.body(context, size: 16, color: ink.soft, lineHeight: 24),
          ),
        ),
      ],
    );
  }

  Widget _bar({
    required int i,
    required double pitch,
    required int value,
    required int peak,
    required int limit,
    required double p,
    required List<Color> colors,
  }) {
    final full = value <= 0 ? 4.0 : math.max(4.0, value / peak * _peakHeight);
    final h = full * p;
    return Positioned(
      left: 18 + pitch * i,
      top: _base - h,
      width: pitch * 0.75,
      height: h,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(5),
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

/// Rapor anggaran (L37): satu baris per anggaran dengan jam pasir dan cap.
class DuneMonthReport extends StatelessWidget {
  const DuneMonthReport({super.key, required this.card});

  final MonthlyCardData card;

  @override
  Widget build(BuildContext context) {
    final m = StoryMetrics.of(context);
    final ink = StoryInk.of(context);
    final tokens = DuneTokens.of(context);
    // Batas keseluruhan sudah dibahas di kartu Batas harian.
    final all = [
      for (final b in card.recap.budgets)
        if (b.budget.categoryId != null) b,
    ];
    final items = all.take(5).toList();
    var inside = 0;
    var over = 0;
    for (final b in all) {
      if (b.percent > 100) {
        over++;
      } else {
        inside++;
      }
    }
    final height = items.isEmpty ? 120.0 : 109.0 * items.length + 11;
    return Stack(
      fit: StackFit.expand,
      children: [
        duneBackdrop(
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
            Color(0x55E8C890),
          ],
        ),
        m.at(
          x: 24,
          y: 126,
          w: 342,
          h: 40,
          child: DuneWords(
            'Rapor anggaranmu'.tr,
            style: ink.body(
              context,
              size: 36,
              weight: FontWeight.w700,
              lineHeight: 40,
            ),
          ),
        ),
        m.at(
          x: 24,
          y: 174,
          w: 342,
          h: 24,
          child: Text(
            items.isEmpty
                ? 'Belum ada anggaran aktif di bulan ini.'.tr
                : '@inside masih di dalam batas, @over lewat.'.trParams({
                    'inside': _count(inside, capital: true),
                    'over': _count(over),
                  }),
            style: ink.body(context, size: 16, color: ink.soft, lineHeight: 24),
          ),
        ),
        if (items.isNotEmpty)
          m.at(
            x: 16,
            y: 236,
            w: 358,
            h: height,
            child: DuneGlass(
              radius: 28,
              padding: EdgeInsets.zero,
              child: StoryProgress(
                builder: (context, t) => Stack(
                  children: [
                    for (var i = 0; i < items.length; i++)
                      _row(
                        context,
                        i,
                        items[i],
                        ink,
                        ((t * 1.5) - i * 0.18).clamp(0.0, 1.0),
                      ),
                    for (var i = 1; i < items.length; i++)
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 109.0 * i + 4,
                        height: 1,
                        child: ColoredBox(color: tokens.hairline),
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  String _count(int n, {bool capital = false}) {
    const words = [
      'Nol',
      'Satu',
      'Dua',
      'Tiga',
      'Empat',
      'Lima',
      'Enam',
      'Tujuh',
      'Delapan',
      'Sembilan',
      'Sepuluh',
    ];
    if (n >= words.length || AppLanguage.isEnglish) return '$n';
    return capital ? words[n] : words[n].toLowerCase();
  }

  Widget _row(
    BuildContext context,
    int i,
    BudgetSpend item,
    StoryInk ink,
    double p,
  ) {
    final y = 109.0 * i;
    final pct = item.percent;
    final level = BudgetStatus.levelFor(pct);
    final (label, color) = switch (level) {
      BudgetLevel.safe => ('Aman'.tr, ink.cool),
      BudgetLevel.warning => ('Waspada'.tr, ink.warm),
      BudgetLevel.critical => ('Kritis'.tr, ink.hot),
      BudgetLevel.exceeded => (
        'Lewat'.tr,
        ink.isDay ? const Color(0xFFB02E12) : const Color(0xFFF0603C),
      ),
    };
    final remaining = (1 - pct / 100).clamp(0.0, 1.0);
    return Positioned(
      left: 0,
      right: 0,
      top: y,
      height: 109,
      child: Opacity(
        opacity: p,
        child: Transform.translate(
          offset: Offset(0, (1 - p) * 14),
          child: Stack(
            children: [
              Positioned(
                left: 12,
                top: 18,
                width: 49,
                height: 84,
                child: ExcludeSemantics(
                  child: Image.asset(
                    DuneArt.hourglass(remaining),
                    fit: BoxFit.contain,
                    cacheWidth: 150,
                  ),
                ),
              ),
              Positioned(
                left: 75,
                right: 110,
                top: 25,
                height: 26,
                child: Text(
                  item.budget.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ink.body(
                    context,
                    size: 17,
                    weight: FontWeight.w700,
                    lineHeight: 26,
                  ),
                ),
              ),
              Positioned(
                left: 75,
                right: 110,
                top: 55,
                child: Text(
                  '@used\ndari @limit'.trParams({
                    'used': formatIdr(item.used),
                    'limit': formatIdr(item.budget.amountLimit),
                  }),
                  style: ink.body(
                    context,
                    size: 13,
                    color: ink.soft,
                    lineHeight: 20,
                  ),
                ),
              ),
              Positioned(
                right: 16,
                top: 27,
                child: Transform.rotate(
                  angle: -0.15,
                  child: _Stamp(
                    percent: pct.round(),
                    label: label,
                    color: color,
                    ink: ink,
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

class _Stamp extends StatelessWidget {
  const _Stamp({
    required this.percent,
    required this.label,
    required this.color,
    required this.ink,
  });

  final int percent;
  final String label;
  final Color color;
  final StoryInk ink;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color, width: 2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$percent%',
            style: ink.body(
              context,
              size: 20,
              weight: FontWeight.w800,
              lineHeight: 25,
              color: color,
            ),
          ),
          Text(
            label,
            style: ink.body(
              context,
              size: 12.5,
              weight: FontWeight.w700,
              lineHeight: 20,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Hari tanpa putus (L38): kartu terang di kedua tema, koin Tikus gurun yang
/// bisa diputar dengan ketukan.
class DuneMonthStreak extends StatefulWidget {
  const DuneMonthStreak({super.key, required this.card});

  final MonthlyCardData card;

  @override
  State<DuneMonthStreak> createState() => _DuneMonthStreakState();
}

class _DuneMonthStreakState extends State<DuneMonthStreak> {
  final _coin = GlobalKey<DuneCoinState>();
  late final Future<bool> _earned = _loadEarned();

  Future<bool> _loadEarned() async {
    if (!Get.isRegistered<MedalRepository>()) return true;
    try {
      final all = await Get.find<MedalRepository>().getAll();
      return all.any((e) => e.key == MedalKey.tikusGurun);
    } on Object {
      return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = StoryMetrics.of(context);
    final ink = StoryInk.of(context, fixedDay: true);
    final days = widget.card.streakDays ?? widget.card.recap.daysInMonth;
    final name = MedalKey.tikusGurun.duneName.tr;
    return Stack(
      fit: StackFit.expand,
      children: [
        duneBackdrop(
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
          y: 128,
          w: 200,
          h: 141,
          child: DuneRollNumber(
            '$days',
            style: ink.body(
              context,
              size: 172,
              weight: FontWeight.w600,
              lineHeight: 141,
            ),
          ),
        ),
        m.at(
          x: 229 + (days >= 100 ? 40 : 0),
          y: 188,
          w: 130,
          h: 81,
          child: Text(
            'hari\ntanpa\nputus'.tr,
            style: ink.body(
              context,
              size: 24,
              weight: FontWeight.w700,
              lineHeight: 27,
            ),
          ),
        ),
        m.at(
          x: 24,
          y: 293,
          w: 300,
          child: Text(
            'Kamu mencatat setiap hari di bulan @name, seperti muad’dib yang bertahan dengan sedikit air.'
                .trParams({'name': widget.card.name}),
            style: ink.body(context, size: 16, color: ink.soft, lineHeight: 25),
          ),
        ),
        m.at(
          x: 95,
          y: 652,
          w: 200,
          h: 34,
          child: const _GroundShadow(opacity: 0.32, tint: Color(0xFF3A2410)),
        ),
        m.at(
          x: 100,
          y: 456,
          w: 190,
          h: 190,
          child: FutureBuilder<bool>(
            future: _earned,
            initialData: true,
            builder: (context, snapshot) => Semantics(
              button: true,
              label: 'Lihat medali @name'.trParams({'name': name}),
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _coin.currentState?.spin(),
                child: DuneCoin(
                  key: _coin,
                  medal: MedalKey.tikusGurun,
                  size: 190,
                  earned: snapshot.data ?? true,
                  spinOnShow: snapshot.data ?? true,
                ),
              ),
            ),
          ),
        ),
        m.at(
          x: 0,
          y: 704,
          w: 390,
          h: 25,
          child: FutureBuilder<bool>(
            future: _earned,
            initialData: true,
            builder: (context, snapshot) => Text(
              (snapshot.data ?? true)
                  ? 'Medali baru: @name'.trParams({'name': name})
                  : 'Medali @name belum diraih'.trParams({'name': name}),
              textAlign: TextAlign.center,
              style: ink.body(
                context,
                size: 16,
                weight: FontWeight.w700,
                lineHeight: 25,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Kartu penutup (L39): bejana air setinggi bagian pemasukan yang disimpan,
/// dua tombol, dan gambar yang bisa dibagikan tanpa tombolnya.
class DuneMonthSaved extends StatefulWidget {
  const DuneMonthSaved({super.key, required this.card});

  final MonthlyCardData card;

  @override
  State<DuneMonthSaved> createState() => _DuneMonthSavedState();
}

class _DuneMonthSavedState extends State<DuneMonthSaved> {
  final _shareKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final m = StoryMetrics.of(context);
    final ink = StoryInk.of(context);
    final recap = widget.card.recap;
    final income = recap.income;
    final net = recap.net;
    final kept = income == 0 ? 0 : (net * 100 / income).round();
    final filled = net <= 0 || income == 0
        ? 0.0
        : (net / income).clamp(0.0, 1.0);
    final water = ink.isDay ? ink.soft : const Color(0xFFC9D6E2);
    final amount = ink.isDay ? ink.text : const Color(0xFFCDEBFF);
    final month = recap.month.toString().padLeft(2, '0');
    final lead = net >= 0
        ? 'Kamu menyimpan'.tr
        : 'Pengeluaranmu melebihi pemasukan sebesar'.tr;
    final sentence = income == 0
        ? 'Belum ada pemasukan tercatat bulan ini.'.tr
        : net >= 0
        ? 'Itu @kept% dari @income yang masuk di @name.'.trParams({
            'kept': '$kept',
            'income': formatIdr(income),
            'name': widget.card.name,
          })
        : 'Bulan berikutnya bisa dimulai dari awal.'.tr;
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          key: _shareKey,
          child: Stack(
            fit: StackFit.expand,
            children: [
              duneBackdrop(
                context,
                art: DuneArt.desertNight,
                x: -40,
                y: 0,
                w: 470,
                h: 1019,
                stops: const [0, 0.5, 1],
                night: const [
                  Color(0x33000000),
                  Color(0x00000000),
                  Color(0x99080A12),
                ],
                day: const [
                  Color(0x00000000),
                  Color(0x00000000),
                  Color(0x33E8C890),
                ],
              ),
              m.at(
                x: 75,
                y: 470,
                w: 240,
                h: 40,
                child: const _GroundShadow(opacity: 0.45),
              ),
              m.at(
                x: 86,
                y: 120,
                w: 218,
                h: 372,
                child: DuneVessel(
                  value: filled,
                  initial: 0,
                  width: 218,
                  interactive: true,
                  rippleOnEnter: true,
                ),
              ),
              m.at(
                x: 24,
                y: 516,
                w: 342,
                h: 25,
                child: Text(
                  lead,
                  textAlign: TextAlign.center,
                  style: ink.body(
                    context,
                    size: 16,
                    color: water,
                    lineHeight: 25,
                  ),
                ),
              ),
              m.at(
                x: 24,
                y: 545,
                w: 342,
                h: 48,
                child: Center(
                  child: DuneRollNumber(
                    formatIdr(net.abs()),
                    style: ink.body(
                      context,
                      size: 46,
                      weight: FontWeight.w600,
                      lineHeight: 48,
                      color: amount,
                      features: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              m.at(
                x: 64,
                y: 605,
                w: 262,
                child: Text(
                  sentence,
                  textAlign: TextAlign.center,
                  style: ink.body(
                    context,
                    size: 16,
                    color: water,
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
          child: DuneButton(
            label: 'Simpan sebagai gambar'.tr,
            icon: DuneIcons.bagikan,
            kind: DuneButtonKind.ghost,
            onPressed: () => StoryShare.shareImage(
              key: _shareKey,
              fileName: 'tally-recap-${recap.year}-$month',
              text: 'Tally · ${widget.card.name} ${recap.year}',
            ),
          ),
        ),
        m.at(
          x: 24,
          y: 752,
          w: 342,
          h: 52,
          child: DuneFoil(
            child: DuneButton(
              label: 'Lihat rekap @year'.trParams({'year': '${recap.year}'}),
              onPressed: () => Navigator.of(context).pushReplacement(
                duneRoute(
                  () => YearlyRecapPage(year: recap.year),
                  name: '/YearlyRecapPage',
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
