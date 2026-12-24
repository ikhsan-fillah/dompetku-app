import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/motion/dune_spring.dart';
import '../../../core/theme/dune/dune_assets.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/dune/dune_surface.dart';
import 'dune_monthly_card_data.dart';
import 'dune_story_frame.dart';
import 'dune_story_kit.dart';
import 'dune_tear_ticket.dart';

/// Warna kategori di donat Rekap: urut menurut peringkat.
List<Color> duneCategoryColors({required bool isDay}) => isDay
    ? const [
        Color(0xFFB4570A),
        Color(0xFF7C6A14),
        Color(0xFF7B4FA0),
        Color(0xFF1F6A9C),
        Color(0xFFA83F78),
      ]
    : const [
        Color(0xFFE8862F),
        Color(0xFFD8B66A),
        Color(0xFFB88CE0),
        Color(0xFF5BB4EA),
        Color(0xFFE06BA0),
      ];

/// Latar kartu: gambar pemandangan dan gradasi gelap supaya teks terbaca.
Widget duneBackdrop(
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
}) {
  final m = StoryMetrics.of(context);
  final tokens = DuneTokens.of(context);
  final dayNow = isDay ?? tokens.isDay;
  final colors = dayNow ? day : night;
  return Positioned.fill(
    child: Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: dayNow ? tokens.background : const Color(0xFF140A04)),
        m.art(art, x: x, y: y, w: w, h: h, isDay: dayNow),
        if (colors != null) StoryScrim(stops: stops, colors: colors),
      ],
    ),
  );
}

/// Sampul Rekap bulanan (L30): lorong aula, tinta goresan hari yang
/// tercatat, dan tiket yang disobek untuk membuka kartu berikutnya.
class DuneMonthCover extends StatelessWidget {
  const DuneMonthCover({super.key, required this.card});

  final MonthlyCardData card;

  @override
  Widget build(BuildContext context) {
    final m = StoryMetrics.of(context);
    final ink = StoryInk.of(context);
    final recap = card.recap;
    final name = card.name;
    final last = recap.elapsedDays;
    return Stack(
      fit: StackFit.expand,
      children: [
        duneBackdrop(
          context,
          art: DuneArt.hall,
          x: -36,
          y: -146,
          w: 456,
          h: 987,
          stops: const [0, 0.2, 0.5, 0.74, 1],
          night: const [
            Color(0x80140A04),
            Color(0x00140A04),
            Color(0x00140A04),
            Color(0xD9140A04),
            Color(0xF2140A04),
          ],
          day: const [
            Color(0x33FFF3DC),
            Color(0x00FFF3DC),
            Color(0x00FFF3DC),
            Color(0x99F6DDB2),
            Color(0xCCF0D2A0),
          ],
        ),
        m.at(
          x: 24,
          y: 538,
          w: 342,
          child: DuneWords(
            '${'Ceritamu'.tr}\n${'di bulan @name'.trParams({'name': name})}',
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
          y: 638,
          w: 342,
          h: 24,
          child: Text(
            '1 sampai @days @name @year'.trParams({
              'days': '$last',
              'name': name,
              'year': '${recap.year}',
            }),
            style: ink.body(context, size: 16, color: ink.soft, lineHeight: 24),
          ),
        ),
        m.at(
          x: 24,
          y: 685,
          w: 342,
          child: DuneTally(
            count: card.recordedDays,
            color: ink.warm,
            height: 26,
          ),
        ),
        m.at(
          x: 24,
          y: 726,
          w: 342,
          h: 20,
          child: Text(
            'Satu goresan untuk setiap hari yang kamu catat'.tr,
            style: ink.body(context, size: 13, color: ink.soft, lineHeight: 20),
          ),
        ),
        m.at(
          x: 24,
          y: 762,
          w: 342,
          h: DuneTearTicket.height,
          child: DuneTearTicket(
            label: 'Sobek untuk membuka'.tr,
            hint: '@cards kartu dari @days hari'.trParams({
              'cards': '${card.cardCount}',
              'days': '${recap.daysInMonth}',
            }),
            semanticsLabel: 'Sobek untuk membuka rekap @name'.trParams({
              'name': name,
            }),
            onTorn: () => DuneStoryScope.maybeOf(context)?.next(),
          ),
        ),
      ],
    );
  }
}

/// Total bulan (L31): angka bergulir dan dua tabung berisi pasir setinggi
/// pengeluaran bulan lalu dan bulan ini.
class DuneMonthTotal extends StatelessWidget {
  const DuneMonthTotal({super.key, required this.card});

