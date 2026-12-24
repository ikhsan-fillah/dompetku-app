import 'package:flutter/material.dart';

import '../../motion/dune_spring.dart';

/// Rincian yang membuka di tempat (W14, gerak `lipat`): tinggi bertambah
/// dengan pegas lentur seperti `SizeTransition`, dan isinya menyusul satu per
/// satu dengan jeda kecil ([stagger] dari seluruh gerak) sambil naik sedikit.
/// Saat animasi sistem dimatikan rincian langsung terbuka atau tertutup.
///
/// Getar ketukan (`selectionClick`) dipegang pemanggil, di ketukan yang
/// membuka baris.
class DuneFold extends StatelessWidget {
  const DuneFold({
    super.key,
    required this.open,
    required this.children,
    this.padding = EdgeInsets.zero,
    this.stagger = 0.12,
  });

  final bool open;
  final List<Widget> children;
  final EdgeInsetsGeometry padding;

  /// Selisih awal tiap isi, sebagai bagian dari gerak (0 sampai 1).
  final double stagger;

  @override
  Widget build(BuildContext context) => DuneSpringBuilder(
    target: open ? 1 : 0,
    spring: DuneSprings.lentur,
    builder: (context, v, _) {
      // Pegas boleh melewati 1 sedikit: tinggi ikut melenting, isi tidak.
      final t = v.clamp(0.0, 1.2);
      if (t <= 0.001) return const SizedBox(width: double.infinity);
      return ClipRect(
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: t,
          child: Padding(
            padding: padding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, child) in children.indexed)
                  _Staggered(
                    progress: _step(v, i, children.length),
                    child: child,
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );

  double _step(double v, int index, int count) {
    final start = count <= 1 ? 0.0 : stagger * index / (count - 1);
    return ((v - start) / (1 - stagger)).clamp(0.0, 1.0);
  }
}

class _Staggered extends StatelessWidget {
  const _Staggered({required this.progress, required this.child});

  final double progress;
  final Widget child;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: progress,
    child: Transform.translate(
      offset: Offset(0, 8 * (1 - progress)),
      child: child,
    ),
  );
}
