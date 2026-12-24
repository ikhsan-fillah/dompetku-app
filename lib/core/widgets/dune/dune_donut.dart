import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../motion/dune_spring.dart';
import '../../utils/haptics.dart';

/// Satu potongan donat: [fraction] adalah bagiannya dari seluruh lingkaran
/// (jumlah semua potongan 1 atau kurang).
class DuneDonutSlice {
  const DuneDonutSlice({required this.fraction, required this.color});

  final double fraction;
  final Color color;
}

/// Donat Dune (W20): mekar dari nol saat pertama tampil, potongan yang diketuk
/// menonjol keluar sementara yang lain meredup, dan saat isinya berganti
/// (pindah bulan) bentuk lama bergeser ke bentuk baru dengan pegas.
///
/// Potongan memakai ujung bulat dan celah 0,1 radian, tebal 21 pada ukuran 250.
/// Isi tengah ([center]) diberikan pemakai supaya teksnya bisa berganti.
class DuneDonut extends StatefulWidget {
  const DuneDonut({
    super.key,
    required this.slices,
    required this.onSelect,
    this.selected,
    this.size = 250,
    this.center,
    this.semanticLabel,
  });

  final List<DuneDonutSlice> slices;

  /// Indeks potongan yang menonjol, atau null.
  final int? selected;

  /// Dipanggil dengan indeks potongan yang diketuk; null bila yang diketuk
  /// potongan terpilih (kembali ke total).
  final ValueChanged<int?> onSelect;
  final double size;
  final Widget? center;
  final String? semanticLabel;

  @override
  State<DuneDonut> createState() => _DuneDonutState();
}

class _DuneDonutState extends State<DuneDonut> with TickerProviderStateMixin {
  late final AnimationController _bloom = AnimationController.unbounded(
    vsync: this,
    value: 0,
  );
  late final AnimationController _morph = AnimationController.unbounded(
    vsync: this,
    value: 1,
  );
  late List<AnimationController> _pops;
  late List<double> _from;
  late List<double> _to;
  bool _reduce = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _to = [for (final s in widget.slices) s.fraction];
    _from = _to;
    _pops = _makePops(widget.slices.length);
  }

  List<AnimationController> _makePops(int n) => [
    for (var i = 0; i < n; i++)
      AnimationController.unbounded(
        vsync: this,
        value: widget.selected == i ? 1 : 0,
      ),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_started) return;
    _started = true;
    if (_reduce) {
      _bloom.value = 1;
    } else {
      _run(_bloom, 1, DuneSprings.berat);
    }
  }

  void _run(AnimationController c, double to, SpringDescription spring) {
    if (_reduce) {
      c.value = to;
      return;
    }
    c.animateWith(SpringSimulation(spring, c.value, to, c.velocity));
  }

  @override
  void didUpdateWidget(DuneDonut old) {
    super.didUpdateWidget(old);
    final next = [for (final s in widget.slices) s.fraction];
    if (!_same(next, _to)) {
      // Bentuk yang sedang tampil menjadi titik berangkat.
      _from = _shown();
      _to = next;
      _morph.value = 0;
      _run(_morph, 1, DuneSprings.lentur);
    }
    if (_pops.length != widget.slices.length) {
      for (final p in _pops) {
        p.dispose();
      }
      _pops = _makePops(widget.slices.length);
    }
    if (old.selected != widget.selected) {
      for (var i = 0; i < _pops.length; i++) {
        _run(_pops[i], widget.selected == i ? 1 : 0, DuneSprings.pantul);
      }
    }
  }

  bool _same(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if ((a[i] - b[i]).abs() > 1e-9) return false;
    }
    return true;
  }

  List<double> _shown() {
    final m = _morph.value.clamp(-0.2, 1.2);
    final n = math.max(_from.length, _to.length);
    return [
      for (var i = 0; i < n; i++)
        _lerp(i < _from.length ? _from[i] : 0, i < _to.length ? _to[i] : 0, m),
    ];
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  @override
  void dispose() {
    _bloom.dispose();
    _morph.dispose();
    for (final p in _pops) {
      p.dispose();
    }
    super.dispose();
  }

  void _tap(Offset local) {
    final k = widget.size / 250;
    final dx = local.dx - widget.size / 2;
    final dy = local.dy - widget.size / 2;
    final d = math.sqrt(dx * dx + dy * dy);
    if (d < 76 * k || d > 132 * k) {
      if (widget.selected != null) {
        AppHaptics.tick();
        widget.onSelect(null);
      }
      return;
    }
    var angle = (math.atan2(dy, dx) + math.pi / 2) % (2 * math.pi);
    if (angle < 0) angle += 2 * math.pi;
    final shown = _shown();
    final bloom = _bloom.value.clamp(0.0, 1.04);
    var a = 0.0;
    for (var i = 0; i < widget.slices.length; i++) {
      final l = (i < shown.length ? shown[i] : 0) * 2 * math.pi * bloom;
      if (angle >= a && angle < a + l) {
        AppHaptics.tick();
        widget.onSelect(widget.selected == i ? null : i);
        return;
      }
      a += l;
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    return Semantics(
      container: true,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (details) => _tap(details.localPosition),
        child: SizedBox.square(
          dimension: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              ExcludeSemantics(
                child: RepaintBoundary(
                  child: CustomPaint(
                    size: Size.square(size),
                    painter: _DonutPainter(
                      state: this,
                      repaint: Listenable.merge([_bloom, _morph, ..._pops]),
                    ),
                  ),
                ),
              ),
              if (widget.center != null) IgnorePointer(child: widget.center),
            ],
          ),
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({required this.state, required Listenable repaint})
    : super(repaint: repaint);

  final _DuneDonutState state;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 250;
    final slices = state.widget.slices;
    if (slices.isEmpty) return;
    final shown = state._shown();
    final bloom = state._bloom.value.clamp(0.0, 1.04);
    final offs = [for (final p in state._pops) p.value];
    final maxOff = offs.fold<double>(0, math.max).clamp(0.0, 1.0);
    final selecting = state.widget.selected != null;
    var a = -math.pi / 2;
    const gap = 0.1;
    for (var i = 0; i < slices.length; i++) {
      final f = i < shown.length ? shown[i] : 0.0;
      final l = f * 2 * math.pi * bloom;
      final t = a + l / 2;
      final o = i < offs.length ? offs[i] : 0.0;
      if (l > gap * 2) {
        final paint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = (21 + o * 8) * k
          ..color = slices[i].color.withValues(
            alpha: selecting && o < 0.5 ? 1 - 0.55 * maxOff : 1,
          );
        final center = Offset(
          size.width / 2 + math.cos(t) * o * 6 * k,
          size.height / 2 + math.sin(t) * o * 6 * k,
        );
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: 104 * k),
          a + gap,
          l - gap * 2,
          false,
          paint,
        );
      }
      a += l;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.state != state;
}
