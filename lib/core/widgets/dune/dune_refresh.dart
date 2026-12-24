import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../features/calendar/widgets/moon_disc.dart';
import '../../theme/dune/dune_tokens.dart';
import '../../utils/haptics.dart';

/// Tarik untuk memuat ulang, versi Dune (W18): sabit bulan di malam hari dan
/// matahari di siang hari menggantikan lingkaran putar bawaan. Makin jauh
/// ditarik, makin penuh bulannya (sabit menjadi purnama). Setelah ambang
/// terlewati dan jari dilepas, [onRefresh] dijalankan sementara bulannya
/// berputar mengisi dan mengosongkan diri.
///
/// Daftar di dalamnya harus memakai [DuneRefresh.physics] supaya tarikan di
/// atas daftar terbaca di semua platform.
class DuneRefresh extends StatefulWidget {
  const DuneRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
    this.top = 0,
    this.threshold = 42,
  });

  final Future<void> Function() onRefresh;
  final Widget child;

  /// Jarak tanda dari tepi atas area, supaya jatuh di bawah judul halaman.
  final double top;

  /// Panjang gulir berlebih (piksel logis) agar pemuatan ulang terpicu. Fisika
  /// memantul meredam jari sekitar separuh, jadi 42 piksel gulir sama dengan
  /// jari yang menarik sekitar 92 piksel (acuan W18); tarikan 60 piksel tidak
  /// memuat, tarikan 100 piksel memuat sekali.
  final double threshold;

  /// Fisika gulir yang memantul di tepi atas dan tetap bisa ditarik saat isi
  /// pendek.
  static const physics = BouncingScrollPhysics(
    parent: AlwaysScrollableScrollPhysics(),
  );

  @override
  State<DuneRefresh> createState() => _DuneRefreshState();
}

class _DuneRefreshState extends State<DuneRefresh>
    with SingleTickerProviderStateMixin {
  final _pull = ValueNotifier<double>(0);
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );
  bool _refreshing = false;
  bool _armed = false;

  @override
  void dispose() {
    _pull.dispose();
    _spin.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || _refreshing) return false;
    final pixels = n.metrics.pixels;
    if (n is ScrollUpdateNotification || n is OverscrollNotification) {
      final v = (-pixels / widget.threshold).clamp(0.0, 1.4);
      _pull.value = pixels < 0 ? v : 0;
      // Hanya jari yang menentukan: saat daftar memantul kembali setelah jari
      // dilepas, tarikan yang sudah tercapai tidak boleh hilang.
      final finger = n is ScrollUpdateNotification
          ? n.dragDetails != null
          : (n as OverscrollNotification).dragDetails != null;
      if (finger) {
        final reached = v >= 1;
        if (reached && !_armed) {
          AppHaptics.press();
        }
        _armed = reached;
      }
    } else if (n is ScrollEndNotification) {
      if (_armed && !_refreshing) {
        _run();
      } else {
        _pull.value = 0;
        _armed = false;
      }
    }
    return false;
  }

  Future<void> _run() async {
    _refreshing = true;
    _armed = false;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!reduce) _spin.repeat();
    setState(() {});
    try {
      await widget.onRefresh();
    } finally {
      if (mounted) {
        _spin.stop();
        _refreshing = false;
        _pull.value = 0;
        AppHaptics.success();
        setState(() {});
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Stack(
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: widget.child,
        ),
        Positioned(
          left: 0,
          right: 0,
          top: widget.top,
          height: widget.threshold,
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: Listenable.merge([_pull, _spin]),
              builder: (context, _) {
                final pull = _refreshing ? 1.0 : _pull.value.clamp(0.0, 1.0);
                if (pull <= 0.02) return const SizedBox.shrink();
                // Saat memuat, fase bergulir dari sabit ke purnama berulang.
                final fill = _refreshing
                    ? (math.sin(_spin.value * 2 * math.pi - math.pi / 2) + 1) /
                          2
                    : pull;
                final size = 22.0 + 10 * pull;
                return Opacity(
                  opacity: pull,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: EdgeInsets.only(top: 14 * pull),
                      child: tokens.isDay
                          ? _Sun(size: size, pull: fill, color: tokens.accent)
                          : MoonDisc(
                              fill: fill,
                              lit: tokens.text,
                              rim: tokens.textSoft,
                              size: size,
                            ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _Sun extends StatelessWidget {
  const _Sun({required this.size, required this.pull, required this.color});

  final double size;
  final double pull;
  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _SunPainter(pull, color),
    ),
  );
}

/// Matahari: cakram yang makin besar dan makin banyak sinarnya.
class _SunPainter extends CustomPainter {
  const _SunPainter(this.pull, this.color);

  final double pull;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final core = r * (0.35 + 0.25 * pull);
    canvas.drawCircle(c, core, Paint()..color = color);
    final ray = Paint()
      ..color = color.withValues(alpha: 0.9)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    const rays = 8;
    final shown = (rays * pull).ceil();
    for (var i = 0; i < shown; i++) {
      final a = i * 2 * math.pi / rays;
      canvas.drawLine(
        c + Offset(math.cos(a), math.sin(a)) * (core + r * 0.14),
        c + Offset(math.cos(a), math.sin(a)) * (r * 0.95),
        ray,
      );
    }
  }

  @override
  bool shouldRepaint(_SunPainter old) =>
      old.pull != pull || old.color != color;
}
