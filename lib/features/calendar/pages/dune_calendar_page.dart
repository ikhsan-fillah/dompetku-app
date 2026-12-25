import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/i18n/app_language.dart';
import '../../../core/state/resource_state.dart';
import '../../../core/theme/dune/dune_assets.dart';
import '../../../core/theme/dune/dune_icons.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/formatter.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../../core/widgets/dune/dune_button.dart';
import '../../../core/widgets/dune/dune_list.dart';
import '../../../core/widgets/dune/dune_press.dart';
import '../../../core/widgets/dune/dune_surface.dart';
import '../controllers/calendar_controller.dart';
import '../services/spending_calendar_service.dart';

/// Isi Kalender bertema Dune (L14): bulan besar, kisi hari dengan bulan kecil
/// yang makin penuh, keterangan, lalu kaca rincian hari terpilih.
/// Koordinat mengikuti bingkai 390 × 844, dihitung dari bawah bilah judul.
class DuneCalendarBody extends StatelessWidget {
  const DuneCalendarBody({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<CalendarController>();
    return Obx(() {
      final state = controller.state.value;
      final days = state.data;
      final month = controller.month.value;
      final selected = controller.selected.value;
      final streak = controller.streak.value;
      // Rincian membaca pilihan dan galat; Obx perlu mengamatinya di sini.
      final failure = controller.actionError.value;
      if (days == null) {
        if (state.status == ResourceStatus.error) {
          return Center(
            child: DuneMessage(
              icon: DuneIcons.peringatan,
              title: state.message ?? 'Gagal memuat kalender.'.tr,
              action: DuneButton(
                label: 'Coba lagi'.tr,
                onPressed: controller.load,
              ),
            ),
          );
        }
        return const ListSkeleton();
      }
      return _Scroll(
        controller: controller,
        days: days,
        month: month,
        selected: selected,
        streak: streak,
        failure: failure,
      );
    });
  }
}

class _Scroll extends StatefulWidget {
  const _Scroll({
    required this.controller,
    required this.days,
    required this.month,
    required this.selected,
    required this.streak,
    required this.failure,
  });

  final CalendarController controller;
  final List<CalendarDay> days;
  final DateTime month;
  final DateTime? selected;
  final int streak;
  final String? failure;

  @override
  State<_Scroll> createState() => _ScrollState();
}

class _ScrollState extends State<_Scroll> with SingleTickerProviderStateMixin {
  late final AnimationController _ripple = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  Offset _rippleFrom = Offset.zero;
  double _drag = 0;

  @override
  void dispose() {
    _ripple.dispose();
    super.dispose();
  }

  void _tap(DateTime date, Offset center) {
    AppHaptics.sel();
    widget.controller.select(date);
    if (MediaQuery.disableAnimationsOf(context)) return;
    setState(() => _rippleFrom = center);
    _ripple.forward(from: 0);
  }

