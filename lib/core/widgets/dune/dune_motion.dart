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

/// Perpindahan halaman Dune: halaman lama mundur dan memudar, halaman baru
/// maju dari dekat. Pasang di GetPage yang sudah punya versi Dune; di Tally
/// klasik perpindahannya tetap seperti sekarang.
class DuneDepthTransition extends CustomTransition {
  static const duration = AppearanceService.duneTransition;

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
    // drive() dipakai karena fungsi ini dipanggil ulang di setiap bingkai.
    final enter = animation.drive(
      CurveTween(curve: const Interval(0.3, 1, curve: Curves.easeOutCubic)),
    );
    final leave = secondaryAnimation.drive(
      CurveTween(curve: const Interval(0, 0.62, curve: Curves.easeIn)),
    );
    return FadeTransition(
      opacity: ReverseAnimation(leave),
      child: ScaleTransition(
        scale: Tween<double>(begin: 1, end: 0.94).animate(leave),
        child: FadeTransition(
          opacity: enter,
          child: ScaleTransition(
            scale: Tween<double>(begin: 1.05, end: 1).animate(enter),
            child: child,
          ),
        ),
      ),
    );
  }
}
