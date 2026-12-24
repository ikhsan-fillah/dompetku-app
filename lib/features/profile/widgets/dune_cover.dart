import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/dune/dune_assets.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../services/profile_cover_service.dart';

/// Tinggi dibagi lebar bidang sampul di Profil.
const duneCoverRatio = 360 / 390;

/// Satu sampul, memenuhi bidang yang diberikan sesuai posisi pilihan pengguna.
class DuneCover extends StatelessWidget {
  const DuneCover({super.key, required this.cover, this.fade = true});

  final ProfileCover cover;

  /// Bagian bawah melebur ke warna halaman.
  final bool fade;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final service = Get.find<ProfileCoverService>();
    return LayoutBuilder(
      builder: (context, box) => Obx(() {
        final frame = service.frameOf(cover);
        final photo = service.photo.value;
        final alignment = Alignment(frame.x, frame.y);
        final art = cover.art;
        final Widget image;
        if (art != null) {
          image = DuneImage(art, isDay: tokens.isDay, alignment: alignment);
        } else if (photo != null) {
          image = Image.file(
            photo.file,
            fit: BoxFit.cover,
            alignment: alignment,
            // Ukuran dekode tetap (zoom terbesar) supaya menggeser atau
            // memperbesar sampul tidak memicu dekode ulang foto.
            cacheWidth:
                (box.maxWidth *
                        CoverFrame.maxZoom *
                        MediaQuery.devicePixelRatioOf(context))
                    .ceil()
                    .clamp(1, 1600),
            excludeFromSemantics: true,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) =>
                DuneImage(DuneArt.desert, isDay: tokens.isDay),
          );
        } else {
          image = const SizedBox.expand();
        }
        return ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              OverflowBox(
                minWidth: box.maxWidth * frame.zoom,
                maxWidth: box.maxWidth * frame.zoom,
                minHeight: box.maxHeight * frame.zoom,
                maxHeight: box.maxHeight * frame.zoom,
                alignment: alignment,
                child: image,
              ),
              if (fade && cover.isAdjustable)
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.5, 0.78, 0.98],
                      colors: [
                        tokens.background.withValues(alpha: 0),
                        tokens.background.withValues(alpha: 0.7),
                        tokens.background,
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }
}

/// Sampul Profil yang digeser menyamping, dengan penanda urutan.
class DuneCoverCarousel extends StatefulWidget {
  const DuneCoverCarousel({super.key});

  @override
  State<DuneCoverCarousel> createState() => _DuneCoverCarouselState();
}

class _DuneCoverCarouselState extends State<DuneCoverCarousel> {
  final _pages = PageController();
  var _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final service = Get.find<ProfileCoverService>();
    return AspectRatio(
      aspectRatio: 1 / duneCoverRatio,
      child: Obx(() {
        final covers = service.order.toList();
        final page = _page.clamp(0, covers.length - 1);
        return Stack(
          children: [
            Semantics(
              label: 'Sampul profil @page dari @count'.trParams({
                'page': '${page + 1}',
                'count': '${covers.length}',
              }),
              child: PageView.builder(
                controller: _pages,
                itemCount: covers.length,
                onPageChanged: (value) => setState(() => _page = value),
                itemBuilder: (context, i) => DuneCover(cover: covers[i]),
              ),
            ),
            if (covers.length > 1)
              Positioned(
                right: 20,
                bottom: 14,
                child: DuneCoverDots(count: covers.length, index: page),
              ),
          ],
        );
      }),
    );
  }
}

/// Penanda urutan sampul: yang aktif memanjang.
class DuneCoverDots extends StatelessWidget {
  const DuneCoverDots({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Row(
      spacing: 6,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: i == index ? 20 : 6,
            height: 6,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(3),
              color: i == index
                  ? tokens.accent
                  : tokens.text.withValues(alpha: 0.34),
            ),
          ),
      ],
    );
  }
}
