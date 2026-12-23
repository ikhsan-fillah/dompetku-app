import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../theme/dune/dune_assets.dart';
import '../../theme/dune/dune_icons.dart';
import '../../theme/dune/dune_theme.dart';
import '../../theme/dune/dune_tokens.dart';

/// Rangka halaman daftar: gurun buram, tombol kembali, judul, lalu isi.
class DunePage extends StatelessWidget {
  const DunePage({
    super.key,
    required this.title,
    required this.child,
    this.action,
    this.art = DuneArt.desertBlur,
  });

  final String title;
  final Widget child;
  final Widget? action;
  final DuneArt art;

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
            child: DuneBackdrop(art: art),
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

/// Latar tenang untuk halaman daftar: gurun yang sudah diburamkan sejak
/// berkasnya dibuat, jadi tidak ada blur saat app berjalan.
class DuneBackdrop extends StatelessWidget {
  const DuneBackdrop({super.key, this.art = DuneArt.desertBlur});

  final DuneArt art;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final tint = tokens.isDay ? tokens.background : const Color(0xFF180B05);
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRect(
            child: Transform.scale(
              scale: 4 / 3,
              alignment: const Alignment(0, 0.77),
              child: DuneImage(art, isDay: tokens.isDay),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, 0.34, 0.66, 1],
                colors: [
                  tint.withValues(alpha: 0.6),
                  tint.withValues(alpha: 0.56),
                  tint.withValues(alpha: 0.74),
                  tokens.background,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
