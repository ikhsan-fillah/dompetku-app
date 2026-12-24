import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../motion/dune_spring.dart';
import 'dune_frames.dart';

/// Jam pasir Anggaran: 196 × 334 menurut prototipe. Pasir turun sesuai sisa
/// (lihat [DuneFrames]) dan jamnya bisa dimiringkan sampai ±[maxTilt] derajat
/// dengan jari; saat dilepas ia kembali tegak dengan pegas pantul.
class DuneHourglass extends StatefulWidget {
  const DuneHourglass({
    super.key,
    required this.value,
    required this.semanticLabel,
    this.width = 196,
  });

  /// Porsi anggaran yang tersisa, 0 sampai 1.
  final double value;
  final String semanticLabel;
  final double width;

  /// Sudut miring terjauh, dalam derajat.
  static const maxTilt = 44.0;

  @override
  State<DuneHourglass> createState() => _DuneHourglassState();
}

class _DuneHourglassState extends State<DuneHourglass>
    with SingleTickerProviderStateMixin {
  /// Sudut miring saat ini dalam derajat.
  late final AnimationController _tilt = AnimationController.unbounded(
    vsync: this,
  );

  /// Jari bergeser sejauh ini (piksel) untuk memiringkan satu derajat.
  static const _pixelsPerDegree = 3.0;

  @override
  void dispose() {
    _tilt.dispose();
    super.dispose();
  }

  void _update(DragUpdateDetails details) {
    final next = _tilt.value + details.delta.dx / _pixelsPerDegree;
    // Melewati batas terasa berat: hanya sepertiga dari gerak jari yang ikut.
    final over = next.abs() - DuneHourglass.maxTilt;
    _tilt.value = over > 0
        ? next.sign * (DuneHourglass.maxTilt + over / 3)
        : next;
  }

  void _release(DragEndDetails details) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _tilt.value = 0;
      return;
    }
    _tilt.animateWith(
      SpringSimulation(
        DuneSprings.pantul,
        _tilt.value,
        0,
        details.velocity.pixelsPerSecond.dx / _pixelsPerDegree,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (_) => _tilt.stop(),
      onHorizontalDragUpdate: _update,
      onHorizontalDragEnd: _release,
      onHorizontalDragCancel: () => _release(DragEndDetails()),
      child: AnimatedBuilder(
        animation: _tilt,
        builder: (context, child) =>
            Transform.rotate(angle: _tilt.value * math.pi / 180, child: child),
        child: DuneFrames.hourglass(
          key: const ValueKey('hourglass-frames'),
          value: widget.value,
          width: widget.width,
          semanticLabel: widget.semanticLabel,
          haptic: true,
        ),
      ),
    );
  }
}

/// Gundukan pasir di kaki jam pasir: punggungnya naik ke puncak tepat di tengah
/// jam, lalu turun ke tepi kanan, dengan ekor tipis ke kiri yang memudar. Isinya
/// bintik pasir yang tetap (bukan acak setiap gambar).
class DuneSandMound extends StatelessWidget {
  const DuneSandMound({super.key, required this.day, this.peakFromRight = 98});

  final bool day;

  /// Jarak puncak dari tepi kanan; samakan dengan separuh lebar jam pasir.
  final double peakFromRight;

  /// Tinggi gambar gundukan.
  static const height = 112.0;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: const Size.fromHeight(height),
          painter: _MoundPainter(day: day, peakFromRight: peakFromRight),
        ),
      ),
    );
  }
}

class _MoundPainter extends CustomPainter {
  const _MoundPainter({required this.day, required this.peakFromRight});

  final bool day;
  final double peakFromRight;

  Path _ridge(Size size) {
    final w = size.width;
    final px = w - peakFromRight;
    return Path()
      ..moveTo(0, 73)
      ..cubicTo(60, 75, 130, 75, px - 105, 66)
      ..cubicTo(px - 62, 58, px - 32, 28, px - 8, 10)
      ..cubicTo(px - 3, 5, px + 3, 5, px + 8, 9)
      ..cubicTo(px + 40, 30, px + 75, 50, w, 66);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final ridge = _ridge(size);
    final body = Path.from(ridge)
      ..lineTo(w, size.height)
      ..lineTo(0, size.height)
      ..close();

    final top = day ? const Color(0xFFEBC58C) : const Color(0xFFD9A467);
    final mid = day ? const Color(0xFFDDB070) : const Color(0xFFB27C45);
    final low = day ? const Color(0xFFD2A560) : const Color(0xFF7A4C28);
    final fade = day ? const Color(0xFFEAD7B9) : const Color(0xFF15100C);
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top, mid, low, fade.withValues(alpha: 0)],
          stops: const [0, 0.32, 0.66, 1],
        ).createShader(Offset.zero & size),
    );

    // Bintik pasir: posisinya ditetapkan oleh benih, jadi tidak berkedip.
    final random = math.Random(7);
    final light = Paint()
      ..color = (day ? const Color(0xFFFFF3DC) : const Color(0xFFF6D9A6))
          .withValues(alpha: day ? 0.5 : 0.22);
    final dark = Paint()
      ..color = (day ? const Color(0xFF8A5A2A) : const Color(0xFF3A2112))
          .withValues(alpha: day ? 0.22 : 0.34);
    for (var i = 0; i < 900; i++) {
      final x = random.nextDouble() * w;
      final y = 4 + random.nextDouble() * (size.height - 30);
      if (!body.contains(Offset(x, y))) continue;
      canvas.drawCircle(
        Offset(x, y),
        0.45 + random.nextDouble() * 0.5,
        random.nextBool() ? light : dark,
      );
    }

    // Garis cahaya di punggung; ekor kirinya memudar.
    canvas.drawPath(
      ridge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0),
            (day ? const Color(0xFFFFF6E4) : const Color(0xFFFFE9C2))
                .withValues(alpha: day ? 0.9 : 0.85),
          ],
          stops: const [0.04, 0.4],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_MoundPainter old) =>
      old.day != day || old.peakFromRight != peakFromRight;
}
