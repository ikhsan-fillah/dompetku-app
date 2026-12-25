import 'package:flutter/material.dart';

import '../../../core/theme/dune/dune_assets.dart';
import '../../../core/widgets/dune/dune_motion.dart';

/// Langit dasar sebuah kartu Rekap di Dune. Mengikuti kartu di desain
/// (gen/rekap.py): MALAM, SENJA, atau SIANG.
enum StorySky {
  night(DuneArt.desertNight),
  dusk(DuneArt.desert),
  day(DuneArt.desertDay),
  hall(DuneArt.hall),
  sand(DuneArt.sandTexture),
  moonrise(DuneArt.moonrise);

  const StorySky(this.art);

  final DuneArt art;
}

/// Pemandangan di belakang satu kartu Rekap Dune: gambar dasar, bulan besar
/// atau medali bila kartunya punya, dan lapisan warna kartu di atasnya supaya
/// teks tetap terbaca. Tally klasik tidak memakainya.
class StoryScene {
  const StoryScene(this.sky, {this.moon = false, this.medal, this.water});

  final StorySky sky;

  /// Bulan besar di pojok kanan atas (kartu malam).
  final bool moon;

  /// Id medali (lihat [DuneArt.medal]) yang menempel di pojok kanan bawah.
  final String? medal;

  /// Bingkai bejana air (0-1) di pojok kanan bawah, untuk kartu tabungan.
  final double? water;
}

/// Menggambar [scene] di belakang kartu bercat [tint]. Lapisan [tint] makin
/// pekat ke bawah, jadi gambar terlihat di atas dan teks di bawahnya aman.
class StorySceneBackdrop extends StatelessWidget {
  const StorySceneBackdrop({
    super.key,
    required this.scene,
    required this.tint,
    required this.isDay,
  });

  final StoryScene scene;
  final Color tint;
  final bool isDay;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    Widget art = DuneImage(scene.sky.art, isDay: isDay);
    if (!reduce) art = DuneDrift(scale: 1.08, child: art);
    return Stack(
      key: const ValueKey('story-scene'),
      fit: StackFit.expand,
      children: [
        art,
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                tint.withValues(alpha: 0.55),
                tint.withValues(alpha: 0.84),
                tint.withValues(alpha: 0.93),
              ],
              stops: const [0, 0.45, 1],
            ),
          ),
        ),
        if (scene.moon)
          Positioned(
            key: const ValueKey('story-scene-moon'),
            top: 64,
            right: -28,
            width: 150,
            height: 150,
            child: Opacity(
              opacity: 0.85,
              child: DuneImage(DuneArt.moonLargeFull, isDay: isDay),
            ),
          ),
        if (scene.medal != null)
          Positioned(
            key: const ValueKey('story-scene-medal'),
            right: 16,
            bottom: 56,
            width: 96,
            height: 96,
            child: Opacity(
              opacity: 0.55,
              child: Image.asset(
                DuneArt.medal(scene.medal!),
                fit: BoxFit.contain,
                excludeFromSemantics: true,
                cacheWidth: 288,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
        if (scene.water != null)
          Positioned(
            key: const ValueKey('story-scene-water'),
            right: 16,
            bottom: 56,
            width: 96,
            height: 96,
            child: Opacity(
              opacity: 0.6,
              child: Image.asset(
                DuneArt.vessel(scene.water!),
                fit: BoxFit.contain,
                excludeFromSemantics: true,
                cacheWidth: 288,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
      ],
    );
  }
}
