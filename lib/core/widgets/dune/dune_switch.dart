import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../motion/dune_spring.dart';
import '../../theme/dune/dune_tokens.dart';
import '../../utils/haptics.dart';

/// Sakelar kaca tema Dune (prototipe `Lab.Sakelar`): lintasan 48 × 28, kenop
/// 20 × 20 yang melar menurut kecepatannya, bisa diseret atau diketuk, dan
/// berwarna biru air saat menyala. Pegas lentur; bisa dipotong di tengah
/// gerak. Bila animasi sistem mati, kenop langsung pindah.
class DuneSwitch extends StatefulWidget {
  const DuneSwitch({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  static const trackWidth = 48.0;
  static const trackHeight = 28.0;
  static const knob = 20.0;
  static const _inset = 4.0;

  /// Jarak geser kenop dari mati ke menyala.
  static const travel = trackWidth - knob - 2 * _inset;

  @override
  State<DuneSwitch> createState() => _DuneSwitchState();
}

class _DuneSwitchState extends State<DuneSwitch>
    with SingleTickerProviderStateMixin {
  late final AnimationController _x;
  double _dragVelocity = 0;
  bool _dragging = false;

  bool get _enabled => widget.onChanged != null;

  @override
  void initState() {
    super.initState();
    _x = AnimationController.unbounded(
      vsync: this,
      value: widget.value ? DuneSwitch.travel : 0,
    );
  }

  @override
  void didUpdateWidget(DuneSwitch old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value && !_dragging) _settle(widget.value);
  }

  void _settle(bool on, {double velocity = 0}) {
    final target = on ? DuneSwitch.travel : 0.0;
    if (MediaQuery.disableAnimationsOf(context)) {
      _x.stop();
      _x.value = target;
      return;
    }
    _x.animateWith(
      SpringSimulation(DuneSprings.lentur, _x.value, target, velocity),
    );
  }

  void _commit(bool on) {
    if (on != widget.value) {
      AppHaptics.tick();
      widget.onChanged!(on);
    }
    _settle(on);
  }

  void _onDragStart(DragStartDetails _) {
    _dragging = true;
    _x.stop();
    _dragVelocity = 0;
  }

  void _onDragUpdate(DragUpdateDetails d) {
    // Melewati ujung terasa tertahan seperti karet.
    var next = _x.value + d.delta.dx;
    if (next < 0) next = _x.value + d.delta.dx * 0.3;
    if (next > DuneSwitch.travel) next = _x.value + d.delta.dx * 0.3;
    _x.value = next;
    _dragVelocity = d.delta.dx * 60;
  }

  void _onDragEnd(DragEndDetails d) {
    _dragging = false;
    final on =
        _x.value + d.velocity.pixelsPerSecond.dx * 0.06 > DuneSwitch.travel / 2;
    if (on != widget.value) {
      AppHaptics.tick();
      widget.onChanged!(on);
    }
    _settle(on, velocity: d.velocity.pixelsPerSecond.dx);
  }

  @override
  void dispose() {
    _x.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final water = tokens.isDay
        ? const [Color(0xFF2F7DB0), Color(0xFF5BAEDC)]
        : const [Color(0xFF3F97CC), Color(0xFF7CC8F4)];
    final trackOff = tokens.isDay
        ? const Color(0x33000000)
        : const Color(0x66000000);
    Widget result = SizedBox(
      width: DuneSwitch.trackWidth + 8,
      height: 44,
      child: Center(
        child: SizedBox(
          width: DuneSwitch.trackWidth,
          height: DuneSwitch.trackHeight,
          child: AnimatedBuilder(
            animation: _x,
            builder: (context, _) {
              final x = _x.value;
              final fill = (x / DuneSwitch.travel).clamp(0.0, 1.0);
              final speed = _dragging ? _dragVelocity : _x.velocity;
              final q = (speed.abs() / 900).clamp(0.0, 0.38);
              return Stack(
                key: const ValueKey('dune-switch-track'),
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: trackOff,
                        border: Border.all(color: tokens.controlRim),
                      ),
                      child: Opacity(
                        opacity: fill,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: water,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: DuneSwitch._inset + x,
                    top: DuneSwitch._inset,
                    child: Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.diagonal3Values(
                        1 + q,
                        math.max(0.1, 1 - q * 0.45),
                        1,
                      ),
                      child: Container(
                        key: const ValueKey('dune-switch-knob'),
                        width: DuneSwitch.knob,
                        height: DuneSwitch.knob,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: tokens.isDay
                              ? const Color(0xFFFFFAF0)
                              : const Color(0xFFF1E6D2),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x73000000),
                              blurRadius: 8,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
    if (_enabled) {
      result = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _commit(!widget.value),
        onHorizontalDragStart: _onDragStart,
        onHorizontalDragUpdate: _onDragUpdate,
        onHorizontalDragEnd: _onDragEnd,
        child: result,
      );
    } else {
      result = Opacity(opacity: 0.5, child: result);
    }
    return Semantics(
      container: true,
      toggled: widget.value,
      enabled: _enabled,
      onTap: _enabled ? () => _commit(!widget.value) : null,
      child: ExcludeSemantics(child: result),
    );
  }
}
