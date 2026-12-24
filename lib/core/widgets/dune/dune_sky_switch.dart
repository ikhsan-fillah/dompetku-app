import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../motion/dune_spring.dart';
import '../../theme/dune/dune_tokens.dart';
import '../../utils/haptics.dart';

/// Sakelar bulan dan matahari (W23 `langit`) 100 × 46: malam di kiri dengan
/// bulan dan bintang, siang di kanan dengan matahari. Bukit pasir di bawahnya
/// bergeser dengan kecepatan berbeda. Pegas lentur, bisa dipotong di tengah
/// gerak; bila animasi sistem mati gambarnya langsung berganti.
class DuneSkySwitch extends StatelessWidget {
  const DuneSkySwitch({
    super.key,
    required this.isDay,
    required this.onChanged,
    required this.label,
  });

  final bool isDay;
  final ValueChanged<bool> onChanged;

  /// Dibacakan pembaca layar, mis. "Dune Siang".
  final String label;

  static const width = 100.0;
  static const height = 46.0;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Semantics(
      button: true,
      toggled: isDay,
      label: label,
      onTap: () => onChanged(!isDay),
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            AppHaptics.lift();
            onChanged(!isDay);
          },
          onHorizontalDragEnd: (d) {
            final v = d.velocity.pixelsPerSecond.dx;
            if (v.abs() < 80) return;
            final wantDay = v > 0;
            if (wantDay != isDay) {
              AppHaptics.lift();
              onChanged(wantDay);
            }
          },
          child: SizedBox(
            width: width,
            height: height,
            child: DuneSpringBuilder(
              target: isDay ? 1 : 0,
              spring: DuneSprings.lentur,
              builder: (context, t, _) => DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(height / 2),
                  boxShadow: [
                    BoxShadow(
                      color: tokens.shadow.withValues(
                        alpha: tokens.isDay ? 0.35 : 0.5,
                      ),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                      spreadRadius: -4,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(height / 2),
                  child: CustomPaint(
                    key: const ValueKey('dune-sky-switch'),
                    painter: _SkyPainter(t),
                    foregroundPainter: _RimPainter(tokens.panelRim),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RimPainter extends CustomPainter {
  const _RimPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(0.5),
        Radius.circular(size.height / 2),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_RimPainter old) => old.color != color;
}

class _SkyPainter extends CustomPainter {
  const _SkyPainter(this.t);

  /// 0 malam, 1 siang.
  final double t;

  static const _stars = [
    Offset(60, 8),
    Offset(74, 14),
    Offset(88, 9),
    Offset(82, 22),
    Offset(94, 18),
    Offset(68, 24),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // Langit.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(const Color(0xFF14183A), const Color(0xFFE6B26A), t)!,
            Color.lerp(const Color(0xFF3A2638), const Color(0xFFF6DDA6), t)!,
          ],
        ).createShader(rect),
    );
    // Bintang memudar saat siang.
    final star = Paint()..color = Colors.white.withValues(alpha: 1 - t);
    for (final (i, s) in _stars.indexed) {
      canvas.drawCircle(s, i.isEven ? 1.1 : 0.8, star);
    }
    // Bulan dan matahari bertukar tempat di lintasan yang sama.
    final x = 24 + 52 * t;
    final center = Offset(x, 21);
    if (t < 1) {
      final moon = Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.3),
          colors: [Color(0xFFF2EFE8), Color(0xFFC9C5BC)],
        ).createShader(Rect.fromCircle(center: center, radius: 15))
        ..color = Colors.white.withValues(alpha: 1 - t);
      canvas.saveLayer(
        Rect.fromCircle(center: center, radius: 18),
        Paint()..color = Colors.white.withValues(alpha: 1 - t),
      );
      canvas.drawCircle(center, 15, moon);
      final crater = Paint()..color = const Color(0x33806C58);
      canvas.drawCircle(center + const Offset(-4, -3), 3.2, crater);
      canvas.drawCircle(center + const Offset(5, 4), 2.4, crater);
      canvas.drawCircle(center + const Offset(2, -6), 1.7, crater);
      canvas.restore();
    }
    if (t > 0) {
      canvas.saveLayer(
        Rect.fromCircle(center: center, radius: 30),
        Paint()..color = Colors.white.withValues(alpha: t),
      );
      canvas.drawCircle(
        center,
        24,
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0x66FFE2A0), Color(0x00FFE2A0)],
          ).createShader(Rect.fromCircle(center: center, radius: 24)),
      );
      canvas.drawCircle(
        center,
        14,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.3, -0.3),
            colors: [Color(0xFFFFF0B8), Color(0xFFF2A93B)],
          ).createShader(Rect.fromCircle(center: center, radius: 14)),
      );
      canvas.restore();
    }
    // Bukit pasir: dua lapis bergeser dengan kecepatan berbeda.
    void hill(double base, double amp, double phase, Color color) {
      final path = Path()..moveTo(0, size.height);
      for (var px = 0.0; px <= size.width; px += 2) {
        path.lineTo(
          px,
          base + amp * math.sin(px / size.width * 2 * math.pi + phase),
        );
      }
      path
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(path, Paint()..color = color);
    }

    hill(
      34,
      3.2,
      0.6 + t * 1.2,
      Color.lerp(const Color(0xFFA85A27), const Color(0xFFD9A15B), t)!,
    );
    hill(
      39,
      2.4,
      2.4 + t * 2.6,
      Color.lerp(const Color(0xFF7C3F1C), const Color(0xFFC07F3E), t)!,
    );
  }

  @override
  bool shouldRepaint(_SkyPainter old) => old.t != t;
}
