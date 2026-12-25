import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../../core/motion/dune_spring.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/utils/haptics.dart';

/// Tiket "Sobek untuk membuka" di sampul Rekap bulanan (`sobek`). Gambar
/// tiket diiris per kolom; menyeret ke kanan menyobek irisan satu per satu
/// (melengkung naik lalu jatuh), dan melepas setelah separuh jalan
/// menyelesaikannya. Mengetuk saja juga membuka, untuk yang tidak bisa
/// menyeret. Dengan animasi sistem mati tiket langsung terbuka.
class DuneTearTicket extends StatefulWidget {
  const DuneTearTicket({
    super.key,
    required this.label,
    required this.hint,
    required this.semanticsLabel,
    required this.onTorn,
  });

  /// Tulisan di tiket.
  final String label;

  /// Tulisan di bawah tiket yang tersingkap setelah disobek.
  final String hint;
  final String semanticsLabel;
  final VoidCallback onTorn;

  static const height = 60.0;
  static const _slices = 20;

  @override
  State<DuneTearTicket> createState() => _DuneTearTicketState();
}

class _DuneTearTicketState extends State<DuneTearTicket>
    with SingleTickerProviderStateMixin {
  late final AnimationController _tear = AnimationController.unbounded(
    vsync: this,
  );
  bool _done = false;
  int _lastSlice = 0;

  @override
  void dispose() {
    _tear.dispose();
    super.dispose();
  }

  bool get _reduce => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  void _finish() {
    if (_done) return;
    _done = true;
    AppHaptics.press();
    if (_reduce) {
      _tear.value = 1;
      widget.onTorn();
      return;
    }
    _tear
        .animateWith(
          SpringSimulation(DuneSprings.lentur, _tear.value, 1.0, 1.5),
        )
        .whenComplete(() {
          if (mounted) widget.onTorn();
        });
  }

  void _drag(DragUpdateDetails d, double width) {
    if (_done) return;
    _tear.value = (_tear.value + d.delta.dx / (width * 0.8)).clamp(0.0, 1.0);
    final slice = (_tear.value * DuneTearTicket._slices).floor();
    if (slice != _lastSlice && slice % 3 == 0) AppHaptics.tick();
    _lastSlice = slice;
  }

  void _release(DragEndDetails d) {
    if (_done) return;
    if (_tear.value > 0.45 || d.velocity.pixelsPerSecond.dx > 700) {
      _finish();
    } else if (_reduce) {
      _tear.value = 0;
    } else {
      _tear.animateWith(
        SpringSimulation(DuneSprings.pantul, _tear.value, 0, 0),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.semanticsLabel,
      onTap: _finish,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, box) {
          final width = box.maxWidth;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _finish,
            onHorizontalDragUpdate: (d) => _drag(d, width),
            onHorizontalDragEnd: _release,
            child: SizedBox(
              width: width,
              height: DuneTearTicket.height,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Dasar gelap yang tersingkap.
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        color: const Color(0x99140A04),
                        border: Border.all(color: const Color(0x1FFFE2BA)),
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 18),
                          child: Text(
                            widget.hint,
                            style: TextStyle(
                              fontFamily: DuneTheme.fontFamily,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFFF6E7CC),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  AnimatedBuilder(
                    animation: _tear,
                    builder: (context, _) => _slices(width),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _slices(double width) {
    const n = DuneTearTicket._slices;
    final p = _tear.value;
    final sliceW = width / n;
    final front = p * (n + 3);
    final ticket = _Ticket(label: widget.label, width: width);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        for (var i = 0; i < n; i++)
          () {
            final a = ((front - i) / 3).clamp(0.0, 1.0);
            if (a >= 1) return const SizedBox.shrink();
            final dy = -14 * math.sin(a * math.pi / 2) + 150 * a * a;
            final turn = a * (0.3 + (i % 3) * 0.12) * (i.isEven ? 1 : -1);
            return Positioned(
              left: i * sliceW,
              top: 0,
              width: sliceW + 0.6,
              height: DuneTearTicket.height,
              child: Opacity(
                opacity: (1 - a * a).clamp(0.0, 1.0),
                child: Transform(
                  alignment: Alignment.bottomCenter,
                  transform: Matrix4.identity()
                    ..translateByDouble(0, dy, 0, 1)
                    ..rotateZ(turn),
                  child: ClipRect(
                    child: OverflowBox(
                      alignment: Alignment.topLeft,
                      minWidth: width,
                      maxWidth: width,
                      child: Transform.translate(
                        offset: Offset(-i * sliceW, 0),
                        child: ticket,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }(),
      ],
    );
  }
}

class _Ticket extends StatelessWidget {
  const _Ticket({required this.label, required this.width});

  final String label;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: DuneTearTicket.height,
      child: CustomPaint(
        painter: const _TicketPainter(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 22, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: DuneTheme.fontFamily,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.25,
                    color: Color(0xFF2B1305),
                  ),
                ),
              ),
              const SizedBox(
                width: 35,
                height: 16,
                child: CustomPaint(painter: _ArrowPainter()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Panah panjang di ujung tiket.
class _ArrowPainter extends CustomPainter {
  const _ArrowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF2B1305)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final y = size.height / 2;
    canvas.drawLine(Offset(1, y), Offset(size.width - 1, y), paint);
    canvas.drawPath(
      Path()
        ..moveTo(size.width - 9, y - 7)
        ..lineTo(size.width - 1, y)
        ..lineTo(size.width - 9, y + 7),
      paint,
    );
  }

  @override
  bool shouldRepaint(_ArrowPainter old) => false;
}

/// Badan tiket: gradasi jingga, sudut atas membulat, tepi bawah bergerigi
/// seperti kertas yang disobek, dan garis putus-putus di atasnya.
class _TicketPainter extends CustomPainter {
  const _TicketPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()..moveTo(0, 18);
    path.arcToPoint(const Offset(18, 0), radius: const Radius.circular(18));
    path.lineTo(w - 18, 0);
    path.arcToPoint(Offset(w, 18), radius: const Radius.circular(18));
    path.lineTo(w, h - 5);
    // Tepi sobekan: deret puncak kecil yang tetap (tanpa acak).
    const steps = 46;
    for (var i = steps; i >= 0; i--) {
      final x = w * i / steps;
      final jag = 3.2 * math.sin(i * 2.3) + 1.8 * math.sin(i * 5.1 + 1);
      path.lineTo(x, h - 5 + jag);
    }
    path.close();
    canvas.drawShadow(path, const Color(0xFF000000), 6, false);
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF6C288), Color(0xFFD9822C)],
        ).createShader(Offset.zero & size),
    );
    final dash = Paint()
      ..color = const Color(0x99703610)
      ..strokeWidth = 1.4;
    for (var x = 12.0; x < w - 12; x += 9) {
      canvas.drawLine(Offset(x, h - 12), Offset(x + 5, h - 12), dash);
    }
  }

  @override
  bool shouldRepaint(_TicketPainter old) => false;
}
