import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/utils/haptics.dart';
import '../models/medal.dart';
import '../models/medal_info.dart';
import 'dune_coin.dart';

/// Perayaan medali baru bertema Dune (W19): koin berputar dua kali, 56
/// percik jingga sekali, getaran kuat, dan ketukan mana saja menutupnya.
/// Bila beberapa medali datang bersamaan hanya satu dirayakan; sisanya
/// disebut dan menunggu di halaman Medali.
abstract final class DuneMedalCelebration {
  static bool _showing = false;

  /// False bila tidak ada navigator untuk memasang lapisannya.
  static bool show(List<MedalKey> fresh) {
    final context = Get.overlayContext ?? Get.context;
    if (context == null || fresh.isEmpty || _showing) return false;
    final navigator = Navigator.maybeOf(context, rootNavigator: true);
    if (navigator == null) return false;
    _showing = true;
    navigator
        .push<void>(
          PageRouteBuilder<void>(
            opaque: false,
            barrierColor: Colors.transparent,
            transitionDuration: const Duration(milliseconds: 320),
            reverseTransitionDuration: const Duration(milliseconds: 220),
            pageBuilder: (context, _, _) =>
                _CelebrationPage(medal: fresh.first, others: fresh.length - 1),
            transitionsBuilder: (context, animation, _, child) =>
                FadeTransition(opacity: animation, child: child),
          ),
        )
        .whenComplete(() => _showing = false);
    return true;
  }
}

class _CelebrationPage extends StatefulWidget {
  const _CelebrationPage({required this.medal, required this.others});

  final MedalKey medal;
  final int others;

  @override
  State<_CelebrationPage> createState() => _CelebrationPageState();
}

class _CelebrationPageState extends State<_CelebrationPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sparks = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  late final List<_Spark> _list = _Spark.generate(56, widget.medal.index);

  @override
  void initState() {
    super.initState();
    AppHaptics.press();
    Future<void>.delayed(const Duration(milliseconds: 140), AppHaptics.success);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!(MediaQuery.maybeDisableAnimationsOf(context) ?? false) &&
        !_sparks.isAnimating &&
        _sparks.value == 0) {
      _sparks.forward();
    }
  }

  @override
  void dispose() {
    _sparks.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final style = TextStyle(
      fontFamily: DuneTheme.fontFamily,
      color: const Color(0xFFF1E6D2),
    );
    final name = widget.medal.duneName.tr;
    return Semantics(
      button: true,
      label: 'Medali baru: @name. Ketuk untuk menutup.'.trParams({
        'name': name,
      }),
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.of(context).maybePop(),
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: Color(0xE6140A04)),
              IgnorePointer(
                child: AnimatedBuilder(
                  animation: _sparks,
                  builder: (context, _) => CustomPaint(
                    painter: _SparkPainter(
                      list: _list,
                      t: _sparks.value,
                      origin: Offset(mq.size.width / 2, mq.size.height * 0.4),
                    ),
                  ),
                ),
              ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Medali baru'.tr,
                      style: style.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: const Color(0xFFFFC47C),
                      ),
                    ),
                    const SizedBox(height: 22),
                    DuneCoin(medal: widget.medal, size: 230, spinOnShow: true),
                    const SizedBox(height: 26),
                    Text(
                      name,
                      textAlign: TextAlign.center,
                      style: style.copyWith(
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 40),
                      child: Text(
                        widget.medal.duneRequirement.tr,
                        textAlign: TextAlign.center,
                        style: style.copyWith(
                          fontSize: 15,
                          color: const Color(0xFFD9C2A2),
                        ),
                      ),
                    ),
                    if (widget.others > 0) ...[
                      const SizedBox(height: 14),
                      Text(
                        'dan @count lainnya di halaman Medali'.trParams({
                          'count': '${widget.others}',
                        }),
                        style: style.copyWith(
                          fontSize: 13,
                          color: const Color(0xFFD9C2A2),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: mq.padding.bottom + 36,
                child: Text(
                  'Ketuk untuk lanjut'.tr,
                  textAlign: TextAlign.center,
                  style: style.copyWith(
                    fontSize: 13,
                    color: const Color(0xFFD9C2A2).withValues(alpha: 0.8),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Spark {
  const _Spark(this.angle, this.speed, this.size, this.delay, this.hue);

  final double angle;
  final double speed;
  final double size;
  final double delay;
  final double hue;

  /// Percik yang sama untuk medali yang sama (deterministik).
  static List<_Spark> generate(int count, int seed) {
    final rand = math.Random(seed * 97 + 11);
    return [
      for (var i = 0; i < count; i++)
        _Spark(
          rand.nextDouble() * 2 * math.pi,
          120 + rand.nextDouble() * 220,
          2 + rand.nextDouble() * 3.5,
          rand.nextDouble() * 0.18,
          rand.nextDouble(),
        ),
    ];
  }
}

class _SparkPainter extends CustomPainter {
  const _SparkPainter({
    required this.list,
    required this.t,
    required this.origin,
  });

  final List<_Spark> list;
  final double t;
  final Offset origin;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    for (final s in list) {
      final p = ((t - s.delay) / (1 - s.delay)).clamp(0.0, 1.0);
      if (p <= 0) continue;
      final ease = 1 - math.pow(1 - p, 3).toDouble();
      final dx = math.cos(s.angle) * s.speed * ease;
      final dy = math.sin(s.angle) * s.speed * ease + 90 * p * p;
      final alpha = (1 - p).clamp(0.0, 1.0);
      final color = Color.lerp(
        const Color(0xFFFFC47C),
        const Color(0xFFFF8A3A),
        s.hue,
      )!;
      canvas.drawCircle(
        origin + Offset(dx, dy),
        s.size * (1 - 0.4 * p),
        Paint()..color = color.withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(_SparkPainter old) => old.t != t;
}
