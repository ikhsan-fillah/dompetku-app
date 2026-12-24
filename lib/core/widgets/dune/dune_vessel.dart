import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../motion/dune_spring.dart';
import '../../theme/dune/dune_assets.dart';
import '../../theme/dune/dune_tokens.dart';
import '../../utils/haptics.dart';

/// Bejana air hidup (W17): gambar bejana kosong (`air-000`) dengan air yang
/// digambar sendiri di bawah kacanya. Permukaan air terdiri dari 40 kolom yang
/// saling menarik, jadi bergelombang saat isinya berubah, saat diusap, atau
/// saat tetes jatuh, lalu tenang. Begitu tenang tidak ada bingkai yang
/// dijadwalkan lagi.
///
/// Letak air pada gambar mengikuti prototipe (`proto/gerak/tabungan.js`,
/// `Gerak.air`): gambar 400 × 682, bibir kiri/kanan 68 dan 330, dasar 553,
/// puncak 92.
class DuneVessel extends StatefulWidget {
  const DuneVessel({
    super.key,
    required this.value,
    required this.width,
    this.initial,
    this.semanticLabel,
    this.interactive = false,
    this.rippleOnEnter = false,
    this.level,
  });

  /// Porsi terisi, 0 sampai 1.
  final double value;
  final double width;

  /// Isi awal; air naik dari sini ke [value] saat pertama tampil. Kosong
  /// berarti langsung di [value].
  final double? initial;
  final String? semanticLabel;

  /// Ketuk dan usap bejana untuk mengombakkan air.
  final bool interactive;

  /// Satu riak kecil saat pertama tampil.
  final bool rippleOnEnter;

  /// Menerima isi yang sedang tampil (0-1) di setiap bingkai, untuk angka di
  /// dalam air. Bila kosong dipakai pencatat bawaan ([DuneVesselState.shown]).
  final ValueNotifier<double>? level;

  /// Tinggi bejana untuk [width] tertentu.
  static double heightFor(double width) => width * 682 / 400;

  @override
  State<DuneVessel> createState() => DuneVesselState();
}

/// Pemberi tanda untuk menggambar ulang painter.
class _Repaint extends ChangeNotifier {
  void ping() => notifyListeners();
}

class _Drop {
  _Drop(this.x, this.y, this.r);

  final double x;
  double y;
  final double r;
  double v = 60;
  bool dead = false;
}

class _Bubble {
  _Bubble(this.x, this.y, this.r, this.v);

  double x;
  double y;
  final double r;
  final double v;
}

