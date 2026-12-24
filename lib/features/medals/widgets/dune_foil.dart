import 'package:flutter/material.dart';

/// Kilap foil (`kilap`): pita cahaya miring yang bergeser mengikuti jari di
/// atas anak widget, lalu kembali ke tengah perlahan. Tidak memakai sensor
/// gerak. Dengan animasi sistem mati kilapnya diam.
class DuneFoil extends StatefulWidget {
  const DuneFoil({
    super.key,
    required this.child,
    this.radius = 26,
    this.strength = 0.32,
  });

  final Widget child;
  final double radius;

  /// Kepekatan puncak pita, 0-1.
  final double strength;

  @override
  State<DuneFoil> createState() => _DuneFoilState();
}

class _DuneFoilState extends State<DuneFoil>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pos = AnimationController(
    vsync: this,
    value: 0.5,
    duration: const Duration(milliseconds: 700),
  );

  @override
  void dispose() {
    _pos.dispose();
    super.dispose();
  }

  void _move(Offset local, double width) {
    if (width <= 0) return;
    _pos.value = (local.dx / width).clamp(0.0, 1.0);
  }

  void _rest() {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
    _pos.animateTo(0.5, curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => Listener(
        onPointerDown: (e) => _move(e.localPosition, box.maxWidth),
        onPointerMove: (e) => _move(e.localPosition, box.maxWidth),
        onPointerUp: (_) => _rest(),
        onPointerCancel: (_) => _rest(),
        child: AnimatedBuilder(
          animation: _pos,
          // Perspektif tipis: kartu ikut miring sedikit ke arah jari.
          builder: (context, child) {
            final reduce =
                MediaQuery.maybeDisableAnimationsOf(context) ?? false;
            if (reduce) return child!;
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0012)
                ..rotateY((_pos.value - 0.5) * 0.12),
              child: child,
            );
          },
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              widget.child,
              Positioned.fill(
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(widget.radius),
                      child: AnimatedBuilder(
                        animation: _pos,
                        builder: (context, _) {
                          final c = -0.6 + _pos.value * 2.2;
                          return DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment(c - 0.5, -1),
                                end: Alignment(c + 0.5, 1),
                                colors: [
                                  Colors.white.withValues(alpha: 0),
                                  Colors.white.withValues(
                                    alpha: widget.strength,
                                  ),
                                  Colors.white.withValues(alpha: 0),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