  final MonthlyCardData card;

  @override
  Widget build(BuildContext context) {
    final m = StoryMetrics.of(context);
    final ink = StoryInk.of(context);
    final recap = card.recap;
    final prev = recap.previousSpent;
    final diff = prev == null ? 0 : recap.spent - prev;
    final perDay = formatIdr(recap.dailyAverage);
    final prevName = card.prevName;
    final bigger = math.max(recap.spent, prev ?? 0);
    final hot = ink.isDay ? ink.text : const Color(0xFFFFB08C);
    final calm = ink.isDay ? ink.text : const Color(0xFFA9DBF8);
    final body = ink.body(context, size: 16, color: ink.soft, lineHeight: 24);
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
          stops: const [0, 0.35, 0.8, 1],
          night: const [
            Color(0xF21A0E08),
            Color(0x66301A0E),
            Color(0x00140A04),
            Color(0xE6140A04),
          ],
          day: const [
            Color(0x66FFF3DC),
            Color(0x00FFF3DC),
            Color(0x00FFF3DC),
            Color(0x66F0D2A0),
          ],
        ),
        m.at(
          x: 24,
          y: 126,
          w: 342,
          h: 25,
          child: Text(
            'Kamu mengeluarkan'.tr,
            style: ink.body(context, size: 16, color: ink.soft, lineHeight: 25),
          ),
        ),
        m.at(
          x: 24,
          y: 155,
          w: 342,
          h: 52,
          child: DuneRollNumber(
            formatIdr(recap.spent),
            style: ink.body(
              context,
              size: 50,
              weight: FontWeight.w600,
              lineHeight: 52,
              features: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        m.at(
          x: 24,
          y: 221,
          w: 342,
          child: prev == null
              ? Text(
                  'Rata-rata @perDay per hari. Belum ada bulan sebelumnya untuk dibandingkan.'
                      .trParams({'perDay': perDay}),
                  style: body,
                )
              : Text.rich(
                  TextSpan(
                    style: body,
                    children: [
                      TextSpan(
                        text: 'Rata-rata @perDay per hari, '.trParams({
                          'perDay': perDay,
                        }),
                      ),
                      TextSpan(
                        text: diff >= 0
                            ? '@amount lebih banyak'.trParams({
                                'amount': formatIdr(diff.abs()),
                              })
                            : '@amount lebih sedikit'.trParams({
                                'amount': formatIdr(diff.abs()),
                              }),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: diff >= 0 ? hot : calm,
                        ),
                      ),
                      TextSpan(
                        text: ' dari @prev.'.trParams({'prev': prevName}),
                      ),
                    ],
                  ),
                ),
        ),
        if (prev != null)
          _Tube(
            x: 70,
            label: formatCompactIdr(prev),
            month: prevName,
            ratio: bigger == 0 ? 0 : prev / bigger,
            current: false,
            ink: ink,
          ),
        _Tube(
          x: prev == null ? 139 : 208,
          label: formatCompactIdr(recap.spent),
          month: card.name,
          ratio: bigger == 0 ? 0 : recap.spent / bigger,
          current: true,
          ink: ink,
        ),
      ],
    );
  }
}

class _Tube extends StatelessWidget {
  const _Tube({
    required this.x,
    required this.label,
    required this.month,
    required this.ratio,
    required this.current,
    required this.ink,
  });

  final double x;
  final String label;
  final String month;
  final double ratio;
  final bool current;
  final StoryInk ink;

  static const _inner = 290.0;

