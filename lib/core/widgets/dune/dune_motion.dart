import '../../theme/dune/dune_route_theme.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../services/appearance_service.dart';
import 'dune_bloom_origin.dart';

/// Kamera yang bergerak sangat pelan pada gambar besar, misalnya cacing di
/// Splash dan Beranda. Diam bila HP meminta gerak dikurangi.
class DuneDrift extends StatefulWidget {
  const DuneDrift({
    super.key,
    required this.child,
    this.scale = 1.06,
    this.alignment = Alignment.center,
    this.duration = const Duration(seconds: 16),
    this.loop = true,
  });

  final Widget child;
  final double scale;
  final Alignment alignment;
  final Duration duration;

  /// False: maju sekali lalu diam. Dipakai di layar yang lama terbuka dan
  /// punya kaca buram di atas gambarnya, supaya tidak digambar ulang terus.
  final bool loop;

  @override
  State<DuneDrift> createState() => _DuneDriftState();
}

class _DuneDriftState extends State<DuneDrift>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final Animation<double> _scale = Tween<double>(
    begin: 1,
    end: widget.scale,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _controller
        ..stop()
        ..value = 0;
    } else if (!widget.loop) {
      _controller.forward();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: ScaleTransition(
      scale: _scale,
      alignment: widget.alignment,
      child: widget.child,
    ),
  );
}

/// Perpindahan halaman Dune: halaman baru maju dari dekat dan sudah terlihat
/// sejak bingkai pertama, halaman lama tetap pekat, mundur sedikit, dan
/// meredup. Saat kembali halaman atas memudar lebih cepat dan halaman di
/// bawahnya pekat sejak awal. Pasang di GetPage yang sudah punya versi Dune
/// (atau lewat [duneRoute]); di Tally klasik perpindahannya tetap seperti
/// sekarang.
class DuneDepthTransition extends CustomTransition {
  static const duration = AppearanceService.duneTransition;

  /// Lama gerak keluar. Rutenya sendiri memakai [duration] untuk dua arah,
  /// jadi gerak keluar diselesaikan di awal rentang itu.
  static const exitDuration = Duration(milliseconds: 240);

  /// Bagian rentang keluar yang benar-benar dipakai untuk bergerak.
  static final _exitShare =
      exitDuration.inMilliseconds / duration.inMilliseconds;

  /// Halaman baru sudah pekat penuh di bagian rentang ini.
  static const _fadeEnd = 0.35;

  /// Seberapa gelap halaman lama di belakang halaman baru.
  static const _dim = 0.3;

  @override
  Widget buildTransition(
    BuildContext context,
    Curve? curve,
    Alignment? alignment,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final isDune =
        Get.isRegistered<AppearanceService>() &&
        Get.find<AppearanceService>().current.isDune;
    if (!isDune) {
      return Theme.of(context).pageTransitionsTheme.buildTransitions<void>(
        ModalRoute.of(context)! as PageRoute<void>,
        context,
        animation,
        secondaryAnimation,
        child,
      );
    }
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return FadeTransition(opacity: animation, child: child);
    }
    // Dibuka dari kotak yang diketuk (W10 `mekar`): tumbuh dari kotak itu dan
    // kembali ke sana. Tanpa kotak asal, perpindahan kedalaman di bawah.
    final from = DuneBloomOrigin.claim(ModalRoute.of(context));
    if (from != null) {
      return DuneBloomOrigin.build(context, animation, from, child);
    }
    // Susunan widgetnya selalu sama supaya keadaan halaman tidak hilang.
    return AnimatedBuilder(
      animation: Listenable.merge([animation, secondaryAnimation]),
      child: child,
      builder: (context, child) {
        var opacity = 1.0;
        var scale = 1.0;
        final v = animation.value;
        if (animation.status == AnimationStatus.reverse) {
          final out = Curves.easeIn.transform(
            ((1 - v) / _exitShare).clamp(0.0, 1.0),
          );
          opacity = 1 - out;
          scale = 1 + 0.03 * out;
        } else if (v < 1) {
          opacity = Curves.easeOutCubic.transform(
            (v / _fadeEnd).clamp(0.0, 1.0),
          );
          scale = 1.04 - 0.04 * Curves.easeOutCubic.transform(v);
        }
        // Halaman ini tertutup (atau sedang dibuka lagi) oleh halaman lain.
        final w = secondaryAnimation.value;
        final covered = secondaryAnimation.status == AnimationStatus.reverse
            ? Curves.easeOut.transform(
                ((w - (1 - _exitShare)) / _exitShare).clamp(0.0, 1.0),
              )
            : Curves.easeOutCubic.transform(w.clamp(0.0, 1.0));
        return Transform.scale(
          scale: 1 - 0.04 * covered,
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              Opacity(
                opacity: opacity,
                child: Transform.scale(scale: scale, child: child),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: ColoredBox(
                    color: Color.fromRGBO(0, 0, 0, _dim * covered),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Rute untuk halaman yang tidak terdaftar di `AppPages`, memakai perpindahan
/// yang sama dengan halaman bernama. Jenisnya `GetPageRoute` supaya halaman di
/// bawahnya ikut bergerak mundur.
GetPageRoute<T> duneRoute<T>(Widget Function() page, {String? name}) =>
    GetPageRoute<T>(
      page: () => DuneRouteTheme(child: page()),
      routeName: name,
      settings: RouteSettings(name: name),
      customTransition: DuneDepthTransition(),
      transitionDuration: Get.defaultTransitionDuration,
    );
