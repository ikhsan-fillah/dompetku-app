import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../../core/motion/dune_spring.dart';
import '../../../core/utils/haptics.dart';
import '../models/medal.dart';
import '../models/medal_info.dart';

/// Wajah koin medali: gambar bulat yang diputar pada sumbu tegak dengan
/// perspektif, dan kilap yang bergeser mengikuti kemiringannya. Tidak punya
/// keadaan; sudutnya diberikan dari luar ([DuneCoin] atau korsel).
class DuneCoinFace extends StatelessWidget {
  const DuneCoinFace({
    super.key,
    required this.medal,
    required this.size,
    this.angle = 0,
    this.earned = true,
    this.shine = true,
    this.shineBoost = 0,
    this.shadow = 0,
  });

  final MedalKey medal;

  /// Garis tengah koin, piksel logis.
  final double size;

  /// Putaran pada sumbu tegak, radian. 0 = menghadap penuh.
  final double angle;

  /// Medali yang belum didapat digelapkan.
  final bool earned;

  /// Kilap menyapu mengikuti [angle].
  final bool shine;

  /// Tambahan kilap 0-1 (mis. saat jari menyentuh).
  final double shineBoost;

  /// Kepekatan bayangan di bawah koin, 0 (tanpa) sampai 1.
  final double shadow;

  /// Kilap dan sisi belakang: bila koin dilihat dari belakang (di atas 90
  /// derajat) wajahnya dicerminkan dan digelapkan sedikit.
  @override
  Widget build(BuildContext context) {
    final cosA = math.cos(angle);
    final back = cosA < 0;
    final matrix = Matrix4.identity()
      ..setEntry(3, 2, 0.0011)
      ..rotateY(angle);
    Widget coin = SizedBox.square(
      dimension: size,
      child: Image.asset(
        medal.image,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => const _Blank(),
      ),
    );
    if (!earned) {
      coin = ColorFiltered(
        colorFilter: const ColorFilter.matrix(<double>[
          0.30, 0, 0, 0, 0, //
          0, 0.28, 0, 0, 0,
          0, 0, 0.26, 0, 0,
          0, 0, 0, 0.9, 0,
        ]),
        child: coin,
      );
    }
    if (shine) {
      coin = Stack(
        children: [
          coin,
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _ShinePainter(
                  position: (math.sin(angle) * 0.9).clamp(-1.0, 1.0),
                  strength: (earned ? 0.05 : 0.03) +
                      (earned ? 0.14 : 0.06) *
                          math.min(1.0, math.sin(angle).abs() * 1.6) +
                      shineBoost * 0.25,
                ),
              ),
            ),
          ),
        ],
      );
    }
    if (shadow > 0) {
      coin = DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Color.fromRGBO(0, 0, 0, 0.5 * shadow),
              blurRadius: size * 0.16,
              spreadRadius: -size * 0.03,
              offset: Offset(0, size * 0.07),
            ),
          ],
        ),
        child: coin,
      );
    }
    if (back) coin = Opacity(opacity: 0.92, child: coin);
    return Transform(
      alignment: Alignment.center,
      transform: matrix,
      child: coin,
    );
  }
}

class _Blank extends StatelessWidget {
  const _Blank();

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Pita cahaya miring di dalam lingkaran koin. [position] -1..1 menggeser
/// pita dari kiri ke kanan.
class _ShinePainter extends CustomPainter {
  const _ShinePainter({required this.position, required this.strength});

  final double position;
  final double strength;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.save();
    canvas.clipPath(Path()..addOval(rect.deflate(size.width * 0.02)));
    final center = size.width * (0.5 + position * 0.55);
    final band = size.width * 0.32;
    final shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        const Color(0x00FFF3DC),
        Color.fromRGBO(255, 243, 220, strength),
        const Color(0x00FFF3DC),
      ],
    ).createShader(
      Rect.fromLTWH(center - band, -size.height * 0.2, band * 2, size.height * 1.4),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = shader
        ..blendMode = BlendMode.plus,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ShinePainter old) =>
      old.position != position || old.strength != strength;
}

/// Koin yang bisa diputar dengan jari dan berputar sendiri saat [spinOnShow].
/// Dilepas, koin kembali menghadap dengan pegas berat. Dengan animasi sistem
/// mati koin diam dan langsung menghadap.
class DuneCoin extends StatefulWidget {
  const DuneCoin({
    super.key,
    required this.medal,
    required this.size,
    this.earned = true,
    this.spinOnShow = false,
    this.interactive = true,
    this.onSpinEnd,
  });

  final MedalKey medal;
  final double size;
  final bool earned;

  /// Berputar dua kali sekali saat tampil (target tercapai).
  final bool spinOnShow;

  /// Boleh diputar dengan jari.
  final bool interactive;
  final VoidCallback? onSpinEnd;

  @override
  State<DuneCoin> createState() => DuneCoinState();
}

class DuneCoinState extends State<DuneCoin>
    with SingleTickerProviderStateMixin {
  late final AnimationController _angle = AnimationController.unbounded(
    vsync: this,
  );
  bool _touching = false;

  @override
  void initState() {
    super.initState();
    if (widget.spinOnShow) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) spin();
      });
    }
  }

  @override
  void dispose() {
    _angle.dispose();
    super.dispose();
  }

  bool get _reduce => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// Memutar dua kali penuh lalu berhenti menghadap.
  void spin() {
    if (_reduce) return;
    _angle.value = 0;
    _angle
        .animateWith(
          SpringSimulation(DuneSprings.berat, 0, math.pi * 4, 8),
        )
        .whenComplete(() {
          if (!mounted) return;
          _angle.value = 0;
          widget.onSpinEnd?.call();
        });
  }

  void _drag(DragUpdateDetails d) {
    if (_reduce) return;
    _angle.value += d.delta.dx / (widget.size * 0.45);
  }

  void _release(DragEndDetails d) {
    setState(() => _touching = false);
    final turns = (_angle.value / (2 * math.pi)).round();
    final target = turns * 2 * math.pi;
    if (_reduce) {
      _angle.value = 0;
      return;
    }
    _angle
        .animateWith(
          SpringSimulation(
            DuneSprings.pantul,
            _angle.value,
            target,
            d.velocity.pixelsPerSecond.dx / (widget.size * 0.45),
          ),
        )
        .whenComplete(() {
          if (mounted) _angle.value = 0;
        });
  }

  @override
  Widget build(BuildContext context) {
    Widget coin = AnimatedBuilder(
      animation: _angle,
      builder: (context, _) => DuneCoinFace(
        medal: widget.medal,
        size: widget.size,
        angle: _angle.value,
        earned: widget.earned,
        shineBoost: _touching ? 1 : 0,
      ),
    );
    if (widget.interactive) {
      coin = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (_) {
          setState(() => _touching = true);
          _angle.stop();
          AppHaptics.lift();
        },
        onHorizontalDragUpdate: _drag,
        onHorizontalDragEnd: _release,
        onHorizontalDragCancel: () => setState(() => _touching = false),
        child: coin,
      );
    }
    return coin;
  }
}
