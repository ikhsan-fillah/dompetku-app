import 'package:flutter/material.dart';

/// Tulisan DUNE garis emas di gerbang Beranda. Hiasan, tidak dibacakan.
class DuneMark extends StatelessWidget {
  const DuneMark({super.key, this.width = 164});

  final double width;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size(width, width * 0.22),
      painter: const _MarkPainter(),
    ),
  );
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter();

  static const _bounds = Rect.fromLTWH(0, 0, 200, 44);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / _bounds.width);
    const arc = Radius.circular(14);
    final letters = Path()
      // D
      ..moveTo(4, 8)
      ..lineTo(20, 8)
      ..arcToPoint(const Offset(20, 36), radius: arc)
      ..lineTo(4, 36)
      // U
      ..moveTo(56, 7)
      ..lineTo(56, 22)
      ..arcToPoint(const Offset(84, 22), radius: arc, clockwise: false)
      ..lineTo(84, 7)
      // N
      ..moveTo(108, 37)
      ..lineTo(108, 22)
      ..arcToPoint(const Offset(136, 22), radius: arc)
      ..lineTo(136, 37)
      // E
      ..moveTo(192, 8)
      ..lineTo(176, 8)
      ..arcToPoint(const Offset(176, 36), radius: arc, clockwise: false)
      ..lineTo(192, 36);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.4;
    canvas
      ..drawPath(
        letters,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.4
          ..color = const Color(0xCC000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      )
      ..drawPath(
        letters,
        stroke
          ..shader = const LinearGradient(
            stops: [0, 0.55, 1],
            colors: [Color(0xFFC98F4E), Color(0xFFF4DDB4), Color(0xFFFFF3D8)],
          ).createShader(_bounds),
      );
    // Kilau di huruf E.
    const flare = RadialGradient(
      stops: [0, 0.25, 1],
      colors: [Color(0xFFFFF6DC), Color(0xCCFFC772), Color(0x00FF9A3C)],
    );
    const unit = Rect.fromLTRB(-1, -1, 1, 1);
    for (final (center, radius) in const [
      (Offset(184, 22), Size(40, 2.2)),
      (Offset(180, 22), Size(9, 9)),
    ]) {
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..scale(radius.width, radius.height)
        ..drawOval(unit, Paint()..shader = flare.createShader(unit))
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_MarkPainter old) => false;
}
