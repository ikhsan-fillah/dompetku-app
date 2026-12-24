import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';

import '../../motion/dune_spring.dart';
import 'dune_frames.dart';

/// Jam pasir Anggaran: 196 × 334 menurut prototipe. Pasir turun sesuai sisa
/// (lihat [DuneFrames]) dan jamnya bisa dimiringkan sampai ±[maxTilt] derajat
/// dengan jari; saat dilepas ia kembali tegak dengan pegas pantul.
class DuneHourglass extends StatefulWidget {
  const DuneHourglass({
    super.key,
    required this.value,
    required this.semanticLabel,
    this.width = 196,
  });

  /// Porsi anggaran yang tersisa, 0 sampai 1.
  final double value;
  final String semanticLabel;
  final double width;

  /// Sudut miring terjauh, dalam derajat.
  static const maxTilt = 44.0;

  /// Sudut miring jam pasir yang sedang tampil (derajat, positif ke kanan).
  /// [DuneSandMound] membacanya supaya gundukan pasir di kakinya ikut longsor
  /// tanpa halaman harus menyambungkan keduanya.
  static final ValueNotifier<double> tilt = ValueNotifier<double>(0);

  @override
  State<DuneHourglass> createState() => _DuneHourglassState();
}

class _DuneHourglassState extends State<DuneHourglass>
    with SingleTickerProviderStateMixin {
  /// Sudut miring saat ini dalam derajat.
  late final AnimationController _tilt = AnimationController.unbounded(
    vsync: this,
  );

  /// Jari bergeser sejauh ini (piksel) untuk memiringkan satu derajat.
  static const _pixelsPerDegree = 3.0;

  @override
  void initState() {
    super.initState();
    _tilt.addListener(_publish);
  }

  void _publish() {
    final binding = SchedulerBinding.instance;
    void set() => DuneHourglass.tilt.value = _tilt.value;
    // Pembaruan bisa datang saat membangun; tunda supaya pendengar aman.
    if (binding.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      binding.addPostFrameCallback((_) => set());
    } else {
      set();
    }
  }

  @override
  void dispose() {
    _tilt.removeListener(_publish);
    _tilt.dispose();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => DuneHourglass.tilt.value = 0,
    );
    super.dispose();
  }

  void _update(DragUpdateDetails details) {
    final next = _tilt.value + details.delta.dx / _pixelsPerDegree;
    // Melewati batas terasa berat: hanya sepertiga dari gerak jari yang ikut.
    final over = next.abs() - DuneHourglass.maxTilt;
    _tilt.value = over > 0
        ? next.sign * (DuneHourglass.maxTilt + over / 3)
        : next;
  }

  void _release(DragEndDetails details) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _tilt.value = 0;
      return;
    }
    _tilt.animateWith(
      SpringSimulation(
        DuneSprings.pantul,
        _tilt.value,
        0,
        details.velocity.pixelsPerSecond.dx / _pixelsPerDegree,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (_) => _tilt.stop(),
      onHorizontalDragUpdate: _update,
      onHorizontalDragEnd: _release,
      onHorizontalDragCancel: () => _release(DragEndDetails()),
      child: AnimatedBuilder(
        animation: _tilt,
        builder: (context, child) =>
            Transform.rotate(angle: _tilt.value * math.pi / 180, child: child),
        child: DuneFrames.hourglass(
          key: const ValueKey('hourglass-frames'),
          value: widget.value,
          width: widget.width,
          semanticLabel: widget.semanticLabel,
          haptic: true,
        ),
      ),
    );
  }
}

/// Gundukan pasir di kaki jam pasir: punggungnya naik ke puncak tepat di tengah
/// jam, lalu turun ke tepi kanan, dengan ekor tipis ke kiri yang memudar. Isinya
/// bintik pasir yang tetap (bukan acak setiap gambar).
///
/// Saat jam pasir dimiringkan melewati [reposeAngle], pasir longsor ke sisi
/// bawah: gundukan dihitung sebagai [columns] kolom tinggi pasir yang
/// meluruhkan lerengnya sampai sepadan dengan sudut tumpuk, lalu kembali ke
/// bentuk semula pelan-pelan setelah jamnya tegak lagi. Gerak dimatikan:
/// gundukan diam.
class DuneSandMound extends StatefulWidget {
  const DuneSandMound({
    super.key,
    required this.day,
    this.peakFromRight = 98,
    this.tilt,
  });

  final bool day;