  @override
  Widget build(BuildContext context) {
    final m = StoryMetrics.of(context);
    final colors = current
        ? const [Color(0xFFFFC88A), Color(0xFFE8862F), Color(0xFF8A4313)]
        : const [Color(0xFFC9A97C), Color(0xFF9A7650), Color(0xFF6B4A2C)];
    return Stack(
      children: [
        m.at(
          x: x,
          y: 392,
          w: 112,
          h: 25,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: ink.body(
              context,
              size: 16,
              weight: FontWeight.w700,
              lineHeight: 25,
            ),
          ),
        ),
        m.at(
          x: x,
          y: 426,
          w: 112,
          h: 320,
          child: DuneGlass(
            radius: 30,
            padding: EdgeInsets.zero,
            child: StoryProgress(
              delay: Duration(milliseconds: current ? 260 : 120),
              builder: (context, v) => Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    height: math.max(0, _inner * ratio * v.clamp(0.0, 1.05)),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(23),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: colors,
                      ),
                      border: Border(
                        top: BorderSide(
                          color: Colors.white.withValues(alpha: 0.45),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        m.at(
          x: x,
          y: 758,
          w: 112,
          h: 22,
          child: Text(
            month,
            textAlign: TextAlign.center,
            style: ink.body(
              context,
              size: 14,
              weight: FontWeight.w600,
              lineHeight: 22,
              color: current ? ink.text : ink.soft,
            ),
          ),
        ),
      ],
    );
  }
}

/// Setiap hari (L32): kalender berpanas. Hari termahal paling terang, hari
/// tanpa belanja bergaris putus.
class DuneMonthDays extends StatefulWidget {
  const DuneMonthDays({super.key, required this.card});

  final MonthlyCardData card;

  @override
  State<DuneMonthDays> createState() => _DuneMonthDaysState();
}

class _DuneMonthDaysState extends State<DuneMonthDays>
    with SingleTickerProviderStateMixin {
  static const _cell = 42.0;
  static const _pitch = 48.0;

  MonthlyCardData get card => widget.card;

  /// Riak dari tanggal yang diketuk (W20 `panas`): gelombang menjalar ke kotak
  /// sekitarnya. Tanpa animasi sistem hanya tanggal terpilih yang berubah.
  late final AnimationController _ripple = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  int? _picked;
  int _origin = 0;

  @override
  void dispose() {
    _ripple.dispose();
    super.dispose();
  }

  void _pick(int day, int slot) {
    AppHaptics.tick();
    setState(() {
      _picked = day;
      _origin = slot;
    });
    if (!(MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
      _ripple.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = StoryMetrics.of(context);
    final ink = StoryInk.of(context);
    final recap = card.recap;
    final days = recap.daysInMonth;
    final offset = DateTime(recap.year, recap.month, 1).weekday - 1;
    final heaviest = recap.heaviestDay;
    final maxDay = recap.dailySpend.fold<int>(0, (a, b) => b > a ? b : a);
    final headers = card.weekdayHeaders;
    final heat = _HeatColors.of(ink.isDay);
    final headerStyle = ink.body(
      context,
      size: 12,
      color: ink.isDay ? const Color(0xFF5A4636) : const Color(0xFFCFC8D4),
      lineHeight: 23,
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        duneBackdrop(
          context,
          art: DuneArt.desertNight,
          x: -40,
          y: 0,
          w: 470,
          h: 1019,
          night: const [Color(0x33000000), Color(0x00000000)],
          day: const [Color(0x00000000), Color(0x00000000)],
          stops: const [0, 1],
        ),
        m.at(
          x: 24,
          y: 126,
          w: 342,
          child: DuneWords(
            'Ada hari yang tenang,\nada hari yang ramai'.tr,
            style: ink.body(
              context,
              size: 30,
              weight: FontWeight.w700,
              lineHeight: 33,
            ),
          ),
        ),
        m.at(
          x: 16,
          y: 220,
          w: 358,
          h: 343,
          child: DunePanel(
            radius: 28,
            padding: EdgeInsets.zero,
            child: const SizedBox.expand(),
          ),
        ),
        for (var c = 0; c < 7; c++)
          m.at(
            x: 30 + _pitch * c,
            y: 236,
            w: _cell,
            h: 23,
            child: Text(
              headers[c],
              textAlign: TextAlign.center,
              style: headerStyle,
            ),
          ),
        m.at(
          x: 0,
          y: 0,
          w: 390,
          h: 600,
          child: StoryChart(
            label: heaviest == null
                ? 'Tidak ada belanja bulan ini.'.tr
                : 'Belanja per hari. Hari termahal tanggal @day sebesar @amount; @quiet hari tanpa belanja. Ketuk tanggal untuk melihat jumlahnya.'
                      .trParams({
                        'day': '$heaviest',
                        'amount': formatIdr(recap.dailySpend[heaviest - 1]),
                        'quiet': '${recap.noSpendDays}',
                      }),
            child: StoryProgress(
              builder: (context, t) => AnimatedBuilder(
                animation: _ripple,
                builder: (context, _) => Stack(
                  children: [
                    for (var d = 0; d < days; d++)
                      _dayCell(
                        context,
                        day: d + 1,
                        slot: offset + d,
                        value: recap.dailySpend[d],
                        maxDay: maxDay,
                        future: d >= recap.elapsedDays,
                        isHeaviest: heaviest == d + 1,
                        heavySlot: heaviest == null ? 0 : offset + heaviest - 1,
                        t: t,
                        heat: heat,
                        ink: ink,
                        m: m,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (_picked != null)
          m.at(
            x: 24,
            y: 580,
            w: 342,
            h: 30,
            child: Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: ink.isDay
                      ? const Color(0xE6FFF8EC)
                      : const Color(0xE62A1810),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Text(
                    '$_picked ${card.short}  ·  ${formatIdr(recap.dailySpend[_picked! - 1])}',
                    style: ink.body(
                      context,
                      size: 13,
                      weight: FontWeight.w700,
                      lineHeight: 30,
                    ),
                  ),
                ),
              ),
            ),
          ),
        m.at(
          x: 24,
          y: 664,
          w: 163,
          child: _Stat(
            label: 'Hari termahal'.tr,
            value: heaviest == null ? '—' : '$heaviest ${card.short}',
            valueColor: ink.warm,
            sub: heaviest == null
                ? ''
                : formatIdr(recap.dailySpend[heaviest - 1]),
            ink: ink,
          ),
        ),
        m.at(
          x: 203,
          y: 664,
          w: 163,
          child: _Stat(
            label: 'Hari tanpa belanja'.tr,
            value: '${recap.noSpendDays} ${'hari'.tr}',
            valueColor: ink.cool,
            sub: 'bertanda garis putus'.tr,
            ink: ink,
          ),
        ),
      ],
    );
  }

  Widget _dayCell(
    BuildContext context, {
    required int day,
    required int slot,
    required int value,
    required int maxDay,
    required bool future,
    required bool isHeaviest,
    required int heavySlot,
    required double t,
    required _HeatColors heat,
    required StoryInk ink,
    required StoryMetrics m,
  }) {
    final col = slot % 7;
    final row = slot ~/ 7;
    // Gelombang dari hari termahal ke sekitarnya (`panas`).
    final dist = (slot - heavySlot).abs();
    final p = ((t * 1.7) - dist * 0.045).clamp(0.0, 1.0);
    // Riak: puncak gelombang berada di jarak (kotak) sebesar r * 9 dari asal.
    final r = _ripple.value;
    final ring =
        (slot ~/ 7 - _origin ~/ 7).abs() + (slot % 7 - _origin % 7).abs();
    final bump = _ripple.isAnimating && r > 0
        ? math.max(0.0, 1 - (ring - r * 9).abs() / 1.6) * (1 - r)
        : 0.0;
    final picked = _picked == day;
    final ratio = maxDay == 0 ? 0.0 : value / maxDay;
    final strong = ratio >= 0.5 || isHeaviest;
    final label = Text(
      '$day',
      style: ink.body(
        context,
        size: 14,
        weight: FontWeight.w600,
        lineHeight: 42,
        color: future
            ? heat.dim
            : value == 0
            ? heat.empty
            : strong
            ? const Color(0xFF1A0F08)
            : heat.label,
      ),
    );
    Widget cell;
    if (future) {
      cell = Center(child: label);
    } else if (value == 0) {
      cell = CustomPaint(
        foregroundPainter: _DashPainter(heat.empty.withValues(alpha: 0.55)),
        child: Center(child: label),
      );
    } else {
      final color = Color.lerp(heat.low, heat.high, ratio.clamp(0.0, 1.0))!;
      cell = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: isHeaviest
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFFFD7A0), Color(0xFFF08A36)],
                )
              : LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color.lerp(color, Colors.white, 0.1)!,
                    Color.lerp(color, Colors.black, 0.12)!,
                  ],
                ),
          boxShadow: isHeaviest
              ? const [BoxShadow(color: Color(0x80F0883A), blurRadius: 18)]
              : null,
        ),
        child: Center(child: label),
      );
    }
    return Positioned(
      left: 30 + _pitch * col,
      top: 265 + _pitch * row + m.inset,
      width: _cell,
      height: _cell,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: future ? null : () => _pick(day, slot),
        child: Opacity(
          opacity: p,
          child: Transform.scale(
            scale: (0.8 + 0.2 * p) * (1 + 0.22 * bump),
            child: picked
                ? DecoratedBox(
                    position: DecorationPosition.foreground,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: ink.isDay
                            ? const Color(0xFF3E2A18)
                            : const Color(0xFFFFE6C2),
                        width: 2,
                      ),
                    ),
                    child: cell,
                  )
                : cell,
          ),
        ),
      ),
    );
  }
}

