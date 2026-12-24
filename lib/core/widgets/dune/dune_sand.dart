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