  Future<void> _patch(CalendarDay day) async {
    AppHaptics.lift();
    Future<void>.delayed(const Duration(milliseconds: 200), AppHaptics.press);
    await widget.controller.patch(day);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final controller = widget.controller;
    final month = widget.month;
    final today = controller.today;
    final lead = DateTime(month.year, month.month).weekday - 1;
    final cells = <CalendarDay?>[
      for (var i = 0; i < lead; i++) null,
      ...widget.days,
    ];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    final showYear = month.year != today.year;
    final selected = widget.selected;
    CalendarDay? selectedDay;
    for (final d in widget.days) {
      if (d.date == selected) selectedDay = d;
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 152,
            child: Stack(
              children: [
                Positioned(
                  left: 24,
                  top: 24,
                  right: 150,
                  child: Semantics(
                    header: true,
                    child: Text(
                      showYear
                          ? '${AppLanguage.monthLong(month.month)} ${month.year}'
                          : AppLanguage.monthLong(month.month),
                      key: const Key('calendar-month'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DuneText.title(context, size: 30).copyWith(
                        height: 1.55,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 24,
                  top: 75,
                  width: 172,
                  child: Text(
                    'Makin penuh bulannya, makin banyak belanjanya'.tr,
                    style: DuneText.body(
                      context,
                      size: 14,
                      weight: FontWeight.w400,
                      color: tokens.textSoft,
                      height: 1.5,
                    ),
                  ),
                ),
                Positioned(
                  left: 282,
                  top: 104,
                  child: _Arrow(
                    key: const Key('calendar-prev'),
                    icon: DuneIcons.kembali,
                    label: 'Bulan sebelumnya'.tr,
                    onTap: controller.previousMonth,
                  ),
                ),
                Positioned(
                  left: 330,
                  top: 104,
                  child: _Arrow(
                    key: const Key('calendar-next'),
                    icon: DuneIcons.kanan,
                    label: 'Bulan berikutnya'.tr,
                    onTap: controller.canGoNext ? controller.nextMonth : null,
                  ),
                ),
              ],
            ),
          ),
          ExcludeSemantics(
            child: SizedBox(
              height: 19,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    for (final name in const [
                      'Sen',
                      'Sel',
                      'Rab',
                      'Kam',
                      'Jum',
                      'Sab',
                      'Min',
                    ])
                      Expanded(
                        child: Center(
                          child: Text(
                            name.tr,
                            style: DuneText.body(
                              context,
                              size: 12,
                              weight: FontWeight.w600,
                              color: tokens.textMuted,
                              height: 1.6,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragStart: (_) => _drag = 0,
            onHorizontalDragUpdate: (d) => _drag += d.delta.dx,
            onHorizontalDragEnd: (d) {
              final v = d.primaryVelocity ?? 0;
              if (_drag > 60 || v > 500) {
                AppHaptics.tick();
                controller.previousMonth();
              } else if ((_drag < -60 || v < -500) && controller.canGoNext) {
                AppHaptics.tick();
                controller.nextMonth();
              }
            },
            child: SizedBox(
              height: 360,
              child: LayoutBuilder(
                builder: (context, box) {
                  // 52 px per kolom pada bingkai 390; menyempit di layar kecil.
                  final pitch = (box.maxWidth - 26) / 7;
                  return Stack(
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: AnimatedBuilder(
                        animation: _ripple,
                        builder: (context, _) => CustomPaint(
                          painter: _RipplePainter(
                            progress: _ripple.value,
                            from: _rippleFrom,
                            color: tokens.accent,
                          ),
                        ),
                      ),
                    ),
                  ),
                  for (var i = 0; i < cells.length; i++)
                    if (cells[i] != null)
                      Positioned(
                        left: 14.0 + (i % 7) * pitch,
                        top: (i ~/ 7) * 60.0,
                        width: pitch - 2,
                        height: 56,
                        child: _DayCell(
                          day: cells[i]!,
                          selected: cells[i]!.date == selected,
                          isToday: cells[i]!.date == today,
                          isFuture: cells[i]!.date.isAfter(today),
                          onTap: () => _tap(
                            cells[i]!.date,
                            Offset(
                              14.0 + (i % 7) * pitch + (pitch - 2) / 2,
                              (i ~/ 7) * 60.0 + 28,
                            ),
                          ),
                        ),
                      ),
                ],
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 5),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: _Legend(streak: widget.streak),
          ),
          const SizedBox(height: 38),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _Detail(
              controller: controller,
              day: selectedDay,
              failure: widget.failure,
              onPatch: _patch,
            ),
          ),
        ],
      ),
    );
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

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
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tokens.panelTop,
                border: Border.all(
                  color: tokens.controlRim.withValues(
                    alpha: onTap == null ? 0.3 : 1,
                  ),
                ),
              ),
              child: Icon(
                icon,
                size: 16,
                color: onTap == null
                    ? tokens.textMuted.withValues(alpha: 0.4)
                    : tokens.text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.streak});

  final int streak;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final style = DuneText.body(
      context,
      size: 12.5,
      weight: FontWeight.w400,
      color: tokens.textSoft,
      height: 1.5,
    );
    Widget dot({required bool ring}) => Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: ring ? null : DuneTokens.night.accent.withValues(alpha: 0.75),
        border: ring ? Border.all(color: tokens.earn, width: 2) : null,
      ),
    );
    Widget item(bool ring, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        dot(ring: ring),
        const SizedBox(width: 8),
        Flexible(child: Text(label, style: style)),
      ],
    );
    // Wrap: di layar sempit atau teks besar keterangan turun ke baris baru.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Wrap(
            spacing: 22,
            runSpacing: 4,
            children: [
              item(true, 'Tanpa belanja'.tr),
              item(false, 'Hari boros'.tr),
            ],
          ),
        ),
        if (streak > 0) ...[
          const SizedBox(width: 12),
          Text(
            'Runtun @count hari'.trParams({'count': '$streak'}),
            key: const Key('calendar-streak'),
            style: style.copyWith(color: tokens.textMuted),
          ),
        ],
      ],
    );
  }
}