  /// Jarak puncak dari tepi kanan; samakan dengan separuh lebar jam pasir.
  final double peakFromRight;

  /// Sudut miring (derajat); bawaannya mengikuti [DuneHourglass.tilt].
  final ValueListenable<double>? tilt;

  /// Tinggi gambar gundukan.
  static const height = 112.0;

  /// Jumlah kolom tinggi pasir.
  static const columns = 130;

  /// Sudut tumpuk pasir, dalam derajat.
  static const reposeAngle = 21.0;

  @override
  State<DuneSandMound> createState() => _DuneSandMoundState();
}

class _DuneSandMoundState extends State<DuneSandMound>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_step);
  List<double>? _base;
  List<double>? _heights;
  List<double>? _limits;
  double _width = 0;
  double _peak = -1;
  bool _sliding = false;
  final _repaint = ValueNotifier<int>(0);

  ValueListenable<double> get _tilt => widget.tilt ?? DuneHourglass.tilt;

  @override
  void initState() {
    super.initState();
    _tilt.addListener(_wake);
  }

  @override
  void didUpdateWidget(DuneSandMound old) {
    super.didUpdateWidget(old);
    if ((old.tilt ?? DuneHourglass.tilt) != _tilt) {
      (old.tilt ?? DuneHourglass.tilt).removeListener(_wake);
      _tilt.addListener(_wake);
    }
  }

  @override
  void dispose() {
    _tilt.removeListener(_wake);
    _ticker.dispose();
    _repaint.dispose();
    super.dispose();
  }

  bool get _still => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  void _wake() {
    if (_still || _base == null) return;
    if (!_ticker.isActive) _ticker.start();
  }

  /// Tinggi punggung asli tiap kolom, diukur dari lantai gambar.
  void _prepare(double width) {
    if (_base != null && width == _width && widget.peakFromRight == _peak) {
      return;
    }
    _width = width;
    _peak = widget.peakFromRight;
    final ridge = _MoundPainter.ridge(Size(width, DuneSandMound.height), _peak);
    final samples = <Offset>[];
    for (final metric in ridge.computeMetrics()) {
      for (var d = 0.0; d <= metric.length; d += 1.5) {
        samples.add(metric.getTangentForOffset(d)!.position);
      }
    }
    const n = DuneSandMound.columns;
    final base = List<double>.filled(n, 0);
    var k = 0;
    for (var i = 0; i < n; i++) {
      final x = width * i / (n - 1);
      while (k < samples.length - 2 && samples[k + 1].dx < x) {
        k++;
      }
      base[i] = DuneSandMound.height - samples[k].dy;
    }
    final dx = width / (n - 1);
    final repose = math.tan(DuneSandMound.reposeAngle * math.pi / 180) * dx;
    // Lereng asli lebih curam dari sudut tumpuk; ia stabil selama jamnya tegak.
    _limits = [
      for (var i = 0; i < n - 1; i++)
        math.max(repose, (base[i] - base[i + 1]).abs()),
    ];
    _base = base;
    _heights = List.of(base);
  }

  void _step(Duration _) {
    final h = _heights, base = _base, limits = _limits;
    if (h == null || base == null || limits == null) return;
    final n = h.length;
    final dx = _width / (n - 1);
    final theta = _still ? 0.0 : _tilt.value;
    final g = math.tan(theta * math.pi / 180) * dx;
    var moved = 0.0;
    // Beberapa putaran per bingkai agar longsor terlihat bergerak, bukan loncat.
    for (var pass = 0; pass < 6; pass++) {
      for (var i = 0; i < n - 1; i++) {
        // Selisih tinggi tampak (kiri dikurangi kanan) terhadap lantai miring.
        final e = h[i] - h[i + 1] + g;
        final limit = limits[i];
        if (e.abs() <= limit) continue;
        // Pasir berpindah dari kolom lebih tinggi ke yang lebih rendah.
        var flow = (e.abs() - limit) / 2 * 0.35;
        if (e > 0) {
          flow = math.min(flow, h[i]);
          h[i] -= flow;
          h[i + 1] += flow;
        } else {
          flow = math.min(flow, h[i + 1]);
          h[i + 1] -= flow;
          h[i] += flow;
        }
        moved += flow;
      }
    }
    _sliding = theta.abs() > DuneSandMound.reposeAngle;
    if (moved < 0.002 && theta.abs() < 1) {
      // Jam sudah tegak dan pasir diam: pasir naik pelan ke bentuk semula.
      var back = 0.0;
      for (var i = 0; i < n; i++) {
        final d = base[i] - h[i];
        h[i] += d * 0.08;
        back += d.abs();
      }
      if (back < 0.05) {
        for (var i = 0; i < n; i++) {
          h[i] = base[i];
        }
        _sliding = false;
        _ticker.stop();
      }
    } else if (moved < 0.002 && theta.abs() >= 1) {
      // Miring tetapi lerengnya sudah stabil: tidak perlu menghitung lagi
      // sampai sudutnya berubah.
      _ticker.stop();
    }
    _repaint.value++;
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : 390.0;
            _prepare(width);
            return CustomPaint(
              size: Size(width, DuneSandMound.height),
              painter: _MoundPainter(
                day: widget.day,
                peakFromRight: widget.peakFromRight,
                state: this,
                repaint: _repaint,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _MoundPainter extends CustomPainter {
  const _MoundPainter({
    required this.day,
    required this.peakFromRight,
    this.state,
    Listenable? repaint,
  }) : super(repaint: repaint);

  final bool day;
  final double peakFromRight;
  final _DuneSandMoundState? state;

  /// Punggung dari kolom-kolom yang sedang longsor, atau punggung asli bila
  /// pasir sudah kembali ke bentuk semula.
  Path _currentRidge(Size size) {
    final h = state?._heights;
    final base = state?._base;
    if (h == null || base == null || state?._width != size.width) {
      return ridge(size, peakFromRight);
    }
    var same = true;
    for (var i = 0; i < h.length; i++) {
      if ((h[i] - base[i]).abs() > 0.01) {
        same = false;
        break;
      }
    }
    if (same) return ridge(size, peakFromRight);
    final n = h.length;
    final path = Path()..moveTo(0, size.height - h[0]);
    for (var i = 1; i < n; i++) {
      path.lineTo(size.width * i / (n - 1), size.height - h[i]);
    }
    return path;
  }

  static Path ridge(Size size, double peakFromRight) {
    final w = size.width;
    final px = w - peakFromRight;
    return Path()
      ..moveTo(0, 73)
      ..cubicTo(60, 75, 130, 75, px - 105, 66)
      ..cubicTo(px - 62, 58, px - 32, 28, px - 8, 10)
      ..cubicTo(px - 3, 5, px + 3, 5, px + 8, 9)
      ..cubicTo(px + 40, 30, px + 75, 50, w, 66);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final ridge = _currentRidge(size);
    final body = Path.from(ridge)
      ..lineTo(w, size.height)
      ..lineTo(0, size.height)
      ..close();

    final top = day ? const Color(0xFFEBC58C) : const Color(0xFFD9A467);
    final mid = day ? const Color(0xFFDDB070) : const Color(0xFFB27C45);
    final low = day ? const Color(0xFFD2A560) : const Color(0xFF7A4C28);
    final fade = day ? const Color(0xFFEAD7B9) : const Color(0xFF15100C);
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top, mid, low, fade.withValues(alpha: 0)],
          stops: const [0, 0.32, 0.66, 1],
        ).createShader(Offset.zero & size),
    );

    // Bintik pasir: posisinya ditetapkan oleh benih, jadi tidak berkedip.
    final random = math.Random(7);
    final light = Paint()
      ..color = (day ? const Color(0xFFFFF3DC) : const Color(0xFFF6D9A6))
          .withValues(alpha: day ? 0.5 : 0.22);
    final dark = Paint()
      ..color = (day ? const Color(0xFF8A5A2A) : const Color(0xFF3A2112))
          .withValues(alpha: day ? 0.22 : 0.34);
    for (var i = 0; i < 900; i++) {
      final x = random.nextDouble() * w;
      final y = 4 + random.nextDouble() * (size.height - 30);
      if (!body.contains(Offset(x, y))) continue;
      canvas.drawCircle(
        Offset(x, y),
        0.45 + random.nextDouble() * 0.5,
        random.nextBool() ? light : dark,
      );
    }

    // Garis cahaya di punggung; ekor kirinya memudar.
    canvas.drawPath(
      ridge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0),
            (day ? const Color(0xFFFFF6E4) : const Color(0xFFFFE9C2))
                .withValues(alpha: day ? 0.9 : 0.85),
          ],
          stops: const [0.04, 0.4],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_MoundPainter old) =>
      old.day != day || old.peakFromRight != peakFromRight;
}
