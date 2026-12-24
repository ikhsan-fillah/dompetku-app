import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../theme/dune/dune_assets.dart';
import '../../theme/dune/dune_icons.dart';
import '../../theme/dune/dune_theme.dart';
import '../../theme/dune/dune_tokens.dart';
import 'dune_scene.dart';

/// Rangka halaman daftar: gurun buram, tombol kembali, judul, lalu isi.
class DunePage extends StatelessWidget {
  const DunePage({
    super.key,
    required this.title,
    required this.child,
    this.action,
    this.scene,
  });

  final String title;
  final Widget child;
  final Widget? action;
  final DuneScene? scene;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Ukuran penuh layar, bukan ukuran badan Scaffold: saat keyboard
          // terbuka latar tetap diam dan hanya isi yang naik.
          Positioned(
            top: 0,
            left: 0,
            width: MediaQuery.sizeOf(context).width,
            height: MediaQuery.sizeOf(context).height,
            child: DuneBackdrop(scene: scene),
          ),
          SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 16, 4),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Kembali'.tr,
                        onPressed: Get.back,
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        icon: Icon(
                          DuneIcons.kembali,
                          size: 22,
                          color: DuneTokens.of(context).text,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: DuneText.title(context),
                        ),
                      ),
                      ?action,
                    ],
                  ),
                ),
                Expanded(child: child),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Latar halaman Dune: [scene] menentukan gambar, letaknya, dan bayangan
/// ke warna latar. Tanpa [scene] dipakai gurun buram halaman daftar. Berkas
/// gambar sudah diburamkan sejak dibuat, jadi tidak ada blur saat berjalan.
class DuneBackdrop extends StatelessWidget {
  const DuneBackdrop({super.key, this.art = DuneArt.desertBlur, this.scene});

  final DuneArt art;
  final DuneScene? scene;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final scene = this.scene ?? DuneScene.latar(art: art);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final k = screenWidth / 390;
    final tint = tokens.isDay
        ? tokens.background
        : Color.fromARGB(
            255,
            scene.tintRgb[0],
            scene.tintRgb[1],
            scene.tintRgb[2],
          );
    final last = scene.stops.length - 1;
    final colors = <Color>[];
    final stops = <double>[];
    for (var i = 0; i <= last; i++) {
      final alpha = scene.alphas[i];
      colors.add(
        alpha >= 1
            ? tokens.background
            : tint.withValues(alpha: tokens.isDay ? alpha * 0.8 : alpha),
      );
      stops.add(scene.stops[i]);
    }
    if (stops.last < 1) {
      colors.add(tokens.background);
      stops.add(1);
    }
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: tokens.background),
          Positioned(
            left: scene.dx * k,
            top: scene.dy * k,
            width: scene.width * k,
            child: DuneImage(scene.art, isDay: tokens.isDay),
          ),
          DecoratedBox(
            key: const ValueKey('dune-scrim'),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: stops,
                colors: colors,
              ),
            ),
          ),
          for (final sprite in scene.sprites)
            Positioned(
              left: sprite.dx * k,
              top: sprite.dy * k,
              width: sprite.size * k,
              height: sprite.size * k,
              // Siang: bayang samar di tepi gambar bulan jadi kotak terang di
              // atas pasir, jadi dipotong bulat.
              child: _tinted(
                tokens.isDay ? sprite.tintDay : sprite.tintNight,
                tokens.isDay
                    ? ClipPath(
                        clipper: const _InsetOval(0.035),
                        child: DuneImage(sprite.art, isDay: true),
                      )
                    : DuneImage(sprite.art, isDay: false),
              ),
            ),
        ],
      ),
    );
  }
}

Widget _tinted(Color? tint, Widget child) => tint == null
    ? child
    : ColorFiltered(
        colorFilter: ColorFilter.mode(tint, BlendMode.modulate),
        child: child,
      );

/// Lingkaran yang dikecilkan sedikit: membuang bayang samar di tepi gambar
/// bulan supaya tidak jadi cincin terang di atas pasir Siang.
class _InsetOval extends CustomClipper<Path> {
  const _InsetOval(this.inset);

  final double inset;

  @override
  Path getClip(Size size) => Path()
    ..addOval(
      (Offset.zero & size).deflate(size.shortestSide * inset),
    );

  @override
  bool shouldReclip(_InsetOval old) => old.inset != inset;
}
