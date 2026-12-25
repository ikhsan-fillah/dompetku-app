import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Bulan kecil untuk satu hari di Kalender. [fill] 0 sampai 1 adalah fase:
/// 0 bulan baru (tidak ada pengeluaran), 1 purnama (tiga kali rata-rata harian
/// atau lebih). Hari tanpa catatan hanya berupa cincin tipis.
class MoonDisc extends StatelessWidget {
  const MoonDisc({
    super.key,
    required this.fill,
    required this.lit,
    required this.rim,
    this.size = 28,
    this.recorded = true,
    this.patched = false,
    this.glow = false,
  });

  final double fill;
  final Color lit;
  final Color rim;
  final double size;

  /// Hari punya catatan atau tambalan. Yang belum tercatat digambar samar.
  final bool recorded;

  /// Ditambal sebagai "tidak belanja": cakram penuh bergaris putus.
  final bool patched;

  /// Purnama boros: cincin terang di sekeliling.
  final bool glow;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: MoonPainter(
        fill: fill,
        lit: lit,
        rim: rim,
        recorded: recorded,
        patched: patched,
        glow: glow,
      ),
    ),
  );
}

class MoonPainter extends CustomPainter {
  MoonPainter({
    required this.fill,
    required this.lit,
    required this.rim,
    required this.recorded,
    required this.patched,
    required this.glow,
  });

  final double fill;
  final Color lit;
  final Color rim;
  final bool recorded;
  final bool patched;
  final bool glow;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2 - 2;
    final c = size.center(Offset.zero);
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = recorded ? rim : rim.withValues(alpha: 0.4);
    canvas.drawCircle(c, r, outline);

    if (patched) {
      // Garis putus melingkar: "sengaja kosong".
      final dash = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = lit;
      const segments = 14;
      for (var i = 0; i < segments; i++) {
        final start = i * 2 * math.pi / segments;
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: r - 3),
          start,
          math.pi / segments,
          false,
          dash,
        );
      }
      return;
    }

    final f = fill.clamp(0.0, 1.0);
    if (f >= 0.03) {
      canvas.drawPath(_litPath(c, r - 1.5, f), Paint()..color = lit);
    }
    if (glow) {
      canvas.drawCircle(
        c,
        r + 1,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = lit.withValues(alpha: 0.9),
      );
    }
  }

  /// Bagian terang: setengah lingkaran kanan, ditambah atau dikurangi elips
  /// penanda fase, seperti bulan sabit (f < 0,5) dan cembung (f > 0,5).
  static Path _litPath(Offset c, double r, double f) {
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
  bool shouldRepaint(MoonPainter old) =>
      old.fill != fill ||
      old.lit != lit ||
      old.rim != rim ||
      old.recorded != recorded ||
      old.patched != patched ||
      old.glow != glow;
}