class DuneVesselState extends State<DuneVessel>
    with SingleTickerProviderStateMixin {
  static const _columns = 40;

  late final Ticker _ticker = createTicker(_onTick);
  final _frame = _Repaint();

  /// Persen terisi yang sedang tampil (untuk angka di dalam air).
  late final ValueNotifier<double> _ownShown = ValueNotifier<double>(
    widget.initial ?? widget.value,
  );

  ValueNotifier<double> get shown => widget.level ?? _ownShown;

  final Float32List _y = Float32List(_columns);
  final Float32List _v = Float32List(_columns);
  final _drops = <_Drop>[];
  final _bubbles = <_Bubble>[];
  final _timers = <Timer>[];
  final _random = math.Random(7);

  late double _level = widget.initial ?? widget.value;
  double _levelVelocity = 0;
  double _target = 0;
  double _calm = 0;
  Duration _last = Duration.zero;
  bool _reduce = false;
  bool _entered = false;

  /// Isi yang sedang dituju.
  double get target => _target;

  @override
  void initState() {
    super.initState();
    _target = widget.value;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce != _reduce) {
      _reduce = reduce;
      if (reduce) _settle();
    }
    if (!_entered) {
      _entered = true;
      if (_level != _target) _wake();
      if (widget.rippleOnEnter && !_reduce) splash(0.5, 150);
    }
  }

  @override
  void didUpdateWidget(DuneVessel old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) setLevel(widget.value);
  }

  @override
  void dispose() {
    for (final timer in _timers) {
      timer.cancel();
    }
    _ticker.dispose();
    _frame.dispose();
    _ownShown.dispose();
    super.dispose();
  }

  void _settle() {
    _level = _target;
    _levelVelocity = 0;
    _y.fillRange(0, _columns, 0);
    _v.fillRange(0, _columns, 0);
    _drops.clear();
    _bubbles.clear();
    _publishLevel();
    if (_ticker.isActive) _ticker.stop();
    _frame.ping();
  }

  /// Memberi tahu pendengar tinggi air. Saat sedang membangun, pemberitahuan
  /// ditunda ke akhir bingkai agar pendengar tidak dibangun ulang di tengah
  /// pembangunan.
  void _publishLevel() {
    if (shown.value == _level) return;
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted && shown.value != _level) shown.value = _level;
      });
      return;
    }
    shown.value = _level;
  }

  /// Air naik atau turun ke [value] dengan pegas berat.
  void setLevel(double value) {
    _target = value.clamp(0.0, 1.0);
    if (_reduce) {
      _settle();
      return;
    }
    _wake();
  }

  /// Menyentak permukaan di posisi [fraction] (0 kiri, 1 kanan) dengan
  /// [force]; positif menekan permukaan ke bawah dulu.
  void splash(double fraction, double force) {
    if (_reduce) return;
    final i = (fraction.clamp(0.0, 1.0) * (_columns - 1)).round();
    final z = widget.width / 230;
    for (var d = -3; d <= 3; d++) {
      final j = i + d;
      if (j < 0 || j >= _columns) continue;
      _v[j] += force * z * (1 - d.abs() / 4);
    }
    _wake();
  }

  /// Empat tetes jatuh dari atas bejana. [onLanded] dipanggil setelah tetes
  /// terakhir menyentuh air (tinggi air boleh naik saat itu). Dengan gerak
  /// dikurangi, langsung dipanggil.
  void drop({VoidCallback? onLanded}) {
    if (_reduce) {
      onLanded?.call();
      return;
    }
    final z = widget.width / 230;
    const times = [0.0, 0.11, 0.2, 0.32];
    const offsets = [0.0, -16.0, 13.0, 2.0];
    const radii = [7.0, 5.0, 4.4, 6.0];
    final f = widget.width / 400;
    for (var i = 0; i < 4; i++) {
      _later(times[i], () {
        _drops.add(
          _Drop(
            (68 * f + 330 * f) / 2 + offsets[i] * z,
            92 * f - 6,
            radii[i] * z,
          ),
        );
        _wake();
      });
    }
    _later(0.36, () => onLanded?.call());
  }

  void _later(double seconds, VoidCallback action) {
    late final Timer timer;
    timer = Timer(Duration(milliseconds: (seconds * 1000).round()), () {
      _timers.remove(timer);
      if (mounted) action();
    });
    _timers.add(timer);
  }

  void _wake() {
    _calm = 0;
    if (!_ticker.isActive && mounted) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  double get _surface {
    final f = widget.width / 400;
    final z = widget.width / 230;
    final yb = 553 * f;
    final yt = 92 * f;
    final x = _level.clamp(0.0, 1.02);
    return (yb - 8 * z) + ((yt + 14 * z) - (yb - 8 * z)) * x;
  }

  void _onTick(Duration elapsed) {
    var dt = _last == Duration.zero
        ? 1 / 60
        : (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    dt = dt.clamp(0.0, 1 / 20);
    final z = widget.width / 230;

    // Tinggi air: pegas berat.
    const spring = DuneSprings.berat;
    const sub = 4;
    final h = dt / sub;
    for (var s = 0; s < sub; s++) {
      final accel =
          -spring.stiffness * (_level - _target) -
          spring.damping * _levelVelocity;
      _levelVelocity += accel * h;
      _level += _levelVelocity * h;
    }
    final levelMoving =
        (_level - _target).abs() > 0.0008 || _levelVelocity.abs() > 0.004;
    if (!levelMoving) {
      _level = _target;
      _levelVelocity = 0;
    }
    final clamped = _level.clamp(0.0, 1.0);
    if (shown.value != clamped) shown.value = clamped;

    // Permukaan: 40 kolom yang saling menarik.
    final bound = 22 * z;
    final d = dt / 3;
    for (var q = 0; q < 3; q++) {
      for (var i = 0; i < _columns; i++) {
        final left = _y[math.max(0, i - 1)];
        final right = _y[math.min(_columns - 1, i + 1)];
        _v[i] +=
            ((left + right - 2 * _y[i]) * 900 - _y[i] * 34 - _v[i] * 1.5) * d;
      }
      for (var i = 0; i < _columns; i++) {
        _y[i] = (_y[i] + _v[i] * d).clamp(-bound, bound);
      }
    }

    // Tetes.
    final surface = _surface;
    final xl = 68 * widget.width / 400;
    final xr = 330 * widget.width / 400;
    for (final drop in _drops) {
      drop.v += 1500 * dt;
      drop.y += drop.v * dt;
      if (drop.y > surface) {
        drop.dead = true;
        final i = ((drop.x - xl) / (xr - xl) * (_columns - 1)).round();
        final force = 150 + drop.r * 14;
        for (var k = -3; k <= 3; k++) {
          final j = i + k;
          if (j < 0 || j >= _columns) continue;
          _v[j] += force * z * (1 - k.abs() / 4);
        }
        for (var k = 0; k < 4; k++) {
          _bubbles.add(
            _Bubble(
              drop.x + (_random.nextDouble() * 24 - 12) * z,
              surface + (24 + _random.nextDouble() * 46) * z,
              (1.2 + _random.nextDouble() * 2.2) * z,
              26 + _random.nextDouble() * 34,
            ),
          );
        }
        AppHaptics.tick();
      }
    }
    _drops.removeWhere((drop) => drop.dead);
    final floor = 553 * widget.width / 400;
    for (final bubble in _bubbles) {
      bubble.y -= bubble.v * dt;
      bubble.x += math.sin(bubble.y / 7) * 0.3;
    }
    _bubbles.removeWhere((b) => b.y < surface + 12 * z || b.y > floor);

    var energy = 0.0;
    for (var i = 0; i < _columns; i++) {
      energy += _v[i].abs() + _y[i].abs() * 3;
    }
    final quiet =
        energy < 6 &&
        _drops.isEmpty &&
        _bubbles.isEmpty &&
        !levelMoving &&
        _timers.isEmpty;
    _calm = quiet ? _calm + dt : 0;
    _frame.ping();
    if (_calm > 0.25) {
      _y.fillRange(0, _columns, 0);
      _v.fillRange(0, _columns, 0);
      _ticker.stop();
      _frame.ping();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final width = widget.width;
    final height = DuneVessel.heightFor(width);
    Widget vessel = SizedBox(
      width: width,
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: _WaterPainter(this, tokens.isDay),
            size: Size(width, height),
          ),
          Image.asset(
            DuneArt.vessel(0),
            fit: BoxFit.contain,
            cacheWidth: (width * MediaQuery.devicePixelRatioOf(context)).ceil(),
            gaplessPlayback: true,
            excludeFromSemantics: true,
          ),
        ],
      ),
    );
    if (widget.interactive) {
      vessel = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) {
          splash(_fraction(d.localPosition.dx), 210);
          AppHaptics.tick();
        },
        onHorizontalDragUpdate: (d) =>
            splash(_fraction(d.localPosition.dx), d.delta.dx * 14),
        child: vessel,
      );
    }
    vessel = RepaintBoundary(child: vessel);
    final label = widget.semanticLabel;
    return label == null
        ? vessel
        : Semantics(image: true, label: label, child: vessel);
  }

  double _fraction(double dx) {
    final f = widget.width / 400;
    return ((dx - 68 * f) / (262 * f)).clamp(0.0, 1.0);
  }
}