class _HeatColors {
  const _HeatColors({
    required this.low,
    required this.high,
    required this.label,
    required this.empty,
    required this.dim,
  });

  factory _HeatColors.of(bool isDay) => isDay
      ? const _HeatColors(
          low: Color(0xFFF4E0C4),
          high: Color(0xFFEFA05A),
          label: Color(0xFF432E1E),
          empty: Color(0xFF6A5440),
          dim: Color(0x666A5440),
        )
      : const _HeatColors(
          low: Color(0xFF55423A),
          high: Color(0xFFC98650),
          label: Color(0xFFF1E6D2),
          empty: Color(0xFFC9C3CF),
          dim: Color(0x66C9C3CF),
        );

  final Color low;
  final Color high;
  final Color label;
  final Color empty;
  final Color dim;
}

class _DashPainter extends CustomPainter {
  const _DashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          const Radius.circular(12),
        ).deflate(0.75),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 8) {
        canvas.drawPath(
          metric.extractPath(d, math.min(d + 4, metric.length)),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.sub,
    required this.ink,
  });

  final String label;
  final String value;
  final Color valueColor;
  final String sub;
  final StoryInk ink;

  @override
  Widget build(BuildContext context) {
    final soft = ink.isDay ? ink.soft : const Color(0xFFCFC8D4);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: ink.body(context, size: 13, color: soft, lineHeight: 20),
        ),
        Text(
          value,
          style: ink.body(
            context,
            size: 26,
            weight: FontWeight.w700,
            color: valueColor,
            lineHeight: 40,
          ),
        ),
        Text(
          sub,
          style: ink.body(context, size: 13, color: soft, lineHeight: 20),
        ),
      ],
    );
  }
}

