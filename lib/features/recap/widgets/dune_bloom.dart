import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../../core/motion/dune_spring.dart';
import '../../../core/utils/haptics.dart';

/// Kurva dari pegas: nilainya mengikuti SpringSimulation dari 0 ke 1.
class DuneSpringCurve extends Curve {
  const DuneSpringCurve(this.spring, {this.seconds = 0.7});

  final SpringDescription spring;
  final double seconds;

  @override
  double transformInternal(double t) {
    if (t >= 1) return 1;
    return SpringSimulation(spring, 0, 1, 0).x(t * seconds);
  }
}

/// Membuka [page] dengan "mekar": kotak asal ([origin], mis. kartu bulan)
/// membesar dengan sudut membulat sampai memenuhi layar, dan halamannya
/// tersingkap di dalamnya. Dengan animasi sistem mati halaman langsung
/// terbuka.
Future<T?> openBloom<T>(BuildContext origin, Widget page) {
  final box = origin.findRenderObject();
  final navigator = Navigator.of(origin);
  final reduce = MediaQuery.maybeDisableAnimationsOf(origin) ?? false;
  Rect? from;
  if (box is RenderBox && box.hasSize && box.attached) {
    from = box.localToGlobal(Offset.zero) & box.size;
  }
  AppHaptics.lift();
  if (from == null || reduce) {
    return navigator.push<T>(
      PageRouteBuilder<T>(
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (_, _, _) => page,
      ),
    );
  }
  final start = from;
  return navigator.push<T>(
    PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 620),
      reverseTransitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (_, _, _) => page,
      transitionsBuilder: (context, animation, secondary, child) {
        final screen = MediaQuery.sizeOf(context);
        final curved = CurvedAnimation(
          parent: animation,
          curve: const DuneSpringCurve(DuneSprings.halus),
          reverseCurve: Curves.easeInCubic,
        );
        return AnimatedBuilder(
          animation: curved,
          builder: (context, _) {
            final t = curved.value.clamp(0.0, 1.0);
            final rect = Rect.lerp(start, Offset.zero & screen, t)!;
            return Stack(
              children: [
                Positioned.fromRect(
                  rect: rect,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28 * (1 - t)),
                    child: OverflowBox(
                      minWidth: screen.width,
                      maxWidth: screen.width,
                      minHeight: screen.height,
                      maxHeight: screen.height,
                      child: Opacity(
                        opacity: math.min(1.0, t * 2.4),
                        child: child,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    ),
  );
}
