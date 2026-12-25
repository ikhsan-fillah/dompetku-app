import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../i18n/app_language.dart';
import '../../theme/dune/dune_assets.dart';
import '../../theme/dune/dune_icons.dart';
import '../../theme/dune/dune_theme.dart';
import '../../theme/dune/dune_tokens.dart';
import '../../utils/haptics.dart';
import 'dune_press.dart';
import 'dune_surface.dart';

DateTime duneDay(DateTime value) =>
    DateTime(value.year, value.month, value.day);

/// Kalender bulanan tema Dune untuk Pilih tanggal, Periode kustom, dan Pindah
/// tanggal: hari terpilih berupa bulan (matahari di Siang), rentang berupa
/// pita rempah, dan tahun serta bulan bisa dilompati dengan mengetuk judul.
///
/// [start] dan [end] adalah pilihan sekarang; [end] null berarti satu tanggal.
/// Hari di luar [firstDate]..[lastDate] redup dan tidak bisa diketuk.
class DuneCalendar extends StatefulWidget {
  const DuneCalendar({
    super.key,
    required this.initialMonth,
    required this.firstDate,
    required this.lastDate,
    required this.start,
    required this.onDayTap,
    this.end,
    this.today,
  });

  final DateTime initialMonth;
  final DateTime firstDate;
  final DateTime lastDate;
  final DateTime start;
  final DateTime? end;
  final ValueChanged<DateTime> onDayTap;

  /// Hari ini; dapat diganti untuk pengujian.
  final DateTime? today;

  @override
  State<DuneCalendar> createState() => _DuneCalendarState();
}

