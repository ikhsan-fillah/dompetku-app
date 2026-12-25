import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/semantics.dart';

import '../../motion/dune_spring.dart';
import '../../theme/dune/dune_tokens.dart';
import '../../utils/haptics.dart';

/// Penggeser Dune: jalur gelap, kenop krem yang miring mengikuti kecepatan jari,
/// garis ukur di bawahnya, dan satu titik penanda (mis. batas bulan lalu) yang
/// menahan kenop sebentar saat dilewati.
///
/// [value] di luar `[min, max]` tidak ditolak: kenop berhenti di ujung terdekat
/// (angka yang diketik tetap bisa lebih besar dari ujung penggeser).
class DuneSlider extends StatefulWidget {
  const DuneSlider({
    super.key,
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
    this.min = 0,
    this.max = 1,
    this.step = 1,
    this.marker,
    this.semanticValue,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final String semanticLabel;

  /// Teks yang dibacakan untuk nilai saat ini; bila kosong, angkanya saja.
  final String? semanticValue;
  final int min;
  final int max;

  /// Kelipatan nilai yang dihasilkan penggeser.
  final int step;

  /// Titik penanda (null = tidak tampil). Kenop menempel padanya bila dekat.
  final int? marker;

  /// Tinggi widget.
  static const height = 70.0;

  /// Lebar kenop dan jarak tepi jalur ke tengah kenop paling kiri/kanan.
  static const _thumbWidth = 28.0;
  static const _pad = _thumbWidth / 2;

  /// Dalam hitungan langkah: sedekat ini ke penanda kenop menempel padanya.
  static const _snapSteps = 0.6;

  @override
  State<DuneSlider> createState() => _DuneSliderState();
}

class _DuneSliderState extends State<DuneSlider> with TickerProviderStateMixin {
  /// Posisi kenop (0–1), dipegas ke nilai kecuali saat jari memegangnya.
  late final AnimationController _pos = AnimationController.unbounded(
    vsync: this,
    value: _fraction(widget.value),
  );

  /// Miring kenop dalam radian.
  late final AnimationController _tilt = AnimationController.unbounded(
    vsync: this,
  );

  bool _dragging = false;
  double _lastX = 0;
  Duration _lastTime = Duration.zero;
  double _width = 1;

  double _fraction(int value) =>
      ((value - widget.min) / (widget.max - widget.min)).clamp(0.0, 1.0);

  @override
  void didUpdateWidget(DuneSlider old) {
    super.didUpdateWidget(old);
    if (!_dragging && old.value != widget.value)
      _springTo(_fraction(widget.value));
  }

  @override
  void dispose() {
    _pos.dispose();
    _tilt.dispose();
    super.dispose();
  }

  bool get _reduce => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  void _springTo(double target, {double velocity = 0}) {
    if (_reduce) {
      _pos.value = target;
      return;
    }
    _pos.animateWith(
      SpringSimulation(DuneSprings.pantul, _pos.value, target, velocity),
    );
  }

  void _springTilt(double target) {
    if (_reduce) {
      _tilt.value = 0;
      return;
    }
    _tilt.animateWith(
      SpringSimulation(DuneSprings.pantul, _tilt.value, target, 0),
    );
  }

  double _fractionAt(double dx) =>
      ((dx - DuneSlider._pad) / (_width - 2 * DuneSlider._pad)).clamp(0.0, 1.0);

  /// Nilai terdekat yang berlaku untuk posisi jari [fraction].
  int _snap(double fraction) {
    final raw = widget.min + fraction * (widget.max - widget.min);
    var snapped = (raw / widget.step).round() * widget.step;
    final marker = widget.marker;
    if (marker != null &&
        (raw - marker).abs() <= widget.step * DuneSlider._snapSteps) {
      snapped = marker;
    }
    return snapped.clamp(widget.min, widget.max);
  }

  void _emit(int next) {
    if (next == widget.value) return;
    if (next == widget.marker) {
      AppHaptics.press();
    } else {
      AppHaptics.tick();
    }
    widget.onChanged(next);
  }

  void _start(double dx, Duration time) {
    _dragging = true;
    _pos.stop();
    _lastX = dx;
    _lastTime = time;
    final fraction = _fractionAt(dx);
    _pos.value = fraction;
    _emit(_snap(fraction));
  }

  void _move(double dx, Duration time) {
    final fraction = _fractionAt(dx);
    _pos.value = fraction;
    final dt = (time - _lastTime).inMicroseconds / 1e6;
    if (dt > 0) {
      final velocity = (dx - _lastX) / dt;
      _tilt.stop();
      _tilt.value = (velocity / 2400).clamp(-0.42, 0.42);
    }
    _lastX = dx;
    _lastTime = time;
    _emit(_snap(fraction));
  }

  void _end() {
    _dragging = false;
    _springTilt(0);
    _springTo(_fraction(widget.value));
  }

  void _nudge(int direction) {
    final next = (widget.value + direction * widget.step).clamp(
      widget.min,
      widget.max,
    );
    _emit(next);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        _width = box.maxWidth;
        return Semantics(
          slider: true,
          label: widget.semanticLabel,
          value: widget.semanticValue ?? '${widget.value}',
          increasedValue:
              '${(widget.value + widget.step).clamp(widget.min, widget.max)}',
          decreasedValue:
              '${(widget.value - widget.step).clamp(widget.min, widget.max)}',
          onIncrease: () => _nudge(1),
          onDecrease: () => _nudge(-1),
          child: ExcludeSemantics(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => _start(d.localPosition.dx, Duration.zero),
              onTapUp: (_) => _end(),
              onTapCancel: _end,
              onHorizontalDragStart: (d) {
                _dragging = true;
                _lastX = d.localPosition.dx;
                _lastTime = d.sourceTimeStamp ?? Duration.zero;
              },
              onHorizontalDragUpdate: (d) =>
                  _move(d.localPosition.dx, d.sourceTimeStamp ?? _lastTime),
              onHorizontalDragEnd: (_) => _end(),
              child: SizedBox(
                height: DuneSlider.height,
                width: double.infinity,
                child: AnimatedBuilder(
                  animation: Listenable.merge([_pos, _tilt]),
                  builder: (context, _) => CustomPaint(
                    painter: _SliderPainter(
                      tokens: tokens,
                      position: _pos.value,
                      tilt: _tilt.value,
                      marker: widget.marker == null
                          ? null
                          : _fraction(widget.marker!),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SliderPainter extends CustomPainter {
  const _SliderPainter({
    required this.tokens,
    required this.position,
    required this.tilt,
    required this.marker,
  });

  final DuneTokens tokens;
  final double position;
  final double tilt;
  final double? marker;

  static const _trackY = 33.0;
  static const _trackHeight = 14.0;

  @override
  void paint(Canvas canvas, Size size) {
    const pad = DuneSlider._pad;
    final span = size.width - 2 * pad;
    final day = tokens.isDay;

    // Jalur.
    final track = RRect.fromRectAndRadius(
      Rect.fromLTWH(pad, _trackY - _trackHeight / 2, span, _trackHeight),
      const Radius.circular(7),
    );
    canvas.drawRRect(
      track,
      Paint()
        ..color = (day ? const Color(0xFF2B1D14) : const Color(0xFF000000))
            .withValues(alpha: day ? 0.18 : 0.38),
    );

    // Garis ukur: 22 ruas, penanda lebih tinggi dan beraksen.
    final tick = Paint()
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..color = tokens.text.withValues(alpha: 0.3);
    for (var i = 0; i < 22; i++) {
      final x = pad + span * i / 21;
      canvas.drawLine(Offset(x, 52), Offset(x, 60), tick);
    }
    final m = marker;
    if (m != null) {
      final x = pad + span * m;
      canvas.drawLine(
        Offset(x, 50),
        Offset(x, 66),
        Paint()
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..color = tokens.accent,
      );
    }

    // Kenop: krem, miring mengikuti jari, bayangan lembut di bawahnya.
    final x = pad + span * position.clamp(0.0, 1.0);
    canvas.save();
    canvas.translate(x, _trackY);
    canvas.rotate(tilt);
    final thumb = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset.zero,
        width: DuneSlider._thumbWidth,
        height: 32,
      ),
      const Radius.circular(14),
    );
    canvas.drawShadow(
      Path()..addRRect(thumb),
      const Color(0xFF000000),
      4,
      true,
    );
    canvas.drawRRect(
      thumb,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFF6E4), Color(0xFFEBD8B6)],
        ).createShader(thumb.outerRect),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SliderPainter old) =>
      old.position != position ||
      old.tilt != tilt ||
      old.marker != marker ||
      old.tokens != tokens;
}
