import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Debu gurun (W15): 26 butir hanyut pelan selama 6 detik, memudar, lalu
/// berhenti sendiri. Hanya untuk Beranda dan Splash. Tanpa "kurangi gerak"
/// tidak ada debu sama sekali.
class DuneDust extends StatefulWidget {
  const DuneDust({
    super.key,
    this.color = const Color(0xFFFFD9A8),
    this.duration = const Duration(seconds: 6),
    this.count = 26,
    this.seed = 11,
  });

  final Color color;
  final Duration duration;
  final int count;
  final int seed;

  @override
  State<DuneDust> createState() => _DuneDustState();
}

class _DuneDustState extends State<DuneDust>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final Float32List _seeds = _makeSeeds(widget.count, widget.seed);
  bool _started = false;

  /// Per butir: x, y awal (0-1), kecepatan, ukuran.
  static Float32List _makeSeeds(int count, int seed) {
    final random = math.Random(seed);
    final list = Float32List(count * 4);
    for (var i = 0; i < count; i++) {
      list[i * 4] = random.nextDouble();
      list[i * 4 + 1] = random.nextDouble();
      list[i * 4 + 2] = 0.5 + random.nextDouble();
      list[i * 4 + 3] = 1 + random.nextDouble() * 1.4;
    }
    return list;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!(MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => _controller.isCompleted
              ? const SizedBox.shrink()
              : RepaintBoundary(
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: _DustPainter(
                      seeds: _seeds,
                      progress: _controller.value,
                      color: widget.color,
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

class _DustPainter extends CustomPainter {
  _DustPainter({
    required this.seeds,
    required this.progress,
    required this.color,
  });

  final Float32List seeds;
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // Naik pelan di awal, memudar di akhir supaya berhenti tanpa terputus.
    final fade =
        math.min(1.0, progress * 6) * (1 - Curves.easeIn.transform(progress));
    if (fade <= 0) return;
    final count = seeds.length ~/ 4;
    final points = Float32List(count * 2);
    for (var i = 0; i < count; i++) {
      final speed = seeds[i * 4 + 2];
      points[i * 2] =
          ((seeds[i * 4] * size.width + progress * 90 * speed) % size.width);
      points[i * 2 + 1] =
          ((seeds[i * 4 + 1] * size.height - progress * 30 * speed) %
          size.height);
    }
    final paint = Paint()
      ..color = color.withValues(alpha: 0.55 * fade)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    canvas.drawRawPoints(ui.PointMode.points, points, paint);
  }

  @override
  bool shouldRepaint(_DustPainter old) => old.progress != progress;
}

/// Baris yang dihapus pecah menjadi butir pasir (angka prototipe): butir lepas
/// dari kanan ke kiri, terbawa angin ke kanan atas, lalu hilang. Satu painter
/// di overlay akar, dibuang setelah selesai.
void duneSandBurst(
  OverlayState overlay,
  Rect rect,
  List<Color> colors, {
  int count = 950,
}) {
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => Positioned.fill(
      child: DuneSandBurst(
        rect: rect,
        colors: colors,
        count: count,
        onDone: () {
          if (entry.mounted) entry.remove();
        },
      ),
    ),
  );
  overlay.insert(entry);
}

class DuneSandBurst extends StatefulWidget {
  const DuneSandBurst({
    super.key,
    required this.rect,
    required this.colors,
    required this.count,
    required this.onDone,
  });

  final Rect rect;
  final List<Color> colors;
  final int count;
  final VoidCallback onDone;

  @override
  State<DuneSandBurst> createState() => _DuneSandBurstState();
}

class _DuneSandBurstState extends State<DuneSandBurst>
    with SingleTickerProviderStateMixin {
  /// Tunda terlama (27) ditambah umur terlama (95), dalam bingkai 60 fps.
  static const _frames = 122;

  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(microseconds: _frames * 1000000 ~/ 60),
  );
  late final Float32List _grains = _SandPainter.make(
    widget.rect,
    widget.count,
    widget.colors.length,
  );

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _SandPainter(_grains, widget.colors, _c, _frames),
        ),
      ),
    ),
  );
}

class _SandPainter extends CustomPainter {
  _SandPainter(this.grains, this.colors, this.progress, this.frames)
    : super(repaint: progress);

  final Float32List grains;
  final List<Color> colors;
  final Animation<double> progress;
  final int frames;

  static const _stride = 12;

  /// Per butir: x, y, tunda, vx, vy, ax, gravitasi, umur, ukuran, fase
  /// goyang, pekat, warna.
  static Float32List make(Rect rect, int count, int colors) {
    final random = math.Random();
    double between(double a, double b) => a + random.nextDouble() * (b - a);
    final list = Float32List(count * _stride);
    for (var i = 0; i < count; i++) {
      final x = rect.left + random.nextDouble() * rect.width;
      final k = random.nextDouble();
      final size = k < 0.7
          ? between(0.8, 1.6)
          : k < 0.95
          ? between(1.6, 2.6)
          : between(2.6, 3.6);
      list.setAll(i * _stride, [
        x,
        rect.top + random.nextDouble() * rect.height,
        math.max(0, (rect.right - x) / rect.width * 25 + between(-2, 2)),
        between(0.3, 2.4) / (size * 0.6),
        between(-1.6, -0.1),
        between(0.015, 0.06),
        size > 2.6 ? 0.03 : -0.01,
        between(45, 95),
        size,
        between(0, 6.283),
        between(0.65, 1),
        random.nextInt(colors).toDouble(),
      ]);
    }
    return list;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final frame = progress.value * frames;
    final paint = Paint();
    for (var i = 0; i < grains.length; i += _stride) {
      final t = frame - grains[i + 2];
      final life = grains[i + 7];
      if (t <= 0 || t >= life) continue;
      final w = grains[i + 9];
      // Percepatan dijumlahkan per bingkai, ditambah goyang angin.
      final x =
          grains[i] +
          grains[i + 3] * t +
          grains[i + 5] * t * (t + 1) / 2 +
          0.3 * t * math.cos(w) -
          2 * (math.sin(0.15 * t + w) - math.sin(w));
      final y =
          grains[i + 1] +
          grains[i + 4] * t +
          grains[i + 6] * t * (t + 1) / 2 -
          0.318 * t * math.sin(w) +
          2.89 * (math.cos(w) - math.cos(0.11 * t + w));
      final s = grains[i + 8];
      paint.color = colors[grains[i + 11].toInt()].withValues(
        alpha: grains[i + 10] * (1 - t / life),
      );
      if (s > 2.2) {
        canvas.drawCircle(Offset(x, y), s / 2, paint);
      } else {
        canvas.drawRect(Rect.fromLTWH(x, y, s, s), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_SandPainter old) => old.grains != grains;
}