class _WaterPainter extends CustomPainter {
  _WaterPainter(this.state, this.isDay) : super(repaint: state._frame);

  final DuneVesselState state;
  final bool isDay;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final f = w / 400;
    final z = w / 230;
    final xl = 68 * f;
    final xr = 330 * f;
    final yb = 553 * f;
    const n = DuneVesselState._columns;
    final level = state._level;
    final y = state._y;
    final m = state._surface;
    final ry = (15 + (8 - 15) * level.clamp(0.0, 1.0)) * z;
    double px(int i) => xl + (xr - xl) * i / (n - 1);
    double el(int i) {
      final t = (i / (n - 1)) * 2 - 1;
      return math.sqrt(math.max(0, 1 - t * t));
    }

    if (level > 0.004) {
      // Badan air.
      final body = Path()..moveTo(xl, m + y[0]);
      for (var i = 0; i < n; i++) {
        body.lineTo(px(i), m + y[i] + el(i) * ry);
      }
      body.lineTo(xr, yb);
      body.arcTo(
        Rect.fromCenter(
          center: Offset((xl + xr) / 2, yb),
          width: xr - xl,
          height: 30 * z,
        ),
        0,
        math.pi,
        false,
      );
      body.close();
      canvas.drawPath(
        body,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0, 0.55, 1],
            colors: isDay
                ? const [
                    Color(0xFF5BA9C9),
                    Color(0xFF2F7F9F),
                    Color(0xFF0F4256),
                  ]
                : const [
                    Color(0xFF4FA3C4),
                    Color(0xFF2A7391),
                    Color(0xFF0F4256),
                  ],
          ).createShader(Rect.fromLTRB(xl, m, xr, yb + 14 * z)),
      );
      // Permukaan atas yang terang.
      final top = Path();
      for (var i = 0; i < n; i++) {
        final p = Offset(px(i), m + y[i] + el(i) * ry);
        i == 0 ? top.moveTo(p.dx, p.dy) : top.lineTo(p.dx, p.dy);
      }
      for (var i = n - 1; i >= 0; i--) {
        top.lineTo(px(i), m + y[i] * 0.55 - el(i) * ry);
      }
      top.close();
      canvas.drawPath(
        top,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFFBFE6F4), Color(0xFF8CCBE2), Color(0xFFD9F2FA)],
          ).createShader(Rect.fromLTRB(xl, m - ry, xr, m + ry))
          ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.92),
      );
      final edge = Path();
      for (var i = 2; i < n - 2; i++) {
        final p = Offset(px(i), m + y[i] + el(i) * ry);
        i == 2 ? edge.moveTo(p.dx, p.dy) : edge.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(
        edge,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.75),
      );
      final shine = Paint()..color = const Color(0x29FFFFFF);
      canvas.drawRect(
        Rect.fromLTWH(
          xl + 14 * z,
          m + ry + 14 * z,
          7 * z,
          math.max(0, yb - m - 50 * z),
        ),
        shine,
      );
      canvas.drawRect(
        Rect.fromLTWH(
          xr - 20 * z,
          m + ry + 14 * z,
          3.5 * z,
          math.max(0, yb - m - 60 * z),
        ),
        shine,
      );
    }
    final bubble = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xFFE4F6FC).withValues(alpha: 0.55);
    for (final b in state._bubbles) {
      canvas.drawCircle(Offset(b.x, b.y), b.r, bubble);
    }
    final dropPaint = Paint()..color = const Color(0xFF8FD3EC);
    for (final d in state._drops) {
      final r = d.r;
      final path = Path()
        ..moveTo(d.x, d.y - r * 2.4)
        ..cubicTo(d.x + r * .4, d.y - r, d.x + r, d.y - r * .4, d.x + r, d.y)
        ..arcTo(
          Rect.fromCircle(center: Offset(d.x, d.y), radius: r),
          0,
          math.pi,
          false,
        )
        ..cubicTo(
          d.x - r,
          d.y - r * .4,
          d.x - r * .4,
          d.y - r,
          d.x,
          d.y - r * 2.4,
        );
      canvas.drawPath(path, dropPaint);
    }
  }

  @override
  bool shouldRepaint(_WaterPainter old) =>
      old.state != state || old.isDay != isDay;
}

