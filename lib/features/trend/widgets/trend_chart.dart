import 'package:flutter/material.dart';

import '../../../core/theme/skin.dart';
import 'package:get/get.dart';

import '../../../core/i18n/app_language.dart';
import '../../../core/utils/formatter.dart';
import '../models/monthly_trend.dart';
import '../../../core/widgets/motion.dart';

/// Baris total di bawah grafik: "Total · 22 dari 31 hari" dan nominalnya.
class TrendTotalLine extends StatelessWidget {
  const TrendTotalLine({super.key, required this.trend});

  final MonthlyTrend trend;

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    final label = trend.isInProgress
        ? 'Total · @elapsed dari @days hari'.trParams({
            'elapsed': '${trend.elapsedDays}',
            'days': '${trend.daysInMonth}',
          })
        : 'Total · @days hari'.trParams({'days': '${trend.daysInMonth}'});
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: skin.body(context, size: 11.5, color: skin.ink2),
          ),
        ),
        RollingText(
          formatIdr(trend.total),
          style: skin.mono(
            context,
            size: 13,
            weight: FontWeight.w500,
            letterSpacing: 0,
          ),
        ),
      ],
    );
  }
}

/// Batang per hari dengan pita pekan, garis rata-rata, dan gelembung hari
/// terpilih. Dipakai kartu tren pengeluaran dan pemasukan di Laporan.
class TrendChart extends StatelessWidget {
  const TrendChart({
    super.key,
    required this.trend,
    required this.selected,
    required this.onTapDay,
    this.accent,
    this.peakColor,
    this.showAverage = true,
    this.asLine = false,
  });

  final MonthlyTrend trend;
  final int? selected;
  final ValueChanged<int> onTapDay;

  /// Warna dasar batang biasa; bawaan tinta untuk pengeluaran.
  final Color? accent;

  /// Warna batang tertinggi.
  final Color? peakColor;

  /// Menggambar garis alih-alih batang. Datanya, hari terpilih, dan pita
  /// pekan sama.
  final bool asLine;

  /// Menampilkan garis putus-putus rata-rata per hari.
  final bool showAverage;

  static const chartHeight = 120.0;
  static const _bubbleRoom = 34.0;

  Color _barColor(Skin skin, int index, int? peakIndex) {
    final base = accent ?? skin.ink;
    if (index >= trend.elapsedDays) return skin.line2;
    if (trend.daily[index] == 0) return skin.line;
    if (index == selected) return skin.ink;
    if (index == peakIndex) return peakColor ?? skin.spend;
    if (trend.isCurrent && index == trend.elapsedDays - 1) {
      return base == skin.ink ? skin.ink2 : base.withValues(alpha: 0.65);
    }
    return base.withValues(alpha: 0.32);
  }

  /// Tinggi titik garis dari dasar, selalu di dalam [chartHeight].
  double _lineHeight(int index) {
    final peak = trend.peakAmount;
    final value = trend.daily[index];
    if (index >= trend.elapsedDays || value == 0 || peak == 0) return 2;
    return 2 + value / peak * (chartHeight - 8);
  }

  double _barHeight(int index) {
    final peak = trend.peakAmount;
    final value = trend.daily[index];
    if (index >= trend.elapsedDays || value == 0 || peak == 0) return 2;
    return (value / peak * chartHeight).clamp(3.0, chartHeight);
  }

