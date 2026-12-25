import 'package:flutter/widgets.dart';

/// Gambar tema Dune. Yang punya versi Siang dipilih lewat [resolve].
enum DuneArt {
  desert('gurun-senja', day: 'gurun-siang'),
  desertBlur('gurun-senja-buram', day: 'gurun-siang-buram'),
  // Gurun terang di kedua tema: Berulang dan sebagian kartu Rekap.
  desertDay('gurun-siang'),
  desertNight('gurun-malam', day: 'gurun-siang'),
  desertNightBlur('gurun-malam-buram', day: 'gurun-siang-buram'),
  moonrise('kunci', day: 'kunci-siang'),
  hall('sampul-aula', day: 'sampul-aula-siang'),
  moonLarge('moon-krelln'),
  moonLargeFull('moon-krelln-full'),
  moonSmall('moon-muaddib'),
  sandTexture('tekstur-pasir'),
  // Satu gambar di Malam dan Siang (kartu Rekap yang selalu gelap).
  duskFixed('gurun-senja'),
  hallFixed('sampul-aula'),
  nightFixed('gurun-malam'),
  stoneTexture('tekstur-batu'),

  // Dari poster film: tidak ikut di repo publik, lihat assets/dune/pribadi.
  wormPoster('cacing-poster', private: true),
  wormGiant('cacing-raksasa', private: true),
  wormRed('cacing-merah', private: true),
  coverGold('latar-emas2', day: 'latar-emas2-siang', private: true),
  coverFaces('latar-wajah', day: 'latar-wajah-siang', private: true);

  const DuneArt(this._night, {String? day, this.private = false}) : _day = day;

  final String _night;
  final String? _day;
  final bool private;

  static const _root = 'assets/dune';

  String resolve({required bool isDay}) {
    final name = isDay ? _day ?? _night : _night;
    return private ? '$_root/pribadi/$name.webp' : '$_root/$name.webp';
  }

  /// Bingkai jam pasir; [remaining] adalah porsi anggaran yang tersisa (0-1).
  static String hourglass(double remaining) => _frame('jam', remaining);

  /// Bingkai bejana air; [filled] adalah porsi tabungan yang terisi (0-1).
  static String vessel(double filled) => _frame('air', filled);

  static String medal(String id) => '$_root/medali-$id.webp';

  // 21 bingkai, satu tiap 5 persen.
  static String _frame(String prefix, double value) {
    final step = (value.clamp(0.0, 1.0) * 20).round() * 5;
    return '$_root/$prefix-${step.toString().padLeft(3, '0')}.webp';
  }
}

/// Gambar hias tema Dune: didekode selebar slotnya, tidak dibacakan pembaca
/// layar, dan diganti gurun bila berkas pribadinya tidak ada.
class DuneImage extends StatelessWidget {
  const DuneImage(
    this.art, {
    super.key,
    required this.isDay,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
  });

  final DuneArt art;
  final bool isDay;
  final BoxFit fit;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final ratio = MediaQuery.devicePixelRatioOf(context);
        final width = constraints.hasBoundedWidth
            ? (constraints.maxWidth * ratio).ceil()
            : null;
        Widget image(DuneArt art, ImageErrorWidgetBuilder? onError) =>
            Image.asset(
              art.resolve(isDay: isDay),
              fit: fit,
              alignment: alignment,
              width: constraints.hasBoundedWidth ? constraints.maxWidth : null,
              height: constraints.hasBoundedHeight
                  ? constraints.maxHeight
                  : null,
              cacheWidth: width,
              excludeFromSemantics: true,
              gaplessPlayback: true,
              errorBuilder: onError,
            );
        return image(
          art,
          art.private ? (_, _, _) => image(DuneArt.desert, null) : null,
        );
      },
    );
  }
}
