import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:get/get.dart';

import '../../../core/motion/dune_spring.dart';
import '../../../core/utils/haptics.dart';
import '../models/medal.dart';
import '../models/medal_info.dart';
import 'dune_coin.dart';

/// Korsel medali: yang terpilih besar dan menghadap, tetangganya mengecil
/// dan menyerong ke arah tengah (letak dan sudut dari prototipe, bingkai 390).
/// Geser dengan jari, ketuk koin samping untuk memilihnya, ketuk koin tengah
/// untuk memutarnya. Dengan animasi sistem mati, pindah tanpa putaran.
class DuneMedalCarousel extends StatefulWidget {
  const DuneMedalCarousel({
    super.key,
    required this.medals,
    required this.earned,
    required this.index,
    required this.onChanged,
  });

  final List<MedalKey> medals;
  final Set<MedalKey> earned;
  final int index;
  final ValueChanged<int> onChanged;

  /// Tinggi bidang koin tengah.
  static const height = 200.0;

  // Jarak dari koin tengah ke tetangga ke-0, 1, 2, 3 (piksel pada bingkai 390),
  // skala garis tengahnya, dan sudut putarnya (radian).
  static const _dx = [0.0, 132.0, 218.0, 262.0];
  static const _scale = [1.0, 0.81, 0.55, 0.40];
  static const _angle = [0.0, 0.68, 0.96, 1.1];

  @override
  State<DuneMedalCarousel> createState() => _DuneMedalCarouselState();
}

class _DuneMedalCarouselState extends State<DuneMedalCarousel>
    with TickerProviderStateMixin {
  late final AnimationController _pos = AnimationController.unbounded(
    vsync: this,
    value: widget.index.toDouble(),
  );
  late final AnimationController _spin = AnimationController.unbounded(
    vsync: this,
  );
  late int _shown = widget.index;

  bool get _reduce => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  @override
  void initState() {
    super.initState();
    _pos.addListener(_tickIndex);
  }

  @override
  void didUpdateWidget(DuneMedalCarousel old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index && widget.index != _shown) {
      _settle(widget.index.toDouble(), 0);
    }
  }

  @override
  void dispose() {
    _pos.dispose();
    _spin.dispose();
    super.dispose();
  }

  int get _nearest =>
      _pos.value.round().clamp(0, widget.medals.length - 1).toInt();

  void _tickIndex() {
    final near = _nearest;
    if (near != _shown) {
      _shown = near;
      AppHaptics.tick();
      widget.onChanged(near);
    }
  }

  void _settle(double target, double velocity) {
    if (_reduce) {
      _pos.value = target;
      return;
    }
    _pos.animateWith(
      SpringSimulation(DuneSprings.lentur, _pos.value, target, velocity),
    );
  }

  void _drag(DragUpdateDetails d) {
    final max = widget.medals.length - 1.0;
    var next = _pos.value - d.delta.dx / 132;
    // Melewati ujung terasa berat.
    if (next < 0) next = _pos.value - d.delta.dx / 132 / 3;
    if (next > max) next = _pos.value - d.delta.dx / 132 / 3;
    _pos.value = next;
  }

  void _release(DragEndDetails d) {
    final v = -d.velocity.pixelsPerSecond.dx / 132;
    final projected = _pos.value + v * 0.12;
    final target = projected.round().clamp(0, widget.medals.length - 1);
    _settle(target.toDouble(), v);
  }

  void _tapCoin(int i) {
    if (i == _nearest) {
      if (_reduce) return;
      _spin.value = 0;
      _spin.animateWith(
        SpringSimulation(DuneSprings.berat, 0, math.pi * 2, 6),
      );
      AppHaptics.lift();
    } else {
      _settle(i.toDouble(), 0);
    }
  }

  double _lerp(List<double> table, double d) {
    final c = d.clamp(0.0, table.length - 1.0);
    final i = c.floor();
    if (i >= table.length - 1) return table.last;
    return table[i] + (table[i + 1] - table[i]) * (c - i);
  }

  @override
  Widget build(BuildContext context) {
    final names = widget.medals[_nearest];
    return Semantics(
      container: true,
      label: '${(names.duneName).tr}. ${names.requirement.tr}',
      onScrollLeft: _nearest < widget.medals.length - 1
          ? () => _settle(_nearest + 1.0, 0)
          : null,
      onScrollRight: _nearest > 0 ? () => _settle(_nearest - 1.0, 0) : null,
      child: LayoutBuilder(
        builder: (context, box) {
          final k = box.maxWidth / 390;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: (_) => _pos.stop(),
            onHorizontalDragUpdate: _drag,
            onHorizontalDragEnd: _release,
            child: SizedBox(
              height: DuneMedalCarousel.height,
              child: AnimatedBuilder(
                animation: Listenable.merge([_pos, _spin]),
                builder: (context, _) {
                  final order = [
                    for (var i = 0; i < widget.medals.length; i++)
                      if ((i - _pos.value).abs() < 3.4) i,
                  ]..sort(
                      (a, b) => (b - _pos.value).abs().compareTo(
                        (a - _pos.value).abs(),
                      ),
                    );
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (final i in order)
                        _coin(i, k, box.maxWidth / 2),
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _coin(int i, double k, double mid) {
    final signed = i - _pos.value;
    final d = signed.abs();
    final size = 200 * _lerp(DuneMedalCarousel._scale, d) * k;
    final cx = mid + signed.sign * _lerp(DuneMedalCarousel._dx, d) * k;
    // Koin kiri menghadap ke kanan, koin kanan ke kiri.
    var angle = signed.sign * _lerp(DuneMedalCarousel._angle, d);
    if (d < 0.5 && i == _nearest) angle += _spin.value;
    final medal = widget.medals[i];
    return Positioned(
      left: cx - size / 2,
      top: (DuneMedalCarousel.height * k - size) / 2,
      width: size,
      height: size,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _tapCoin(i),
        child: DuneCoinFace(
          key: ValueKey(medal),
          medal: medal,
          size: size,
          angle: angle,
          earned: widget.earned.contains(medal),
          shadow: 1,
        ),
      ),
    );
  }
}