  String _dateLabel(int index) =>
      '${index + 1} ${AppLanguage.monthShort(trend.month.month)}';

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    final peakIndex = trend.peakIndex;
    final days = trend.daysInMonth;
    final average = trend.average;
    return Padding(
      padding: const EdgeInsets.only(top: _bubbleRoom),
      child: Column(
        children: [
          SizedBox(
            height: chartHeight,
            child: LayoutBuilder(
              builder: (context, box) => Stack(
                clipBehavior: Clip.none,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < days; i++)
                        Expanded(
                          child: _BarSlot(
                            key: ValueKey('trend-bar-$i'),
                            band: trend.weekOf(i).isEven,
                            height: asLine ? 0 : _barHeight(i),
                            color: _barColor(skin, i, peakIndex),
                            semanticLabel: i < trend.elapsedDays
                                ? '@date · @amount'.trParams({
                                    'date': _dateLabel(i),
                                    'amount': formatIdr(trend.daily[i]),
                                  })
                                : _dateLabel(i),
                            onTap: i < trend.elapsedDays
                                ? () => onTapDay(i)
                                : null,
                          ),
                        ),
                    ],
                  ),
                  if (asLine)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: _LinePainter(
                            heights: [
                              for (var i = 0; i < days; i++) _lineHeight(i),
                            ],
                            elapsed: trend.elapsedDays,
                            selected: selected,
                            peakIndex: peakIndex,
                            color: accent ?? skin.ink,
                            peakColor: peakColor ?? skin.spend,
                            selectedColor: skin.ink,
                          ),
                        ),
                      ),
                    ),
                  if (showAverage && trend.peakAmount > 0 && average > 0)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: (average / trend.peakAmount * chartHeight).clamp(
                        0.0,
                        chartHeight,
                      ),
                      child: IgnorePointer(
                        child: CustomPaint(
                          size: const Size(double.infinity, 2),
                          painter: _DashedLinePainter(
                            skin.ink2.withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                    ),
                  if (selected != null && selected! < trend.elapsedDays)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomSingleChildLayout(
                          delegate: _BubbleLayout(
                            centerX: (selected! + 0.5) / days * box.maxWidth,
                            barTop:
                                chartHeight -
                                (asLine
                                    ? _lineHeight(selected!)
                                    : _barHeight(selected!)),
                          ),
                          child: _Bubble(
                            text: '@date · @amount'.trParams({
                              'date': _dateLabel(selected!),
                              'amount': formatIdr(trend.daily[selected!]),
                            }),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var i = 0; i < days; i++)
                Expanded(
                  child: Text(
                    trend.isMonday(i) ? '${i + 1}' : '',
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.visible,
                    style: skin.mono(
                      context,
                      size: 10,
                      weight: FontWeight.w400,
                      color: skin.ink2,
                      letterSpacing: 0,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BarSlot extends StatelessWidget {
  const _BarSlot({
    super.key,
    required this.band,
    required this.height,
    required this.color,
    required this.semanticLabel,
    required this.onTap,
  });

  final bool band;
  final double height;
  final Color color;
  final String semanticLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    label: semanticLabel,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        color: band ? Skin.of(context).band : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 1),
        alignment: Alignment.bottomCenter,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
          ),
        ),
      ),
    ),
  );
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final skin = Skin.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: skin.ink,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        maxLines: 1,
        softWrap: false,
        style: skin.mono(
          context,
          size: 10.5,
          weight: FontWeight.w500,
          color: skin.onInk,
          letterSpacing: 0,
        ),
      ),
    );
  }
}

/// Menaruh gelembung di tengah batang, 6 px di atasnya, dan menjaganya tetap
/// di dalam lebar grafik.
class _BubbleLayout extends SingleChildLayoutDelegate {
  const _BubbleLayout({required this.centerX, required this.barTop});

  final double centerX;
  final double barTop;

  // Tanpa ini gelembung ikut memenuhi seluruh grafik (batasnya ketat).
  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final maxLeft = size.width - childSize.width;
    final left = (centerX - childSize.width / 2).clamp(
      0.0,
      maxLeft < 0 ? 0.0 : maxLeft,
    );
    return Offset(left, barTop - childSize.height - 6);
  }

  @override
  bool shouldRelayout(_BubbleLayout old) =>
      old.centerX != centerX || old.barTop != barTop;
}

class _DashedLinePainter extends CustomPainter {
  _DashedLinePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    const dash = 5.0;
    const gap = 4.0;
    var x = 0.0;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, 0),
        Offset((x + dash).clamp(0, size.width), 0),
        paint,
      );
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(_DashedLinePainter old) => old.color != color;
}

/// Garis tren: titik tiap hari yang sudah lewat, area tipis di bawahnya, dan
/// penanda pada hari tertinggi dan hari terpilih.
class _LinePainter extends CustomPainter {
  _LinePainter({
    required this.heights,
    required this.elapsed,
    required this.selected,
    required this.peakIndex,
    required this.color,
    required this.peakColor,
    required this.selectedColor,
  });

  final List<double> heights;
  final int elapsed;
  final int? selected;
  final int? peakIndex;
  final Color color;
  final Color peakColor;
  final Color selectedColor;

  Offset _point(int i, Size size) =>
      Offset((i + 0.5) / heights.length * size.width, size.height - heights[i]);

  @override
  void paint(Canvas canvas, Size size) {
    if (elapsed <= 0) return;
    final points = [for (var i = 0; i < elapsed; i++) _point(i, size)];
    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      line.lineTo(p.dx, p.dy);
    }
    final area = Path.from(line)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();
    canvas.drawPath(area, Paint()..color = color.withValues(alpha: 0.12));
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
    void dot(int? i, Color c, double r) {
      if (i == null || i < 0 || i >= elapsed) return;
      canvas.drawCircle(_point(i, size), r, Paint()..color = c);
    }

    dot(peakIndex, peakColor, 4);
    dot(selected, selectedColor, 4.5);
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.heights != heights ||
      old.elapsed != elapsed ||
      old.selected != selected ||
      old.peakIndex != peakIndex ||
      old.color != color;
}