class _DayCell extends StatefulWidget {
  const _DayCell({
    required this.day,
    required this.selected,
    required this.isToday,
    required this.isFuture,
    required this.onTap,
  });

  final CalendarDay day;
  final bool selected;
  final bool isToday;
  final bool isFuture;
  final VoidCallback onTap;

  @override
  State<_DayCell> createState() => _DayCellState();
}

class _DayCellState extends State<_DayCell>
    with SingleTickerProviderStateMixin {
  /// Gerak `tambal`: garis retak terisi emas, lalu cincin biru.
  late final AnimationController _patch = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    value: 1,
  );

  @override
  void didUpdateWidget(_DayCell old) {
    super.didUpdateWidget(old);
    if (!old.day.noSpend && widget.day.noSpend) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _patch.value = 1;
      } else {
        _patch.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _patch.dispose();
    super.dispose();
  }

  String _label() {
    final day = widget.day;
    final head = '${day.date.day} ${AppLanguage.monthLong(day.date.month)}';
    final info = widget.isFuture
        ? 'Belum tiba'.tr
        : day.noSpend
        ? 'Ditandai tidak belanja'.tr
        : day.spent > 0
        ? 'Pengeluaran @amount'.trParams({'amount': formatIdr(day.spent)})
        : day.count > 0
        ? 'Tanpa pengeluaran'.tr
        : 'Belum ada catatan'.tr;
    return '$head, $info';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final day = widget.day;
    final dim = widget.isFuture;
    final glow = tokens.isDay ? tokens.accent : DuneTokens.night.gold;
    return Semantics(
      button: true,
      selected: widget.selected,
      label: _label(),
      excludeSemantics: true,
      onTap: widget.onTap,
      child: DunePress(
        child: GestureDetector(
          key: Key('calendar-day-${day.date.day}'),
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 220),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: widget.selected ? glow.withValues(alpha: 0.2) : null,
              border: Border.all(
                color: widget.selected ? glow : const Color(0x00000000),
                width: 1.5,
              ),
            ),
            child: Column(
              children: [
                const SizedBox(height: 1),
                // Kotak hari berukuran tetap: angkanya mengecil bila teks besar.
                SizedBox(
                  height: 19,
                  child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                  '${day.date.day}',
                  maxLines: 1,
                  style: DuneText.body(
                    context,
                    size: 12.5,
                    weight: widget.isToday ? FontWeight.w700 : FontWeight.w600,
                    color: widget.isToday
                        ? tokens.accent
                        : dim
                        ? tokens.textMuted
                        : tokens.text,
                    height: 1.5,
                  ),
                  ),
                  ),
                ),
                const SizedBox(height: 4),
                AnimatedBuilder(
                  animation: _patch,
                  builder: (context, _) => SizedBox.square(
                    dimension: 26,
                    child: _marker(tokens),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _marker(DuneTokens tokens) {
    final day = widget.day;
    if (widget.isFuture) {
      return CustomPaint(
        painter: _RingPainter(color: tokens.textMuted.withValues(alpha: 0.4)),
      );
    }
    if (day.noSpend) {
      final t = _patch.value;
      if (t < 1) {
        // Retak terisi emas dulu, baru berubah menjadi cincin biru.
        return CustomPaint(
          painter: _CrackPainter(
            color: tokens.textMuted,
            gold: DuneTokens.night.gold,
            progress: Curves.easeOutCubic.transform((t * 1.4).clamp(0.0, 1.0)),
            fade: ((t - 0.7) / 0.3).clamp(0.0, 1.0),
            ring: tokens.earn,
          ),
        );
      }
      return CustomPaint(painter: _RingPainter(color: tokens.earn, width: 2));
    }
    if (day.count == 0) {
      return CustomPaint(
        painter: _CrackPainter(
          color: tokens.textMuted,
          gold: DuneTokens.night.gold,
          progress: 0,
          fade: 0,
          ring: tokens.earn,
        ),
      );
    }
    if (day.splurge) return _Sun(isDay: tokens.isDay);
    return _PhaseMoon(fill: day.fill, tokens: tokens);
  }
}

/// Hari boros: bulan purnama yang menyala.
class _Sun extends StatelessWidget {
  const _Sun({required this.isDay});

  final bool isDay;

  @override
  Widget build(BuildContext context) {
    final glow = DuneTokens.night.gold;
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          center: Alignment(-0.2, -0.3),
          colors: [Color(0xFFFFE6A8), Color(0xFFF2A640)],
        ),
        boxShadow: [
          BoxShadow(
            color: glow.withValues(alpha: isDay ? 0.55 : 0.5),
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
      ),
    );
  }
}

/// Bulan harian: gambar bulan Krelln, bagian yang belum terisi digelapkan.
class _PhaseMoon extends StatelessWidget {
  const _PhaseMoon({required this.fill, required this.tokens});

  final double fill;
  final DuneTokens tokens;

  @override
  Widget build(BuildContext context) {
    final shade = tokens.isDay
        ? Color.lerp(tokens.background, tokens.textSoft, 0.2)!
        : Color.lerp(tokens.background, const Color(0xFF000000), 0.35)!;
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipOval(
          child: ColorFiltered(
            colorFilter: const ColorFilter.matrix(<double>[
              1.2, 0, 0, 0, 10, //
              0, 1.18, 0, 0, 8, //
              0, 0, 1.05, 0, 2, //
              0, 0, 0, 1, 0, //
            ]),
            child: DuneImage(DuneArt.moonLargeFull, isDay: false),
          ),
        ),
        CustomPaint(
          painter: _ShadePainter(
            fill: fill,
            shade: shade,
            rim: tokens.isDay
                ? tokens.textMuted.withValues(alpha: 0.5)
                : tokens.textMuted.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }
}

class _ShadePainter extends CustomPainter {
  _ShadePainter({required this.fill, required this.shade, required this.rim});

  final double fill;
  final Color shade;
  final Color rim;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final circle = Path()..addOval(Rect.fromCircle(center: c, radius: r));
    final f = fill.clamp(0.0, 1.0);
    final Path unlit;
    if (f < 0.03) {
      unlit = circle;
    } else if (f > 0.97) {
      unlit = Path();
    } else {
      unlit = Path.combine(PathOperation.difference, circle, _lit(c, r, f));
    }
    canvas.drawPath(unlit, Paint()..color = shade.withValues(alpha: 0.92));
    canvas.drawCircle(
      c,
      r - 0.6,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = rim,
    );
  }

  static Path _lit(Offset c, double r, double f) {
    final circle = Rect.fromCircle(center: c, radius: r);
    final rx = r * (1 - 2 * f).abs();
    final ellipse = Rect.fromLTRB(c.dx - rx, c.dy - r, c.dx + rx, c.dy + r);
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..arcTo(circle, -math.pi / 2, math.pi, false);
    if (f < 0.5) {
      path.arcTo(ellipse, math.pi / 2, -math.pi, false);
    } else {
      path.arcTo(ellipse, math.pi / 2, math.pi, false);
    }
    return path..close();
  }

  @override
  bool shouldRepaint(_ShadePainter old) =>
      old.fill != fill || old.shade != shade || old.rim != rim;
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.color, this.width = 1.2});

  final Color color;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(
      size.center(Offset.zero),
      size.shortestSide / 2 - width / 2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.color != color || old.width != width;
}

/// Hari terlewat tanpa catatan: bulan retak. Saat ditambal ([progress] naik)
/// retaknya terisi emas, lalu cincin biru menggantikannya.
class _CrackPainter extends CustomPainter {
  _CrackPainter({
    required this.color,
    required this.gold,
    required this.progress,
    required this.fade,
    required this.ring,
  });

  final Color color;
  final Color gold;
  final double progress;
  final double fade;
  final Color ring;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 1;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = Color.lerp(color, ring, fade)!,
    );
    Offset p(double x, double y) => Offset(c.dx + x * r, c.dy + y * r);
    final path = Path()
      ..moveTo(p(-0.92, -0.15).dx, p(-0.92, -0.15).dy)
      ..lineTo(p(-0.3, -0.25).dx, p(-0.3, -0.25).dy)
      ..lineTo(p(0.1, 0.15).dx, p(0.1, 0.15).dy)
      ..lineTo(p(0.85, -0.3).dx, p(0.85, -0.3).dy)
      ..moveTo(p(0.1, 0.15).dx, p(0.1, 0.15).dy)
      ..lineTo(p(0.0, 0.92).dx, p(0.0, 0.92).dy)
      ..moveTo(p(-0.3, -0.25).dx, p(-0.3, -0.25).dy)
      ..lineTo(p(-0.2, -0.92).dx, p(-0.2, -0.92).dy);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color.withValues(alpha: 1 - fade);
    canvas.drawPath(path, base);
    if (progress > 0 && fade < 1) {
      final fillPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = gold.withValues(alpha: 1 - fade)
        ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 1.2);
      for (final metric in path.computeMetrics()) {
        canvas.drawPath(
          metric.extractPath(0, metric.length * progress),
          fillPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_CrackPainter old) =>
      old.progress != progress || old.fade != fade || old.color != color;
}

/// Riak `panas`: gelang tipis menyebar dari hari yang diketuk.
class _RipplePainter extends CustomPainter {
  _RipplePainter({
    required this.progress,
    required this.from,
    required this.color,
  });

  final double progress;
  final Offset from;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    for (var i = 0; i < 2; i++) {
      final t = (progress - i * 0.12).clamp(0.0, 1.0);
      if (t <= 0) continue;
      final eased = Curves.easeOutCubic.transform(t);
      canvas.drawCircle(
        from,
        18 + eased * 200,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2 * (1 - t) + 0.5
          ..color = color.withValues(alpha: 0.28 * (1 - t)),
      );
    }
  }

  @override
  bool shouldRepaint(_RipplePainter old) =>
      old.progress != progress || old.from != from;
}

class _Detail extends StatelessWidget {
  const _Detail({
    required this.controller,
    required this.day,
    required this.failure,
    required this.onPatch,
  });

  final CalendarController controller;
  final CalendarDay? day;
  final String? failure;
  final Future<void> Function(CalendarDay day) onPatch;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final d = day;
    if (d == null) return const SizedBox(height: 117);
    final isFuture = d.date.isAfter(controller.today);
    final body = DuneText.body(
      context,
      size: 14,
      weight: FontWeight.w400,
      color: tokens.textSoft,
      height: 1.5,
    );
    String? amount;
    final lines = <String>[];
    if (isFuture) {
      lines.add('Belum tiba'.tr);
    } else if (d.noSpend) {
      lines.add('Ditandai tidak belanja'.tr);
    } else if (d.count > 0) {
      if (d.spent > 0) amount = '−${formatIdr(d.spent)}';
      if (d.splurge) {
        lines.add('Bulan purnama: 3x rata-rata harian.'.tr);
      } else if (d.spent == 0) {
        lines.add('Tanpa pengeluaran'.tr);
      }
      if (!d.splurge) {
        lines.add('@count transaksi'.trParams({'count': '${d.count}'}));
      }
      final biggest = d.biggest;
      if (biggest != null && d.count > 1) {
        lines.add(
          'Terbesar: @title @amount'.trParams({
            'title': biggest.title,
            'amount': formatIdr(biggest.amount),
          }),
        );
      }
    } else if (d.canPatch) {
      lines.add('Belum ada catatan'.tr);
      lines.add('Tandai bila kamu memang tidak belanja hari itu.'.tr);
    } else {
      lines.add('Belum ada catatan'.tr);
    }

    Widget? action;
    if (d.noSpend) {
      action = DuneButton(
        key: const Key('calendar-unpatch'),
        label: 'Urungkan tanda'.tr,
        kind: DuneButtonKind.ghost,
        onPressed: () => controller.unpatch(d),
      );
    } else if (d.canPatch) {
      action = DuneButton(
        key: const Key('calendar-patch'),
        label: 'Tandai tidak belanja'.tr,
        icon: DuneIcons.centang,
        onPressed: () => onPatch(d),
      );
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 117),
      child: DuneGlass(
        radius: 26,
        padding: const EdgeInsets.fromLTRB(19, 20, 19, 20),
        child: AnimatedSize(
          duration: MediaQuery.disableAnimationsOf(context)
              ? const Duration(milliseconds: 1)
              : const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text(
                      '${AppLanguage.weekdayLong(d.date.weekday)}, ${d.date.day} ${AppLanguage.monthShort(d.date.month)}',
                      key: const Key('calendar-detail-date'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DuneText.body(
                        context,
                        size: 16,
                        weight: FontWeight.w700,
                        height: 1.5,
                      ),
                    ),
                  ),
                  if (amount != null)
                    Text(
                      amount,
                      style: DuneText.body(
                        context,
                        size: 20,
                        weight: FontWeight.w700,
                        color: tokens.accent,
                        height: 1.5,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(lines.join(' '), style: body),
              if (failure != null) ...[
                const SizedBox(height: 8),
                Text(
                  failure!,
                  style: DuneText.body(
                    context,
                    size: 12.5,
                    color: tokens.danger,
                  ),
                ),
              ],
              if (action != null) ...[const SizedBox(height: 14), action],
            ],
          ),
        ),
      ),
    );
  }
}
