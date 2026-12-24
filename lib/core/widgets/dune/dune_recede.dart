import 'package:flutter/material.dart';

/// Halaman di belakang lembar bawah Dune mundur: mengecil ke 0,94, turun 8
/// piksel, menggelap 0,5, dan sudutnya membulat 34. Lembar mengisi
/// [progress] (0 = tertutup, 1 = terbuka penuh) dan [DuneRecedeHost] di
/// halaman membacanya.
abstract final class DuneRecede {
  static final progress = ValueNotifier<double>(0);

  static const scale = 0.94;
  static const drop = 8.0;
  static const dim = 0.5;
  static const radius = 34.0;
}

/// Membungkus satu halaman Dune supaya ikut mundur saat lembar terbuka. Pohon
/// widget-nya tetap sama saat tidak ada lembar, jadi isi halaman tidak
/// kehilangan keadaannya.
class DuneRecedeHost extends StatelessWidget {
  const DuneRecedeHost({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<double>(
    valueListenable: DuneRecede.progress,
    child: child,
    builder: (context, value, child) {
      final v = value.clamp(0.0, 1.0);
      final active = v > 0.001;
      return ColoredBox(
        color: Colors.black,
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..translateByDouble(0, DuneRecede.drop * v, 0, 1)
            ..scaleByDouble(
              1 - (1 - DuneRecede.scale) * v,
              1 - (1 - DuneRecede.scale) * v,
              1,
              1,
            ),
          child: ClipRRect(
            clipBehavior: active ? Clip.antiAlias : Clip.none,
            borderRadius: BorderRadius.circular(DuneRecede.radius * v),
            child: Stack(
              fit: StackFit.passthrough,
              children: [
                child!,
                if (active)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: ColoredBox(
                        color: Colors.black.withValues(
                          alpha: DuneRecede.dim * v,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
