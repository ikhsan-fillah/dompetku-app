import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/dune/dune_assets.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/widgets/dune/dune_motion.dart';

/// Splash tema Dune: cacing pasir memenuhi layar, kamera maju pelan.
class DuneSplashView extends StatelessWidget {
  const DuneSplashView({super.key, required this.loader});

  final Animation<double> loader;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final base = tokens.isDay ? tokens.background : const Color(0xFF17100B);
    final ink = tokens.isDay ? tokens.text : const Color(0xFFF6E7CC);
    return Scaffold(
      backgroundColor: base,
      body: LayoutBuilder(
        builder: (context, box) {
          // Ukuran kanvas 390 x 844; gambar selalu menutup lebar dan tinggi.
          final scale = math.max(box.maxWidth / 390, box.maxHeight / 844);
          return Stack(
            children: [
              Positioned(
                left: box.maxWidth / 2 - 285 * scale,
                top: 0,
                width: 560 * scale,
                height: 784 * scale,
                child: DuneDrift(
                  alignment: const Alignment(0.02, 0.12),
                  duration: const Duration(seconds: 14),
                  child: DuneImage(DuneArt.wormPoster, isDay: tokens.isDay),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.66, 0.8, 0.905],
                      colors: [
                        base.withValues(alpha: 0),
                        base.withValues(alpha: 0.72),
                        base,
                      ],
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 14),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          // Mengimbangi jarak huruf di ujung kanan.
                          padding: const EdgeInsets.only(left: 13.6),
                          child: Text(
                            'TALLY',
                            style: DuneText.brand().copyWith(color: ink),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Uangmu, catatanmu, tetap di ponselmu.'.tr,
                        textAlign: TextAlign.center,
                        style: DuneText.tale(context, size: 19),
                      ),
                      const SizedBox(height: 14),
                      Center(
                        child: Semantics(
                          label: 'Menyiapkan Tally'.tr,
                          child: _Loader(animation: loader),
                        ),
                      ),
                      const SizedBox(height: 26),
                      Text(
                        'Konsep penggemar, bukan produk resmi Dune'.tr,
                        textAlign: TextAlign.center,
                        style: DuneText.body(
                          context,
                          size: 11,
                          color: tokens.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Butir rempah yang bergeser bolak-balik di garis tipis.
class _Loader extends StatelessWidget {
  const _Loader({required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return SizedBox(
      width: 96,
      height: 2,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(1),
          color: tokens.text.withValues(alpha: 0.18),
        ),
        child: AlignTransition(
          alignment: animation.drive(
            TweenSequence([
              for (final (from, to) in const [(-1.0, 1.0), (1.0, -1.0)])
                TweenSequenceItem(
                  weight: 1,
                  tween: AlignmentTween(
                    begin: Alignment(from, 0),
                    end: Alignment(to, 0),
                  ).chain(CurveTween(curve: Curves.easeInOut)),
                ),
            ]),
          ),
          child: SizedBox(
            width: 44,
            height: 2,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(1),
                color: tokens.accent,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