/// Koin yang mengalir dari dua sisi layar ke mulut bejana, sekali jalan (W17
/// `alir`). Tiap koin yang tiba memanggil [onCoin]. Bidangnya 390 × 420 pada
/// bingkai prototipe; [mouth] adalah mulut bejana dalam bingkai itu.
class DuneCoinFlow extends StatefulWidget {
  const DuneCoinFlow({
    super.key,
    required this.onCoin,
    this.onDone,
    this.mouth = const Offset(195, 176),
    this.count = 16,
  });

  final VoidCallback onCoin;
  final VoidCallback? onDone;
  final Offset mouth;
  final int count;

  @override
  State<DuneCoinFlow> createState() => _DuneCoinFlowState();
}

class _Coin {
  _Coin(this.side, this.t);

  final int side;
  double t;
  bool landed = false;
}

class _DuneCoinFlowState extends State<DuneCoinFlow>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _frame = _Repaint();
  late final List<_Coin> _coins = [
    for (var i = 0; i < widget.count; i++) _Coin(i % 2, -i * 0.11),
  ];
  Duration _last = Duration.zero;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      for (final coin in _coins) {
        coin.landed = true;
        coin.t = 1;
      }
      scheduleMicrotask(() {
        if (!mounted) return;
        for (var i = 0; i < _coins.length; i++) {
          widget.onCoin();
        }
        widget.onDone?.call();
      });
      return;
    }
    _ticker.start();
  }

  void _tick(Duration elapsed) {
    final dt = _last == Duration.zero
        ? 1 / 60
        : ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _last = elapsed;
    var alive = 0;
    for (final coin in _coins) {
      coin.t += dt / 0.95;
      if (coin.t >= 1) {
        if (!coin.landed) {
          coin.landed = true;
          AppHaptics.tick();
          widget.onCoin();
        }
        continue;
      }
      alive++;
    }
    _frame.ping();
    if (alive == 0) {
      _ticker.stop();
      widget.onDone?.call();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(
        size: const Size(390, 420),
        painter: _CoinPainter(_coins, widget.mouth, _frame),
      ),
    ),
  );
}

