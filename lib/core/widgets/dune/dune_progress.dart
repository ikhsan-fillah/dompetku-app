import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';

import '../../motion/dune_spring.dart';
import '../../utils/haptics.dart';

/// Cincin proses (W04 `proses`, W22): busur berputar selama [done] false,
/// lalu cincin menutup dan centang tergambar. Bila animasi sistem mati,
/// langsung centang.
class DuneProgressRing extends StatefulWidget {
  const DuneProgressRing({
    super.key,
    required this.color,
    this.done = false,
    this.size = 28,
    this.stroke = 3,
  });

  final Color color;
  final bool done;
  final double size;
  final double stroke;

  @override
  State<DuneProgressRing> createState() => _DuneProgressRingState();
}

class _DuneProgressRingState extends State<DuneProgressRing>
    with TickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final AnimationController _check = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  @override
  void initState() {
    super.initState();
    if (widget.done) {
      _check.value = 1;
    } else {
      _spin.repeat();
    }
  }

  @override
  void didUpdateWidget(DuneProgressRing old) {
    super.didUpdateWidget(old);
    if (widget.done == old.done) return;
    if (widget.done) {
      _spin.stop();
      if (MediaQuery.disableAnimationsOf(context)) {
        _check.value = 1;
      } else {
        _check.forward(from: 0);
      }
    } else {
      _check.value = 0;
      _spin.repeat();
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    _check.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: widget.size,
    child: CustomPaint(
      painter: _RingPainter(
        spin: _spin,
        check: _check,
        color: widget.color,
        stroke: widget.stroke,
      ),
    ),
  );
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.spin,
    required this.check,
    required this.color,
    required this.stroke,
  }) : super(repaint: Listenable.merge([spin, check]));

  final Animation<double> spin;
  final Animation<double> check;
  final Color color;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final rect = Offset(stroke / 2, stroke / 2) &
        Size(size.width - stroke, size.height - stroke);
    final done = check.value;
    if (done == 0) {
      final start = spin.value * math.pi * 2;
      canvas.drawArc(rect, start, math.pi * 1.4, false, paint);
      return;
    }
    // Busur menutup jadi lingkaran penuh, lalu centang menyusul.
    final ring = Curves.easeOut.transform((done / 0.5).clamp(0.0, 1.0));
    final start = spin.value * math.pi * 2;
    canvas.drawArc(
      rect,
      start,
      math.pi * 1.4 + ring * math.pi * 0.6,
      false,
      paint,
    );
    final tick = ((done - 0.4) / 0.6).clamp(0.0, 1.0);
    if (tick == 0) return;
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.28, h * 0.52)
      ..lineTo(w * 0.44, h * 0.68)
      ..lineTo(w * 0.72, h * 0.36);
    for (final metric in path.computeMetrics()) {
      canvas.drawPath(
        metric.extractPath(0, metric.length * Curves.easeOut.transform(tick)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.color != color || old.stroke != stroke;
}

/// Garis bergelombang untuk proses panjang tanpa angka, misalnya ekspor Excel
/// (W22 `gelombang`). Selama [active] gelombang bergerak; saat selesai
/// tingginya turun dengan pegas dan garis menjadi lurus. Bila animasi sistem
/// mati, yang tampil batang lurus.
class DuneWave extends StatefulWidget {
  const DuneWave({
    super.key,
    required this.active,
    required this.color,
    this.height = 19,
    this.amplitude = 6,
  });

  final bool active;
  final Color color;
  final double height;
  final double amplitude;

  @override
  State<DuneWave> createState() => _DuneWaveState();
}

class _DuneWaveState extends State<DuneWave>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((elapsed) {
    setState(() => _phase = elapsed.inMicroseconds / 1e6 * math.pi * 2 * 0.9);
  });
  double _phase = 0;
  bool _ticking = false;

  void _sync(bool reduce) {
    final want = widget.active && !reduce;
    if (want && !_ticking) {
      _ticking = true;
      _ticker.start();
    }
    // Berhenti setelah tinggi gelombang kembali nol (lihat builder).
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync(MediaQuery.disableAnimationsOf(context));
  }

  @override
  void didUpdateWidget(DuneWave old) {
    super.didUpdateWidget(old);
    if (old.active && !widget.active) AppHaptics.press();
    _sync(MediaQuery.disableAnimationsOf(context));
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return DuneSpringBuilder(
      target: widget.active && !reduce ? 1 : 0,
      initial: widget.active && !reduce ? 0 : null,
      spring: DuneSprings.lentur,
      builder: (context, level, _) {
        if (level.abs() < 0.002 && !widget.active && _ticking) {
          _ticking = false;
          _ticker.stop();
        }
        return SizedBox(
          height: widget.height,
          width: double.infinity,
          child: CustomPaint(
            painter: _WavePainter(
              phase: _phase,
              amplitude: widget.amplitude * level,
              color: widget.color,
            ),
          ),
        );
      },
    );
  }
}

class _WavePainter extends CustomPainter {
  const _WavePainter({
    required this.phase,
    required this.amplitude,
    required this.color,
  });

  final double phase;
  final double amplitude;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final mid = size.height / 2;
    final path = Path()..moveTo(1.5, mid);
    for (var x = 1.5; x <= size.width - 1.5; x += 2) {
      final edge = math.sin(math.pi * (x / size.width));
      final y = mid + math.sin(x / size.width * math.pi * 6 - phase) *
          amplitude * edge;
      path.lineTo(x, y);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      old.phase != phase ||
      old.amplitude != amplitude ||
      old.color != color;
}

/// Satu bentuk 72 titik yang berganti bentuk (W22 `bentuk`), misalnya lembar
/// struk menjadi lingkaran lalu centang. [shape] boleh pecahan: 0.5 berada di
/// tengah antara bentuk 0 dan 1 (pemanggil menggerakkannya dengan pegas).
class DuneMorphDots extends StatelessWidget {
  const DuneMorphDots({
    super.key,
    required this.shape,
    required this.color,
    this.size = 72,
  });

  /// Jumlah titik tiap bentuk.
  static const points = 72;

  final double shape;
  final Color color;
  final double size;

  /// Lembar persegi panjang tegak.
  static List<Offset> sheet() => _outline(
    (t) {
      // Keliling persegi panjang 0,6 x 0,8 mulai dari tengah atas.
      const w = 0.3;
      const h = 0.4;
      final p = t * 4;
      final side = p.floor() % 4;
      final f = p - p.floorToDouble();
      return switch (side) {
        0 => Offset(-w + 2 * w * f, -h),
        1 => Offset(w, -h + 2 * h * f),
        2 => Offset(w - 2 * w * f, h),
        _ => Offset(-w, h - 2 * h * f),
      };
    },
  );

  /// Lingkaran.
  static List<Offset> circle() => _outline(
    (t) => Offset(math.cos(t * math.pi * 2 - math.pi / 2),
            math.sin(t * math.pi * 2 - math.pi / 2)) *
        0.42,
  );

  /// Centang.
  static List<Offset> tick() => _outline((t) {
    const a = Offset(-0.28, 0.02);
    const b = Offset(-0.08, 0.24);
    const c = Offset(0.3, -0.2);
    final lenAB = (b - a).distance;
    final lenBC = (c - b).distance;
    final at = t * (lenAB + lenBC);
    return at < lenAB
        ? Offset.lerp(a, b, at / lenAB)!
        : Offset.lerp(b, c, (at - lenAB) / lenBC)!;
  });

  static List<Offset> _outline(Offset Function(double t) at) => [
    for (var i = 0; i < points; i++) at(i / points),
  ];

  static final _shapes = [sheet(), circle(), tick()];

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _MorphPainter(shape, color)),
  );
}