class _DuneCalendarState extends State<DuneCalendar>
    with SingleTickerProviderStateMixin {
  static const _gridInset = 14.0;
  static const _headerInset = 20.0;
  static const _rowHeight = 46.0;

  late DateTime _month = DateTime(
    widget.initialMonth.year,
    widget.initialMonth.month,
  );
  bool _pickingMonth = false;

  /// Riak dari tanggal yang diketuk (W20 panas): lingkaran tipis merambat ke
  /// tanggal di sekitarnya, satu painter untuk seluruh kotak bulan.
  late final AnimationController _ripple = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  ({int row, int col})? _origin;

  @override
  void dispose() {
    _ripple.dispose();
    super.dispose();
  }

  void _startRipple(int row, int col) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
    _origin = (row: row, col: col);
    _ripple.forward(from: 0);
  }

  DateTime get _firstMonth =>
      DateTime(widget.firstDate.year, widget.firstDate.month);
  DateTime get _lastMonth =>
      DateTime(widget.lastDate.year, widget.lastDate.month);

  @override
  void didUpdateWidget(DuneCalendar old) {
    super.didUpdateWidget(old);
    // Pilihan dari luar (kolom Dari/Sampai) menggeser bulan yang tampil.
    if (old.initialMonth != widget.initialMonth) {
      _month = DateTime(widget.initialMonth.year, widget.initialMonth.month);
      _pickingMonth = false;
    }
  }

  bool get _canPrevious => _pickingMonth
      ? _month.year > _firstMonth.year
      : _month.isAfter(_firstMonth);
  bool get _canNext => _pickingMonth
      ? _month.year < _lastMonth.year
      : _month.isBefore(_lastMonth);

  void _shift(int delta) {
    final step = _pickingMonth ? 12 * delta : delta;
    var moved = DateTime(_month.year, _month.month + step);
    if (moved.isBefore(_firstMonth)) moved = _firstMonth;
    if (moved.isAfter(_lastMonth)) moved = _lastMonth;
    AppHaptics.tick();
    setState(() => _month = moved);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: _headerInset),
          child: SizedBox(
            height: 44,
            child: Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Semantics(
                      button: true,
                      expanded: _pickingMonth,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () =>
                            setState(() => _pickingMonth = !_pickingMonth),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 44),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  _pickingMonth
                                      ? '${_month.year}'
                                      : '${AppLanguage.monthLong(_month.month)} ${_month.year}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: DuneText.body(
                                    context,
                                    size: 17,
                                    weight: FontWeight.w700,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              AnimatedRotation(
                                turns: _pickingMonth ? 0.75 : 0.25,
                                duration:
                                    MediaQuery.disableAnimationsOf(context)
                                    ? Duration.zero
                                    : const Duration(milliseconds: 220),
                                child: Icon(
                                  DuneIcons.kanan,
                                  size: 14,
                                  color: tokens.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                _RoundArrow(
                  icon: DuneIcons.kembali,
                  label: _pickingMonth
                      ? 'Tahun sebelumnya'.tr
                      : 'Bulan sebelumnya'.tr,
                  onTap: _canPrevious ? () => _shift(-1) : null,
                ),
                const SizedBox(width: 8),
                _RoundArrow(
                  icon: DuneIcons.kanan,
                  label: _pickingMonth
                      ? 'Tahun berikutnya'.tr
                      : 'Bulan berikutnya'.tr,
                  onTap: _canNext ? () => _shift(1) : null,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (MediaQuery.disableAnimationsOf(context))
          _pickingMonth ? _months(context) : _days(context)
        else
          AnimatedSize(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _pickingMonth ? _months(context) : _days(context),
          ),
      ],
    );
  }

  Widget _days(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final first = DateTime(_month.year, _month.month);
    final count = DateTime(_month.year, _month.month + 1, 0).day;
    final lead = first.weekday - 1;
    final rows = ((lead + count) / 7).ceil();
    final today = duneDay(widget.today ?? DateTime.now());
    final start = duneDay(widget.start);
    final end = widget.end == null ? null : duneDay(widget.end!);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: _gridInset),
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
                        size: 12.5,
                        weight: FontWeight.w400,
                        color: tokens.textMuted,
                        height: 1.5,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Stack(
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var r = 0; r < rows; r++)
                  SizedBox(
                    height: _rowHeight,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: _gridInset,
                      ),
                      child: Row(
                        children: [
                          for (var c = 0; c < 7; c++)
                            Expanded(
                              child: _cell(
                                context,
                                day: r * 7 + c - lead + 1,
                                count: count,
                                column: c,
                                today: today,
                                start: start,
                                end: end,
                                lead: lead,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _RipplePainter(
                    progress: _ripple,
                    origin: () => _origin,
                    lead: lead,
                    count: count,
                    rows: rows,
                    inset: _gridInset,
                    rowHeight: _rowHeight,
                    color: tokens.isDay
                        ? DuneTokens.night.accent
                        : tokens.accent,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _cell(
    BuildContext context, {
    required int day,
    required int count,
    required int column,
    required DateTime today,
    required DateTime start,
    required DateTime? end,
    required int lead,
  }) {
    if (day < 1 || day > count) return const SizedBox.shrink();
    final date = DateTime(_month.year, _month.month, day);
    final enabled =
        !date.isBefore(duneDay(widget.firstDate)) &&
        !date.isAfter(duneDay(widget.lastDate));
    final isStart = date == start;
    final isEnd = end != null && date == end;
    final selected = isStart || isEnd;
    final inBand =
        end != null &&
        end != start &&
        !date.isBefore(start) &&
        !date.isAfter(end);
    return _DayCell(
      key: ValueKey('date-${date.year}-${date.month}-${date.day}'),
      day: day,
      date: date,
      enabled: enabled,
      selected: selected,
      isToday: date == today,
      band: inBand,
      bandFromCenter: isStart,
      bandToCenter: isEnd,
      roundLeft: column == 0 && !isStart,
      roundRight: column == 6 && !isEnd,
      onTap: () {
        AppHaptics.sel();
        final slot = day + lead - 1;
        _startRipple(slot ~/ 7, slot % 7);
        widget.onDayTap(date);
      },
    );
  }

  Widget _months(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return SizedBox(
      height: _rowHeight * 5 + 6,
      child: GridView.count(
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 3,
        childAspectRatio: 2.1,
        mainAxisSpacing: 6,
        crossAxisSpacing: 8,
        children: [
          for (var m = 1; m <= 12; m++)
            Builder(
              builder: (context) {
                final month = DateTime(_month.year, m);
                final enabled =
                    !month.isBefore(_firstMonth) && !month.isAfter(_lastMonth);
                final current = month.year == _month.year && m == _month.month;
                return Semantics(
                  button: true,
                  selected: current,
                  enabled: enabled,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: enabled
                        ? () {
                            AppHaptics.sel();
                            setState(() {
                              _month = month;
                              _pickingMonth = false;
                            });
                          }
                        : null,
                    child: DuneThinGlass(
                      radius: 999,
                      base: current ? tokens.text : null,
                      tint: current ? tokens.text : null,
                      edgeProgress: current ? 0 : 1,
                      child: Center(
                        child: Text(
                          AppLanguage.monthShort(m),
                          style: DuneText.body(
                            context,
                            size: 14,
                            weight: FontWeight.w600,
                            color: current
                                ? tokens.background
                                : enabled
                                ? tokens.textSoft
                                : tokens.textMuted.withValues(alpha: 0.45),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _RoundArrow extends StatelessWidget {
  const _RoundArrow({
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
      label: label,
      enabled: onTap != null,
      excludeSemantics: true,
      child: DunePress(
        enabled: onTap != null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: DuneThinGlass(
            radius: 22,
            child: SizedBox.square(
              dimension: 44,
              child: Icon(
                icon,
                size: 18,
                color: tokens.text.withValues(alpha: onTap == null ? 0.35 : 1),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    super.key,
    required this.day,
    required this.date,
    required this.enabled,
    required this.selected,
    required this.isToday,
    required this.band,
    required this.bandFromCenter,
    required this.bandToCenter,
    required this.roundLeft,
    required this.roundRight,
    required this.onTap,
  });

  final int day;
  final DateTime date;
  final bool enabled;
  final bool selected;
  final bool isToday;
  final bool band;
  final bool bandFromCenter;
  final bool bandToCenter;
  final bool roundLeft;
  final bool roundRight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final color = selected
        ? const Color(0xFF1A0F08)
        : !enabled
        ? tokens.textMuted.withValues(alpha: 0.5)
        : isToday
        ? tokens.accent
        : tokens.text;
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: '$day ${AppLanguage.monthLong(date.month)} ${date.year}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onTap : null,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (band)
              Positioned.fill(
                child: CustomPaint(
                  painter: _BandPainter(
                    color: tokens.isDay
                        ? DuneTokens.night.accent.withValues(alpha: 0.17)
                        : tokens.accent.withValues(alpha: 0.3),
                    fromCenter: bandFromCenter,
                    toCenter: bandToCenter,
                    roundLeft: roundLeft,
                    roundRight: roundRight,
                  ),
                ),
              ),
            if (selected) _Moon(isDay: tokens.isDay),
            Text(
              '$day',
              style: DuneText.body(
                context,
                size: 15.5,
                weight: selected
                    ? FontWeight.w800
                    : isToday
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: color,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BandPainter extends CustomPainter {
  _BandPainter({
    required this.color,
    required this.fromCenter,
    required this.toCenter,
    required this.roundLeft,
    required this.roundRight,
  });

  final Color color;
  final bool fromCenter;
  final bool toCenter;
  final bool roundLeft;
  final bool roundRight;

  @override
  void paint(Canvas canvas, Size size) {
    const h = 36.0;
    final top = (size.height - h) / 2;
    final left = fromCenter ? size.width / 2 : 0.0;
    final right = toCenter ? size.width / 2 : size.width;
    const r = Radius.circular(h / 2);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTRB(left, top, right, top + h),
        topLeft: roundLeft ? r : Radius.zero,
        bottomLeft: roundLeft ? r : Radius.zero,
        topRight: roundRight ? r : Radius.zero,
        bottomRight: roundRight ? r : Radius.zero,
      ),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_BandPainter old) =>
      old.color != color ||
      old.fromCenter != fromCenter ||
      old.toCenter != toCenter ||
      old.roundLeft != roundLeft ||
      old.roundRight != roundRight;
}

/// Penanda hari terpilih 41 piksel: bulan Krelln di Malam, matahari di Siang.
class _Moon extends StatelessWidget {
  const _Moon({required this.isDay});

  final bool isDay;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 41,
    child: DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: (isDay ? const Color(0xFFF0A83C) : const Color(0xFFFFE9B0))
                .withValues(alpha: isDay ? 0.5 : 0.42),
            blurRadius: 18,
            spreadRadius: 1,
          ),
        ],
        gradient: isDay
            ? const RadialGradient(
                colors: [Color(0xFFFFF3D0), Color(0xFFF2B552)],
              )
            : null,
      ),
      child: isDay
          ? null
          : ClipOval(
              // Bulan dibuat terang hangat seperti di kanvas (kecerahan naik).
              child: ColorFiltered(
                colorFilter: const ColorFilter.matrix(<double>[
                  1.75, 0, 0, 0, 38, //
                  0, 1.65, 0, 0, 30, //
                  0, 0, 1.25, 0, 6, //
                  0, 0, 0, 1, 0, //
                ]),
                child: DuneImage(DuneArt.moonLargeFull, isDay: false),
              ),
            ),
    ),
  );
}

/// Riak ketukan: tiap tanggal berdenyut sebentar, makin jauh dari tanggal yang
/// diketuk makin terlambat dan makin pudar.
class _RipplePainter extends CustomPainter {
  _RipplePainter({
    required this.progress,
    required this.origin,
    required this.lead,
    required this.count,
    required this.rows,
    required this.inset,
    required this.rowHeight,
    required this.color,
  }) : super(repaint: progress);

  final Animation<double> progress;
  final ({int row, int col})? Function() origin;
  final int lead;
  final int count;
  final int rows;
  final double inset;
  final double rowHeight;
  final Color color;

  /// Waktu satu denyut dan jeda tiap sel jarak, sebagai bagian dari gerak.
  static const _pulse = 0.4;
  static const _lag = 0.07;

  @override
  void paint(Canvas canvas, Size size) {
    final o = origin();
    if (o == null || progress.value <= 0 || progress.value >= 1) return;
    final cellW = (size.width - inset * 2) / 7;
    final maxD = math.sqrt(36.0 + rows * rows);
    final total = _pulse + maxD * _lag;
    final clock = progress.value * total;
    for (var day = 1; day <= count; day++) {
      final slot = day + lead - 1;
      final r = slot ~/ 7;
      final c = slot % 7;
      final dr = (r - o.row).toDouble();
      final dc = (c - o.col).toDouble();
      final d = math.sqrt(dr * dr + dc * dc);
      if (d == 0) continue;
      final t = (clock - d * _lag) / _pulse;
      if (t <= 0 || t >= 1) continue;
      // Naik cepat, turun lembut: denyut yang sedikit memantul.
      final pulse = math.sin(t * math.pi) * (1 - t * 0.35);
      final center = Offset(inset + cellW * (c + 0.5), rowHeight * (r + 0.5));
      canvas.drawCircle(
        center,
        13 + 6 * pulse,
        Paint()..color = color.withValues(alpha: 0.2 * pulse / (1 + d * 0.22)),
      );
    }
  }

  @override
  bool shouldRepaint(_RipplePainter old) =>
      old.lead != lead ||
      old.count != count ||
      old.rows != rows ||
      old.color != color;
}
