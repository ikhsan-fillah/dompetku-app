import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';

import '../../motion/dune_spring.dart';
import '../../utils/haptics.dart';

/// Grafik harian Dune (W20): satu lukisan untuk garis dan batang.
///
/// - Saat [waiting], garis bernapas pelan di tengah; begitu data siap garis itu
///   naik ke nilai sebenarnya.
/// - [bars] mengubah garis menjadi batang (batang tumbuh bergelombang dari
///   kiri ke kanan) dan sebaliknya, dengan pegas.
/// - Saat [values] berganti (pindah bulan), bentuk lama bergeser ke bentuk baru.
/// - Seret jari atau ketuk untuk menyusuri tanggal; [onScrub] menerima indeks
///   hari (0 sampai [elapsed] - 1), dan null saat jari dilepas.
///
/// Ukuran bawaan 322 × 150 mengikuti prototipe. Dengan gerak dikurangi, semua
/// perubahan langsung ke bentuk akhir.
class DuneDayChart extends StatefulWidget {
  const DuneDayChart({
    super.key,
    required this.values,
    required this.elapsed,
    required this.bars,
    required this.color,
    required this.trackColor,
    required this.cursorColor,
    required this.dotColor,
    this.onScrub,
    this.waiting = false,
    this.height = 150,
    this.semanticLabel,
  });

  /// Nilai per hari sepanjang bulan; hari yang belum berjalan bernilai 0.
  final List<int> values;

  /// Jumlah hari yang sudah berjalan (batang dan titik hanya sampai sini).
  final int elapsed;
  final bool bars;
  final Color color;
  final Color trackColor;
  final Color cursorColor;
  final Color dotColor;
  final ValueChanged<int?>? onScrub;
  final bool waiting;
  final double height;
  final String? semanticLabel;

  @override
  State<DuneDayChart> createState() => _DuneDayChartState();
}

