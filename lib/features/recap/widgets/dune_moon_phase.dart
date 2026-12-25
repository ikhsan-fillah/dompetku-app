import 'package:flutter/material.dart';

import '../../../core/theme/dune/dune_assets.dart';
import '../../../core/theme/dune/dune_tokens.dart';

/// Satu bulan di daftar Rekap. [fraction] 0-1 adalah bagian yang terang:
/// 0 gelap penuh (bulan tanpa data), 1 purnama. Bagian gelap digambar sebagai
/// lingkaran yang bergeser dari kanan, jadi tepi terangnya melengkung seperti
/// fase bulan sungguhan. [glow] mewarnai jingga dan memberi cahaya (bulan
/// terberat atau yang sedang berjalan).
class DuneMoonPhase extends StatelessWidget {
  const DuneMoonPhase({
    super.key,
    required this.fraction,
    this.size = 46,
    this.glow = false,
    this.dim = false,
  });

  final double fraction;
  final double size;
  final bool glow;

  /// Bulan yang belum tiba: redup.
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final f = fraction.clamp(0.0, 1.0);
    final day = DuneTokens.maybeOf(context)?.isDay ?? false;
    final shift = f * size;
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: glow
              ? const [
                  BoxShadow(
                    color: Color(0x66F29A4A),
                    blurRadius: 14,
                    spreadRadius: 2,
                  ),
                ]
              : null,
        ),
        child: ClipOval(
          child: Opacity(
            opacity: dim ? 0.4 : 1,
            child: Stack(
              fit: StackFit.expand,
              children: [
                glow
                    ? ColorFiltered(
                        colorFilter: const ColorFilter.matrix(<double>[
                          1.05, 0.25, 0, 0, 20, //
                          0.15, 0.85, 0, 0, 8,
                          0, 0.1, 0.45, 0, -10,
                          0, 0, 0, 1, 0,
                        ]),
                        child: Image.asset(
                          DuneArt.moonLargeFull.resolve(isDay: false),
                          fit: BoxFit.cover,
                          excludeFromSemantics: true,
                          cacheWidth: (size * 3).round(),
                        ),
                      )
                    : ColorFiltered(
                        // Di Siang bulan dihangatkan agar menyatu dengan pasir.
                        colorFilter: day
                            ? const ColorFilter.matrix(<double>[
                                1.3, 0, 0, 0, 8, //
                                0, 1.2, 0, 0, 4,
                                0, 0, 1.0, 0, 0,
                                0, 0, 0, 1, 0,
                              ])
                            : const ColorFilter.mode(
                                Color(0xFFFFFFFF),
                                BlendMode.modulate,
                              ),
                        child: Image.asset(
                          DuneArt.moonLargeFull.resolve(isDay: false),
                          fit: BoxFit.cover,
                          excludeFromSemantics: true,
                          cacheWidth: (size * 3).round(),
                        ),
                      ),
                if (f < 1)
                  Positioned(
                    left: shift,
                    top: 0,
                    width: size,
                    height: size,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: day
                            ? const Color(0xEBC8A878)
                            : const Color(0xF2140E0B),
                      ),
                    ),
                  ),
                // Cincin tipis supaya tepi bulan tetap terbaca di atas pasir.
                DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Color(day ? 0x1A000000 : 0x33000000),
                      width: 1.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
