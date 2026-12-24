import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../motion/dune_spring.dart';
import '../../theme/dune/dune_theme.dart';
import '../../theme/dune/dune_tokens.dart';
import '../../utils/haptics.dart';

/// Dial garis menyala (W06 `dial`): 51 garis ukur pada busur -135° sampai
/// 135°, kenop tembaga yang diputar dengan jari, dan angka di tengahnya. Garis
/// menyala sampai nilainya. Satu klik tiap bilangan bulat; setelah dilepas
/// kenop berhenti tepat di bilangan itu dengan pegas pantul.
///
/// Dipakai untuk persen pemasukan yang disisihkan ke tabungan (1 sampai 50).
class DuneDial extends StatefulWidget {
  const DuneDial({
    super.key,
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
    required this.title,
    this.subtitle,
    this.min = 1,
    this.max = 50,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final String semanticLabel;

  /// Angka besar di tengah (mis. "16%").
  final String title;

  /// Baris kecil di bawahnya (mis. "Rp 800.000").
  final String? subtitle;
  final int min;
  final int max;

  static const size = 220.0;

  @override
  State<DuneDial> createState() => _DuneDialState();
}

class _DuneDialState extends State<DuneDial>
    with SingleTickerProviderStateMixin {
  static const _startDeg = -135.0;
  static const _endDeg = 135.0;

  late final AnimationController _position = AnimationController.unbounded(
    vsync: this,
    value: widget.value.toDouble(),
  );
  double _lastAngle = 0;
  double _raw = 0;
  bool _dragging = false;

  bool get _reduce => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  @override
  void didUpdateWidget(DuneDial old) {
    super.didUpdateWidget(old);
    if (!_dragging && old.value != widget.value) _springTo(widget.value);
  }

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  void _springTo(int target) {
    if (_reduce) {
      _position.value = target.toDouble();
      return;
    }
    _position.animateWith(
      SpringSimulation(
        DuneSprings.pantul,
        _position.value,
        target.toDouble(),
        0,
      ),
    );
  }

  int get _n => _position.value.round().clamp(widget.min, widget.max);

  double _angleAt(Offset local) =>
      math.atan2(local.dy - DuneDial.size / 2, local.dx - DuneDial.size / 2) *
      180 /
      math.pi;

  void _emit() {
    final n = _n;
    if (n != widget.value) {
      AppHaptics.tick();
      widget.onChanged(n);
    }
  }

  void _start(Offset local) {
    _dragging = true;
    _position.stop();
    _lastAngle = _angleAt(local);
    _raw = _position.value;
  }

  void _update(Offset local) {
    final angle = _angleAt(local);
    var delta = angle - _lastAngle;
    if (delta > 180) delta -= 360;
    if (delta < -180) delta += 360;
    _lastAngle = angle;
    _raw += delta / (_endDeg - _startDeg) * widget.max;
    final min = widget.min.toDouble();
    final max = widget.max.toDouble();
    // Di luar ujung, kenop menahan seperti karet.
    _position.value = _raw < min
        ? min + (_raw - min) / 6
        : _raw > max
        ? max + (_raw - max) / 6
        : _raw;
    _emit();
  }

  void _end() {
    _dragging = false;
    _springTo(_n);
  }

  void _nudge(int direction) {
    final next = (widget.value + direction).clamp(widget.min, widget.max);
    if (next == widget.value) return;
    AppHaptics.tick();
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return Semantics(
      slider: true,
      label: widget.semanticLabel,
      value: widget.title,
      increasedValue: '${(widget.value + 1).clamp(widget.min, widget.max)}',
      decreasedValue: '${(widget.value - 1).clamp(widget.min, widget.max)}',
      onIncrease: () => _nudge(1),
      onDecrease: () => _nudge(-1),
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (d) => _start(d.localPosition),
          onPanUpdate: (d) => _update(d.localPosition),
          onPanEnd: (_) => _end(),
          onPanCancel: _end,
          onTapDown: (d) => _start(d.localPosition),
          onTapUp: (_) => _end(),
          child: SizedBox(
            width: DuneDial.size,
            height: DuneDial.size,
            child: AnimatedBuilder(
              animation: _position,
              builder: (context, _) {
                final x = _position.value;
                final angle =
                    (_startDeg +
                        (_endDeg - _startDeg) *
                            x.clamp(-0.5, widget.max + 1.5) /
                            widget.max) *
                    math.pi /
                    180;
                return CustomPaint(
                  painter: _DialPainter(
                    tokens: tokens,
                    lit: x.round().clamp(widget.min, widget.max),
                    count: widget.max,
                    angle: angle,
                  ),
                  child: Center(
                    child: _Center(
                      title: widget.title,
                      subtitle: widget.subtitle,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Center extends StatelessWidget {
  const _Center({required this.title, required this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return SizedBox.square(
      dimension: 96,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: tokens.isDay
              ? const Color(0xFFF4E6CF)
              : const Color(0xFF22160F),
          boxShadow: const [
            BoxShadow(
              color: Color(0x59000000),
              blurRadius: 8,
              spreadRadius: -4,
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              title,
              style: DuneText.amount(
                context,
                size: 27,
                color: tokens.text,
              ).copyWith(letterSpacing: -0.4, height: 1.1),
            ),
            if (subtitle != null)
              Text(
                subtitle!,
                maxLines: 1,
                style: DuneText.body(
                  context,
                  size: 13,
                  color: tokens.textMuted,
                  height: 1.2,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  const _DialPainter({
    required this.tokens,
    required this.lit,
    required this.count,
    required this.angle,
  });

  final DuneTokens tokens;
  final int lit;
  final int count;
  final double angle;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final unlit = Paint()
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round
      ..color = tokens.text.withValues(alpha: tokens.isDay ? 0.25 : 0.3);
    final on = Paint()
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round
      ..color = tokens.accent;
    for (var i = 0; i <= count; i++) {
      final a = (-135 + 270 * i / count - 90) * math.pi / 180;
      final inner = i % 5 == 0 ? 83.0 : 88.0;
      canvas.drawLine(
        center + Offset(math.cos(a) * inner, math.sin(a) * inner),
        center + Offset(math.cos(a) * 98, math.sin(a) * 98),
        i <= lit ? on : unlit,
      );
    }
    // Kenop tembaga 150.
    final knob = Rect.fromCircle(center: center, radius: 75);
    canvas.drawCircle(
      center + const Offset(0, 8),
      75,
      Paint()
        ..color = const Color(0x66000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    canvas.translate(-center.dx, -center.dy);
    canvas.drawCircle(
      center,
      75,
      Paint()
        ..shader = SweepGradient(
          startAngle: (20 - 90) * math.pi / 180,
          endAngle: (20 - 90 + 360) * math.pi / 180,
          colors: const [
            Color(0xFF3A2A1E),
            Color(0xFF8C6A3E),
            Color(0xFF3A2A1E),
            Color(0xFF6E5030),
            Color(0xFF3A2A1E),
          ],
        ).createShader(knob),
    );
    canvas.drawCircle(
      center,
      71,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..color = const Color(0x59140C08),
    );
    canvas.drawCircle(
      center,
      74.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0x99FFECCE),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(center.dx - 4, center.dy - 75 + 7, 8, 24),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFFFFC07A),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.lit != lit ||
      old.angle != angle ||
      old.tokens != tokens ||
      old.count != count;
}