/// Kategori teratas (L33): donat kategori melingkari bulan, persentase besar
/// di tengah, dan empat kategori berikutnya sebagai legenda.
class DuneMonthCategory extends StatefulWidget {
  const DuneMonthCategory({super.key, required this.card});

  final MonthlyCardData card;

  @override
  State<DuneMonthCategory> createState() => _DuneMonthCategoryState();
}

class _DuneMonthCategoryState extends State<DuneMonthCategory> {
  /// Potongan yang sedang mekar (W20 `donat`); awalnya yang terbesar.
  int _selected = 0;

  MonthlyCardData get card => widget.card;

  void _select(int i) {
    if (i == _selected) return;
    AppHaptics.tick();
    setState(() => _selected = i);
  }

  /// Potongan yang terkena ketukan di [p] (koordinat kartu), atau null bila
  /// ketukan jauh dari cincin.
  int? _hit(Offset p, List<double> share) {
    const center = Offset(195, 293);
    final d = p - center;
    if ((d.distance - 139).abs() > 34) return null;
    var a = math.atan2(d.dy, d.dx) + math.pi / 2;
    if (a < 0) a += 2 * math.pi;
    var end = 0.0;
    for (var i = 0; i < share.length; i++) {
      end += share[i] * 2 * math.pi;
      if (a <= end) return i;
    }
    return share.length - 1;
  }