class _MorphPainter extends CustomPainter {
  const _MorphPainter(this.shape, this.color);

  final double shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final shapes = DuneMorphDots._shapes;
    final from = shape.floor().clamp(0, shapes.length - 1);
    final to = (from + 1).clamp(0, shapes.length - 1);
    final f = (shape - from).clamp(0.0, 1.0);
    final paint = Paint()..color = color;
    for (var i = 0; i < DuneMorphDots.points; i++) {
      final p = Offset.lerp(shapes[from][i], shapes[to][i], f)!;
      canvas.drawCircle(
        Offset(size.width / 2 + p.dx * size.width,
            size.height / 2 + p.dy * size.height),
        size.width * 0.026,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_MorphPainter old) =>
      old.shape != shape || old.color != color;
}

/// Proses pindah ke tempatnya (W22 `pulang`): sebuah bulatan terbang dari
/// [from] ke [to] dengan pegas lentur, mengecil, lalu hilang. Getar sedang saat
/// berangkat dan ringan saat sampai. Bila animasi sistem mati, tidak ada yang
/// terbang; pemanggil cukup mengganti status di baris tujuan.
Future<void> duneFlyProcess(
  BuildContext context, {
  required GlobalKey from,
  required GlobalKey to,
  required Widget child,
  double size = 52,
}) async {
  final overlay = Overlay.maybeOf(context);
  final start = from.currentContext?.findRenderObject();
  final end = to.currentContext?.findRenderObject();
  if (overlay == null ||
      MediaQuery.disableAnimationsOf(context) ||
      start is! RenderBox ||
      end is! RenderBox ||
      !start.attached ||
      !end.attached) {
    return;
  }
  final a = start.localToGlobal(start.size.center(Offset.zero));
  final b = end.localToGlobal(Offset(24, end.size.height / 2));
  final controller = AnimationController.unbounded(vsync: overlay);
  final entry = OverlayEntry(
    builder: (context) => AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final t = controller.value;
        final p = Offset.lerp(a, b, t)!;
        final scale = 1 - 0.7 * t.clamp(0.0, 1.0);
        final opacity = (1 - ((t - 0.75) / 0.25)).clamp(0.0, 1.0);
        return Positioned(
          left: p.dx - size / 2,
          top: p.dy - size / 2,
          width: size,
          height: size,
          child: IgnorePointer(
            child: Opacity(
              opacity: opacity,
              child: Transform.scale(scale: scale, child: child),
            ),
          ),
        );
      },
    ),
  );
  overlay.insert(entry);
  AppHaptics.press();
  await controller.animateWith(
    SpringSimulation(DuneSprings.lentur, 0, 1, 0, snapToEnd: true),
  );
  AppHaptics.lift();
  entry.remove();
  entry.dispose();
  controller.dispose();
}

