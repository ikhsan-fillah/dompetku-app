import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../theme/dune/dune_tokens.dart';

/// Kilap kaca kartu saldo: pita miring yang menyapu kartu dari kiri ke kanan
/// (4,2 dtk), diam 2,8 dtk, lalu menyapu lagi. Ditaruh di bawah teks, di dalam
/// klip kartu.
///
/// Hemat baterai: hanya sekitar 30 detik sejak muncul atau layar disentuh.
/// Berhenti bila tergulir pergi, tab lain dibuka, app di latar belakang, atau
/// "kurangi gerak" aktif. Di sela sapuan hanya ada pewaktu, tanpa bingkai.
class DuneSheen extends StatefulWidget {
  const DuneSheen({super.key});

  /// Empat sapuan berjeda 7 dtk mengisi 30 detik.
  static const int sweeps = 4;
  static const Duration sweep = Duration(milliseconds: 4200);
  static const Duration rest = Duration(milliseconds: 2800);
  static const Duration first = Duration(milliseconds: 700);

  @override
  State<DuneSheen> createState() => _DuneSheenState();
}

class _DuneSheenState extends State<DuneSheen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _run = AnimationController(
    vsync: this,
    duration: DuneSheen.sweep,
  );
  Timer? _timer;
  int _left = 0;
  bool _still = false;
  bool _tickers = true;
  bool _front = true;
  bool _allowed = false;
  ScrollPosition? _scroll;

  @override
  void initState() {
    super.initState();
    final state = WidgetsBinding.instance.lifecycleState;
    _front = state == null || state == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    _tickers = TickerMode.valuesOf(context).enabled;
    final scroll = Scrollable.maybeOf(context)?.position;
    if (scroll != _scroll) {
      _scroll?.removeListener(_onScroll);
      _scroll = scroll?..addListener(_onScroll);
    }
    _update();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _front = state == AppLifecycleState.resumed;
    _update();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _scroll?.removeListener(_onScroll);
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    WidgetsBinding.instance.removeObserver(this);
    _run.dispose();
    super.dispose();
  }

  void _update() {
    final allowed = !_still && _tickers && _front;
    if (allowed == _allowed) return;
    _allowed = allowed;
    if (allowed) {
      _wake();
    } else {
      _stop();
    }
  }

  void _onPointer(PointerEvent event) {
    if (event is PointerDownEvent && _allowed) _wake();
  }

  void _onScroll() {
    if (!_allowed) return;
    if (!_visible()) {
      _stop();
    } else if (_left > 0) {
      _schedule(DuneSheen.first);
    }
  }

  void _wake() {
    _left = DuneSheen.sweeps;
    _schedule(DuneSheen.first);
  }

  void _schedule(Duration delay) {
    if (_run.isAnimating || (_timer?.isActive ?? false)) return;
    _timer = Timer(delay, _sweepOnce);
  }

  void _sweepOnce() {
    if (!mounted || !_allowed || _left <= 0 || !_visible()) return;
    _left--;
    // `then` tidak dipanggil bila sapuan dihentikan.
    _run.forward(from: 0).then((_) {
      if (mounted && _allowed && _left > 0) _schedule(DuneSheen.rest);
    });
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    _run
      ..stop()
      ..value = 0;
  }

  bool _visible() {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.attached || !box.hasSize) return false;
    final top = box.localToGlobal(Offset.zero).dy;
    final screen = MediaQuery.sizeOf(context).height;
    return top < screen && top + box.size.height > 0;
  }

  @override
  Widget build(BuildContext context) {
    // Lapisan sendiri: hanya pita yang digambar ulang, isi kartu tidak.
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: DuneSheenPainter(
            progress: _run,
            isDay: DuneTokens.of(context).isDay,
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

/// Pita selebar 28% kartu, miring 18 derajat, setinggi 160%.
class DuneSheenPainter extends CustomPainter {
  DuneSheenPainter({required this.progress, required this.isDay})
    : super(repaint: progress);

  final Animation<double> progress;
  final bool isDay;

  @override
  void paint(Canvas canvas, Size size) {
    final v = progress.value;
    if (v <= 0 || v >= 1) return;
    const tilt = 18 * math.pi / 180;
    final band = Rect.fromCenter(
      center: Offset.zero,
      width: size.width * 0.28,
      height: size.height * 1.6,
    );
    // Setengah lebar pita yang sudah miring: mulai dan selesai di luar kartu.
    final reach =
        (band.width * math.cos(tilt) + band.height * math.sin(tilt)) / 2;
    final t = Curves.easeInOut.transform(v);
    final light = isDay ? const Color(0x73FFFFFF) : const Color(0x29FFF0DC);
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..translate(-reach + (size.width + 2 * reach) * t, size.height / 2)
      ..rotate(tilt)
      ..drawRect(
        band,
        Paint()
          ..shader = LinearGradient(
            colors: [
              light.withValues(alpha: 0),
              light,
              light.withValues(alpha: 0),
            ],
          ).createShader(band),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(DuneSheenPainter old) =>
      old.isDay != isDay || old.progress != progress;
}
