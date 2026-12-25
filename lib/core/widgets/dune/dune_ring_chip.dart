import 'package:flutter/material.dart';

import '../../motion/dune_spring.dart';
import '../../theme/dune/dune_theme.dart';
import '../../theme/dune/dune_tokens.dart';
import '../../utils/haptics.dart';
import 'dune_press.dart';
import 'dune_surface.dart';

/// Garis tepi yang menggambar dirinya (W04, gerak `chip`): saat [on] menjadi
/// true garis [color] berjalan mengelilingi kotak dari kiri atas, dengan pegas
/// lentur; saat false garis surut. Bila animasi dimatikan garis langsung utuh
/// atau hilang.
class DuneRingFrame extends StatelessWidget {
  const DuneRingFrame({
    super.key,
    required this.on,
    required this.radius,
    required this.color,
    required this.child,
    this.width = 2,
  });

  final bool on;
  final double radius;
  final Color color;
  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) => DuneSpringBuilder(
    target: on ? 1 : 0,
    spring: DuneSprings.lentur,
    child: child,
    builder: (context, value, child) => CustomPaint(
      foregroundPainter: _RingPainter(
        progress: value.clamp(0.0, 1.0),
        radius: radius,
        color: color,
        width: width,
      ),
      child: child,
    ),
  );
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.radius,
    required this.color,
    required this.width,
  });

  final double progress;
  final double radius;
  final Color color;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.001) return;
    final rect = (Offset.zero & size).deflate(width / 2);
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(radius - width / 2)),
      );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..color = color;
    if (progress >= 0.999) {
      canvas.drawPath(path, paint);
      return;
    }
    for (final metric in path.computeMetrics()) {
      canvas.drawPath(metric.extractPath(0, metric.length * progress), paint);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress ||
      old.radius != radius ||
      old.color != color ||
      old.width != width;
}

/// Chip pilihan Dune 38 piksel: pil kaca gelap dengan garis tepi, dan saat
/// terpilih berisi warna teks dengan garis yang menggambar diri. Dipakai
/// Transaksi, Urutkan dan saring.
class DuneRingChip extends StatelessWidget {
  const DuneRingChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.height = 38,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final double height;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final ink = selected ? tokens.background : tokens.textSoft;
    return Semantics(
      button: true,
      selected: selected,
      child: DunePress(
        enabled: onTap != null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap == null
              ? null
              : () {
                  if (!selected) AppHaptics.sel();
                  onTap!();
                },
          // Area ketuk 48 piksel; yang tampak 38.
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: DuneRingFrame(
                on: selected,
                radius: height / 2,
                color: tokens.text,
                width: 1.5,
                child: DuneThinGlass(
                  radius: height / 2,
                  // Chip terpilih berisi krem, bukan kaca.
                  edgeProgress: selected ? 0 : 1,
                  child: AnimatedContainer(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    height: height,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: ShapeDecoration(
                      color: tokens.text.withValues(alpha: selected ? 1 : 0),
                      shape: const StadiumBorder(),
                      shadows: selected && !tokens.isDay
                          ? [
                              BoxShadow(
                                color: tokens.text.withValues(alpha: 0.25),
                                blurRadius: 14,
                                spreadRadius: -4,
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      label,
                      maxLines: 1,
                      style: DuneText.body(
                        context,
                        size: 13,
                        weight: FontWeight.w600,
                        color: ink,
                        height: 1.2,
                      ),
                    ),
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
