import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:get/get.dart';

import '../../motion/dune_spring.dart';
import '../../utils/haptics.dart';

/// Kurva dari pegas: nilainya mengikuti SpringSimulation dari 0 ke 1.
class DuneSpringCurve extends Curve {
  const DuneSpringCurve(this.spring, {this.seconds = 0.7});

  final SpringDescription spring;
  final double seconds;

  @override
  double transformInternal(double t) {
    if (t >= 1) return 1;
    return SpringSimulation(spring, 0, 1, 0).x(t * seconds);
  }
}

/// Kotak asal untuk perpindahan "mekar" (W10): halaman berikutnya tumbuh dari
/// kotak yang diketuk dan menyusut kembali ke sana saat ditutup. Tandai kotak
/// dengan [mark] tepat sebelum `Get.toNamed`; `DuneDepthTransition` mengambilnya
/// sekali untuk rute yang baru dibuka. Tanpa tanda, perpindahan kedalaman biasa
/// yang dipakai.
class DuneBloomOrigin {
  DuneBloomOrigin._();

  /// Tanda yang lebih tua dari ini dianggap basi (rute ditolak penjaga, dsb.).
  static const staleAfter = Duration(milliseconds: 800);

  static Rect? _pending;
  static DateTime? _markedAt;
  static final Expando<Rect> _claimed = Expando<Rect>('dune-bloom');

  /// Catat kotak [context] sebagai asal halaman yang akan dibuka, lalu beri
  /// getar ringan. Mengembalikan false bila kotaknya belum punya ukuran.
  static bool mark(
    BuildContext context, {
    DateTime? now,
    Duration duration = const Duration(milliseconds: 520),
  }) {
    final box = context.findRenderObject();
    AppHaptics.lift();
    if (box is! RenderBox || !box.hasSize || !box.attached) {
      _pending = null;
      return false;
    }
    _pending = box.localToGlobal(Offset.zero) & box.size;
    _markedAt = now ?? DateTime.now();
    // Mekar sedikit lebih lambat dari perpindahan biasa. Get membaca durasi
    // saat rute dibuat (sekarang juga), jadi dipulihkan setelah bingkai ini.
    if (Get.isRegistered<GetMaterialController>()) {
      final previous = Get.defaultTransitionDuration;
      Get.config(defaultDurationTransition: duration);
      WidgetsBinding.instance
        ..addPostFrameCallback(
          (_) => Get.config(defaultDurationTransition: previous),
        )
        ..scheduleFrame();
    }
    return true;
  }

  /// Asal untuk [route]: tanda yang menunggu diambil sekali, lalu diingat
  /// sampai rute ditutup supaya gerak mundurnya kembali ke kotak yang sama.
  static Rect? claim(Route<dynamic>? route, {DateTime? now}) {
    if (route == null) return null;
    final known = _claimed[route];
    if (known != null) return known;
    final rect = _pending;
    final at = _markedAt;
    if (rect == null || at == null) return null;
    _pending = null;
    _markedAt = null;
    if ((now ?? DateTime.now()).difference(at) > staleAfter) return null;
    _claimed[route] = rect;
    return rect;
  }

  /// Hapus tanda yang menunggu (untuk tes).
  static void reset() {
    _pending = null;
    _markedAt = null;
  }

  /// Gambar perpindahan mekar: kotak [from] membesar sampai memenuhi layar
  /// dengan sudut membulat, halaman tersingkap di dalamnya.
  static Widget build(
    BuildContext context,
    Animation<double> animation,
    Rect from,
    Widget child,
  ) {
    final screen = MediaQuery.sizeOf(context);
    final curved = CurvedAnimation(
      parent: animation,
      curve: const DuneSpringCurve(DuneSprings.lentur, seconds: 0.6),
      reverseCurve: Curves.easeInCubic,
    );
    final startRadius = math.min(from.width, from.height) / 2;
    return AnimatedBuilder(
      animation: curved,
      builder: (context, _) {
        final t = curved.value.clamp(0.0, 1.0);
        final rect = Rect.lerp(from, Offset.zero & screen, t)!;
        return Stack(
          children: [
            Positioned.fromRect(
              rect: rect,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(startRadius * (1 - t)),
                child: OverflowBox(
                  minWidth: screen.width,
                  maxWidth: screen.width,
                  minHeight: screen.height,
                  maxHeight: screen.height,
                  child: Opacity(opacity: math.min(1.0, t * 2.4), child: child),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