/// Percik kecil yang memancar dari tengah sekali, saat [active] berubah
/// menjadi true (W04 `proses`). Tidak menangkap sentuhan dan boleh melewati
/// batas induknya. Dengan "kurangi gerak" tidak tergambar.
class DuneSparks extends StatefulWidget {
  const DuneSparks({
    super.key,
    required this.active,
    required this.color,
    this.reach = 34,
  });

  final bool active;
  final Color color;

  /// Jarak terjauh percik dari tengah.
  final double reach;

  @override
  State<DuneSparks> createState() => _DuneSparksState();
}

class _DuneSparksState extends State<DuneSparks>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );

  @override
  void didUpdateWidget(DuneSparks old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) {
      if (!(MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
        _controller.forward(from: 0);
      }
    } else if (!widget.active) {
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: CustomPaint(
      painter: _SparkPainter(
        progress: _controller,
        color: widget.color,
        reach: widget.reach,
      ),
    ),
  );
}

class _SparkPainter extends CustomPainter {
  _SparkPainter({
    required this.progress,
    required this.color,
    required this.reach,
  }) : super(repaint: progress);

  final Animation<double> progress;
  final Color color;
  final double reach;

  static const _count = 14;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t <= 0 || t >= 1) return;
    final center = size.center(Offset.zero);
    final out = Curves.easeOutCubic.transform(t);
    final fade = (1 - t).clamp(0.0, 1.0);
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..color = color.withValues(alpha: color.a * fade);
    for (var i = 0; i < _count; i++) {
      final angle = (i / _count) * math.pi * 2 + (i.isOdd ? 0.12 : 0);
      // Percik bergantian dekat dan jauh supaya tidak seperti roda.
      final distance = reach * (i.isEven ? 1 : 0.68) * out + 6;
      final radius = (i.isEven ? 2.6 : 1.8) * (1 - t * 0.6);
      canvas.drawCircle(
        center + Offset(math.cos(angle), math.sin(angle)) * distance,
        radius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_SparkPainter old) =>
      old.color != color || old.reach != reach;
}