  @override
  Widget build(BuildContext context) {
    final m = StoryMetrics.of(context);
    final ink = StoryInk.of(context);
    final recap = card.recap;
    final cats = recap.topCategories.take(5).toList();
    if (cats.isEmpty || recap.spent == 0) {
      return Stack(
        fit: StackFit.expand,
        children: [
          duneBackdrop(
            context,
            art: DuneArt.nightFixed,
            x: -40,
            y: 0,
            w: 470,
            h: 1019,
            night: const [Color(0xB3140A04), Color(0xB3140A04)],
          ),
          Center(
            child: Text(
              'Tidak ada pengeluaran bulan ini.'.tr,
              style: ink.body(context, size: 16, color: ink.soft),
            ),
          ),
        ],
      );
    }
    if (_selected >= cats.length) _selected = 0;
    final top = cats[_selected];
    final pct = (top.total * 100 / recap.spent).round();
    final share = [for (final c in cats) c.total / recap.spent];
    final nameOf = card.categoryName;
    final palette = duneCategoryColors(isDay: ink.isDay);
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.45),
                radius: 0.85,
                colors: ink.isDay
                    ? const [Color(0xFFF3DFC0), Color(0xFFE8D5B6)]
                    : const [Color(0xFF3A1D0E), Color(0xFF130C09)],
              ),
            ),
          ),
        ),
        // Cahaya di sekeliling bulan.
        Positioned(
          left: -5 * m.k,
          top: 93 * m.k,
          width: 400 * m.k,
          height: 400 * m.k,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: ink.isDay
                    ? const [
                        Color(0x00F6E6C8),
                        Color(0x66FFF0D8),
                        Color(0x00F3DFC0),
                      ]
                    : const [
                        Color(0x00E8862F),
                        Color(0x40E8862F),
                        Color(0x00E8862F),
                      ],
                stops: const [0, 0.6, 1],
              ),
            ),
          ),
        ),
        Positioned(
          left: 73 * m.k,
          top: 172 * m.k,
          width: 244 * m.k,
          height: 244 * m.k,
          child: ClipOval(
            child: ColorFiltered(
              colorFilter: ink.isDay
                  ? const ColorFilter.mode(Color(0x33FFE6C2), BlendMode.srcATop)
                  : const ColorFilter.mode(Color(0x00000000), BlendMode.dst),
              child: ColorFiltered(
                colorFilter: const ColorFilter.mode(
                  Color(0xFFEBA070),
                  BlendMode.modulate,
                ),
                child: const DuneImage(DuneArt.moonLargeFull, isDay: false),
              ),
            ),
          ),
        ),
        m.at(
          x: 0,
          y: 0,
          w: 390,
          h: 460,
          child: StoryChart(
            label: 'Pengeluaran per kategori: @items.'.trParams({
              'items': StoryChart.join([
                for (var i = 0; i < cats.length; i++)
                  '${nameOf(cats[i].categoryId)} ${(cats[i].total * 100 / recap.spent).round()}%',
              ]),
            }),
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTapUp: (d) {
                final i = _hit(d.localPosition, share);
                if (i != null) _select(i);
              },
              child: StoryProgress(
                builder: (context, t) => DuneSpringBuilder(
                  target: _selected.toDouble(),
                  spring: DuneSprings.pantul,
                  builder: (context, s, _) => CustomPaint(
                    painter: _DonutPainter(
                      shares: share,
                      colors: palette,
                      progress: t.clamp(0.0, 1.0),
                      center: const Offset(195, 293),
                      radius: 139,
                      stroke: 14,
                      bloom: s,
                      bloomRamp: ((t - 0.6) / 0.4).clamp(0.0, 1.0),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        m.at(
          x: 0,
          y: 232,
          w: 390,
          h: 120,
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                DuneRollNumber(
                  '$pct',
                  key: ValueKey('pct-$_selected'),
                  style: ink.body(
                    context,
                    size: 84,
                    weight: FontWeight.w700,
                    lineHeight: 100,
                  ),
                ),
                Text(
                  '%',
                  style: ink.body(
                    context,
                    size: 40,
                    weight: FontWeight.w700,
                    lineHeight: 50,
                  ),
                ),
              ],
            ),
          ),
        ),
        m.at(
          x: 24,
          y: 484,
          w: 342,
          h: 59,
          child: DuneWords(
            nameOf(top.categoryId),
            key: ValueKey('nama-$_selected'),
            style: ink.body(
              context,
              size: 54,
              weight: FontWeight.w700,
              lineHeight: 59,
            ),
          ),
        ),
        m.at(
          x: 24,
          y: 551,
          w: 342,
          child: Text(
            (_selected == 0
                    ? 'Kategori terbesarmu. @total dari @count pembelian.'
                    : '@pct% dari semua pengeluaranmu.\n@total dari @count pembelian.')
                .trParams({
                  'pct': '$pct',
                  'total': formatIdr(top.total),
                  'count': '${top.count}',
                }),
            style: ink.body(context, size: 16, color: ink.soft, lineHeight: 24),
          ),
        ),
        for (var k = 0, n = 0; k < cats.length; k++)
          if (k != _selected)
            _legend(
              context,
              m: m,
              ink: ink,
              color: palette[k % palette.length],
              name: nameOf(cats[k].categoryId),
              pct: (cats[k].total * 100 / recap.spent).round(),
              col: n % 2,
              row: n++ ~/ 2,
              onTap: () => _select(k),
            ),
      ],
    );
  }

  Widget _legend(
    BuildContext context, {
    required StoryMetrics m,
    required StoryInk ink,
    required Color color,
    required String name,
    required int pct,
    required int col,
    required int row,
    required VoidCallback onTap,
  }) {
    final x = col == 0 ? 24.0 : 208.0;
    final y = 640.0 + 34 * row;
    return Stack(
      children: [
        m.at(
          x: x - 6,
          y: y - 4,
          w: 170,
          h: 30,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
          ),
        ),
        m.at(
          x: x,
          y: y + 6,
          w: 10,
          h: 10,
          child: DecoratedBox(
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ),
        m.at(
          x: x + 19,
          y: y,
          w: 112,
          h: 22,
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ink.body(context, size: 14, lineHeight: 22),
          ),
        ),
        m.at(
          x: x + 112,
          y: y,
          w: 46,
          h: 22,
          child: Text(
            '$pct%',
            textAlign: TextAlign.right,
            style: ink.body(
              context,
              size: 14,
              weight: FontWeight.w700,
              lineHeight: 22,
            ),
          ),
        ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({
    required this.shares,
    required this.colors,
    required this.progress,
    required this.center,
    required this.radius,
    required this.stroke,
    this.bloom = 0,
    this.bloomRamp = 1,
  });

  /// Indeks potongan yang mekar (nilai pegas, boleh pecahan dan melampaui).
  final double bloom;

  /// 0 sampai 1: mekar baru terasa setelah cincin selesai menyapu.
  final double bloomRamp;

  final List<double> shares;
  final List<Color> colors;
  final double progress;
  final Offset center;
  final double radius;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    // Celah antar busur: dua tutup bulat ditambah sedikit napas.
    final gap = (stroke + 8) / radius;
    var start = -math.pi / 2 + gap / 2;
    var drawn = 0.0;
    final budget = progress * 2 * math.pi;
    for (var i = 0; i < shares.length; i++) {
      final full = shares[i] * 2 * math.pi;
      final sweep = full - gap;
      if (sweep <= 0) {
        start += full;
        drawn += full;
        continue;
      }
      final visible = math.min(sweep, math.max(0.0, budget - drawn));
      drawn += full;
      if (visible > 0.001) {
        canvas.drawArc(
          rect,
          start + (stroke / 2) / radius,
          math.max(0.001, visible - stroke / radius),
          false,
          Paint()
            ..color = colors[i % colors.length]
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth =
                stroke +
                9 * bloomRamp * (1 - (i - bloom).abs()).clamp(0.0, 1.3),
        );
      }
      start += full;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.progress != progress ||
      old.shares != shares ||
      old.bloom != bloom ||
      old.bloomRamp != bloomRamp;
}