class _CoinPainter extends CustomPainter {
  _CoinPainter(this.coins, this.mouth, Listenable repaint)
    : super(repaint: repaint);

  final List<_Coin> coins;
  final Offset mouth;

  Offset _bezier(List<Offset> p, double t) {
    final u = 1 - t;
    return Offset(
      u * u * u * p[0].dx +
          3 * u * u * t * p[1].dx +
          3 * u * t * t * p[2].dx +
          t * t * t * p[3].dx,
      u * u * u * p[0].dy +
          3 * u * u * t * p[1].dy +
          3 * u * t * t * p[2].dy +
          t * t * t * p[3].dy,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paths = [
      [
        const Offset(-14, 210),
        const Offset(60, 60),
        const Offset(150, 60),
        mouth,
      ],
      [
        const Offset(404, 250),
        const Offset(340, 70),
        const Offset(240, 56),
        mouth,
      ],
    ];
    for (final coin in coins) {
      final t = coin.t;
      if (t < 0 || t >= 1) continue;
      final eased = t < .5 ? 2 * t * t : 1 - math.pow(-2 * t + 2, 2) / 2;
      final p = _bezier(paths[coin.side], eased);
      final w = (math.cos(t * 9).abs() * .75 + .25);
      for (final (color, shift) in const [
        (Color(0xFF8E4E14), 1.3),
        (Color(0xFFFFC878), 0.0),
      ]) {
        canvas.drawOval(
          Rect.fromCenter(
            center: p + Offset(shift, shift),
            width: 18 * w,
            height: 18,
          ),
          Paint()..color = color,
        );
      }
      canvas.drawOval(
        Rect.fromCenter(center: p, width: 11.2 * w, height: 11.2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = const Color(0xFFB8691F),
      );
    }
  }

  @override
  bool shouldRepaint(_CoinPainter old) => false;
}

/// Bayangan lonjong di bawah bejana (lantai tempat bejana melayang).
class DuneVesselShadow extends StatelessWidget {
  const DuneVesselShadow({super.key, this.width = 220, this.height = 40});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final base = tokens.isDay ? const Color(0xFF7A4A24) : Colors.black;
    return IgnorePointer(
      child: CustomPaint(
        size: Size(width, height),
        painter: _ShadowPainter(
          base.withValues(alpha: tokens.isDay ? 0.34 : 0.55),
        ),
      ),
    );
  }
}

/// Bayangan lonjong lembut: gradien radial yang direntangkan menjadi elips.
class _ShadowPainter extends CustomPainter {
  const _ShadowPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.height / 2;
    if (r <= 0) return;
    canvas.save();
    canvas.translate(size.width / 2, r);
    canvas.scale(size.width / size.height, 1);
    canvas.drawCircle(
      Offset.zero,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color,
            color.withValues(alpha: color.a * 0.45),
            color.withValues(alpha: 0),
          ],
          stops: const [0, 0.5, 1],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: r)),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ShadowPainter old) => old.color != color;
}

@visibleForTesting
double vesselSurfaceFor(double width, double level) {
  final f = width / 400;
  final z = width / 230;
  final yb = 553 * f;
  final yt = 92 * f;
  final x = level.clamp(0.0, 1.02);
  return (yb - 8 * z) + ((yt + 14 * z) - (yb - 8 * z)) * x;
}