class _DuneDayChartState extends State<DuneDayChart>
    with TickerProviderStateMixin {
  /// 0 menunggu (garis bernapas), 1 data tampil.
  late final AnimationController _rise = AnimationController.unbounded(
    vsync: this,
    value: 0,
  );

  /// 0 garis, 1 batang.
  late final AnimationController _bar = AnimationController.unbounded(
    vsync: this,
    value: 0,
  );

  /// 0 bentuk lama, 1 bentuk baru (pindah bulan).
  late final AnimationController _morph = AnimationController.unbounded(
    vsync: this,
    value: 1,
  );

  /// Tumbuh batang bergelombang saat pertama tampil.
  late final AnimationController _grow = AnimationController.unbounded(
    vsync: this,
    value: 0,
  );

  late final ValueNotifier<double> _clock = ValueNotifier(0);
  Ticker? _ticker;
  late List<double> _from = _asDoubles(widget.values);
  late List<double> _to = _asDoubles(widget.values);
  int? _target;
  bool _reduce = false;
  bool _started = false;

  static List<double> _asDoubles(List<int> v) => [
    for (final x in v) x.toDouble(),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_started) return;
    _started = true;
    _bar.value = widget.bars ? 1 : 0;
    if (_reduce) {
      _rise.value = 1;
      _grow.value = 1;
      return;
    }
    if (widget.waiting) {
      _startBreathing();
    } else {
      _rise.value = 0;
      _spring(_rise, 1, DuneSprings.lentur);
      _grow.value = 0;
      _spring(_grow, 1, DuneSprings.halus);
    }
  }

  void _spring(AnimationController c, double to, SpringDescription spring) {
    if (_reduce) {
      c.value = to;
      return;
    }
    c.animateWith(SpringSimulation(spring, c.value, to, c.velocity));
  }

  void _startBreathing() {
    _ticker ??= createTicker((elapsed) {
      _clock.value = elapsed.inMicroseconds / 1e6;
    })..start();
  }

  void _stopBreathing() {
    _ticker?.dispose();
    _ticker = null;
  }

  @override
  void didUpdateWidget(DuneDayChart old) {
    super.didUpdateWidget(old);
    if (old.bars != widget.bars) {
      // Garis menjadi batang (atau sebaliknya): satu klik halus.
      if (!_reduce) AppHaptics.tick();
      _spring(
        _bar,
        widget.bars ? 1 : 0,
        widget.bars ? DuneSprings.lentur : DuneSprings.halus,
      );
    }
    if (old.waiting != widget.waiting) {
      if (widget.waiting) {
        _rise.value = 0;
        _startBreathing();
      } else {
        // Garis yang bernapas menjadi data: ketukan ringan.
        if (!_reduce) AppHaptics.lift();
        _spring(_rise, 1, DuneSprings.lentur);
        _spring(_grow, 1, DuneSprings.halus);
        if (_reduce) _stopBreathing();
      }
    }
    if (!_sameValues(old.values, widget.values)) {
      // Rentang berganti (bulan lain): bentuk bergeser dengan satu klik.
      if (!_reduce && !widget.waiting && !old.waiting) AppHaptics.tick();
      final m = _morph.value.clamp(0.0, 1.0);
      _from = [
        for (var i = 0; i < _to.length; i++)
          (i < _from.length ? _from[i] : 0) +
              (_to[i] - (i < _from.length ? _from[i] : 0)) * m,
      ];
      _to = _asDoubles(widget.values);
      _morph.value = 0;
      _spring(_morph, 1, DuneSprings.lentur);
    }
  }

  bool _sameValues(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  void dispose() {
    _ticker?.dispose();
    _clock.dispose();
    _rise.dispose();
    _bar.dispose();
    _morph.dispose();
    _grow.dispose();
    super.dispose();
  }

  int _indexAt(double dx, double width) {
    final n = math.max(1, widget.values.length);
    final step = (width - 12) / math.max(1, n - 1);
    final i = ((dx - 6) / step).round();
    return i.clamp(0, math.max(0, widget.elapsed - 1));
  }

  void _scrub(double dx, double width) {
    if (widget.waiting || widget.elapsed <= 0) return;
    final i = _indexAt(dx, width);
    if (i == _target) return;
    _target = i;
    AppHaptics.tick();
    widget.onScrub?.call(i);
    setState(() {});
  }

  void _end() {
    if (_target == null) return;
    _target = null;
    widget.onScrub?.call(null);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // Napas berhenti setelah data siap dan garis sudah naik.
    if (!widget.waiting && _ticker != null && _rise.value > 0.98) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !widget.waiting) _stopBreathing();
      });
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return Semantics(
          label: widget.semanticLabel,
          container: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _scrub(d.localPosition.dx, width),
            onTapUp: (_) => Future<void>.delayed(
              const Duration(milliseconds: 2400),
              () {
                if (mounted) _end();
              },
            ),
            onHorizontalDragStart: (d) => _scrub(d.localPosition.dx, width),
            onHorizontalDragUpdate: (d) => _scrub(d.localPosition.dx, width),
            onHorizontalDragEnd: (_) => _end(),
            onHorizontalDragCancel: _end,
            child: RepaintBoundary(
              child: CustomPaint(
                size: Size(width, widget.height),
                painter: _ChartPainter(
                  state: this,
                  repaint: Listenable.merge([
                    _rise,
                    _bar,
                    _morph,
                    _grow,
                    _clock,
                  ]),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({required this.state, required Listenable repaint})
    : super(repaint: repaint);

  final _DuneDayChartState state;

  double _x(int i, int n, double width) => 6 + i * (width - 12) / math.max(1, n - 1);

  @override
  void paint(Canvas canvas, Size size) {
    final w = state.widget;
    final n = w.values.length;
    if (n == 0) return;
    final width = size.width;
    final height = size.height;
    final d = height - 8;
    final morph = state._morph.value.clamp(0.0, 1.2);
    final rise = state._rise.value;
    final bar = state._bar.value;
    final t = state._clock.value;
    final elapsed = w.elapsed.clamp(0, n);

    double blended(int i) {
      final a = i < state._from.length ? state._from[i] : 0.0;
      final b = i < state._to.length ? state._to[i] : 0.0;
      return a + (b - a) * morph;
    }

    var peak = 0.0;
    for (var i = 0; i < n; i++) {
      peak = math.max(peak, blended(i));
    }
    if (peak <= 0) peak = 1;
    final calm = (1 - rise.clamp(0.0, 1.0));
    final ys = <double>[
      for (var i = 0; i < n; i++)
        () {
          final wait = d - 44 + math.sin(t * 3.2 + i * 0.4) * 7;
          final real = d - math.max(0.0, blended(i)) / peak * (height - 30);
          return wait + (real - wait) * rise;
        }(),
    ];

    // Garis dasar.
    canvas.drawLine(
      Offset(0, d + 0.5),
      Offset(width, d + 0.5),
      Paint()
        ..color = w.trackColor
        ..strokeWidth = 1,
    );

    final lineAlpha = 1 - (bar * 1.4).clamp(0.0, 1.0);
    if (lineAlpha > 0 && elapsed > 0) {
      Path curve() {
        final p = Path()..moveTo(_x(0, n, width), ys[0]);
        for (var i = 1; i < elapsed; i++) {
          final m = (_x(i - 1, n, width) + _x(i, n, width)) / 2;
          p.cubicTo(m, ys[i - 1], m, ys[i], _x(i, n, width), ys[i]);
        }
        return p;
      }

      final line = curve();
      final area = Path.from(line)
        ..lineTo(_x(elapsed - 1, n, width), d)
        ..lineTo(_x(0, n, width), d)
        ..close();
      canvas.drawPath(
        area,
        Paint()
          ..color = w.color.withValues(
            alpha: lineAlpha * 0.2 * rise.clamp(0.0, 1.0),
          ),
      );
      final breathe = 0.55 + math.sin(t * 3.2) * 0.25;
      canvas.drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = w.color.withValues(
            alpha: lineAlpha * (1 + (breathe - 1) * calm),
          ),
      );
    }

    if (bar > 0.01) {
      final bw = 2 + (7.4 - 2) * bar.clamp(0.0, 1.15);
      final grow = state._grow.value;
      for (var i = 0; i < n; i++) {
        final has = i < elapsed;
        // Batang tumbuh bergelombang dari kiri ke kanan saat pertama tampil.
        final local = ((grow * 1.5) - (i / n) * 0.5).clamp(0.0, 1.0);
        final top = has ? math.min(ys[i], d - 3.0) : d - 3.0;
        final shownTop = d - (d - top) * local;
        final bottom = (shownTop + 3) + (d - (shownTop + 3)) * bar.clamp(0.0, 1.0);
        final dim = has && state._target != null && state._target != i;
        final paint = Paint()
          ..color = (has ? w.color : w.trackColor).withValues(
            alpha: (bar * 2).clamp(0.0, 1.0) * (dim ? 0.42 : 1),
          );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(
              _x(i, n, width) - bw / 2,
              shownTop,
              _x(i, n, width) + bw / 2,
              math.max(bottom, shownTop + 2),
            ),
            Radius.circular(math.min(3, bw / 2)),
          ),
          paint,
        );
      }
    }

    final target = state._target;
    if (target != null && bar < 0.5 && target < n) {
      final x = _x(target, n, width);
      final cursor = Paint()
        ..color = w.cursorColor
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;
      var y = 4.0;
      while (y < d) {
        canvas.drawLine(Offset(x, y), Offset(x, math.min(y + 3, d)), cursor);
        y += 7;
      }
      canvas.drawCircle(Offset(x, ys[target]), 6, Paint()..color = w.dotColor);
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) => old.state != state;
}
