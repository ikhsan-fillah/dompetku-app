import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'package:flutter/material.dart';

import '../../theme/dune/dune_tokens.dart';

/// Kartu kaca ringan tanpa blur, aman dipakai di dalam daftar.
class DunePanel extends StatelessWidget {
  const DunePanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 24,
    this.selected = false,
    this.onImage = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool selected;

  /// Panel berdiri di atas gambar: diberi dasar [DuneTokens.onImageBase] di
  /// bawah lapisan terangnya, tanpa blur.
  final bool onImage;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return CustomPaint(
      painter: tokens.isDay
          ? OutsideShadowPainter(radius: radius, shadows: _panelShadows(tokens))
          : null,
      foregroundPainter: _RimPainter(
        color: selected ? tokens.accent : tokens.panelRim,
        radius: radius,
        full: selected,
      ),
      child: _base(
        tokens,
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [tokens.panelTop, tokens.panelBottom],
            ),
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }

  Widget _base(DuneTokens tokens, Widget fill) => !onImage
      ? fill
      : DecoratedBox(
          decoration: BoxDecoration(
            color: tokens.onImageBase,
            borderRadius: BorderRadius.circular(radius),
          ),
          child: fill,
        );

  static List<BoxShadow> _panelShadows(DuneTokens tokens) => [
    BoxShadow(color: tokens.panelRing, spreadRadius: 1),
    BoxShadow(
      color: tokens.shadow.withValues(alpha: 0.4),
      blurRadius: 16,
      spreadRadius: -10,
      offset: const Offset(0, 8),
    ),
  ];
}

/// Bayangan yang hanya jatuh di luar kotak, seperti `box-shadow` di CSS.
/// `BoxShadow` biasa juga menggambar di bawah kotak; untuk kotak tembus
/// pandang atau kaca ([BackdropFilter] ikut memburamkan bayangan itu) hasilnya
/// kotor dan terlalu gelap.
class OutsideShadowPainter extends CustomPainter {
  OutsideShadowPainter({required this.radius, required this.shadows});

  final double radius;
  final List<BoxShadow> shadows;

  @override
  void paint(Canvas canvas, Size size) {
    final box = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final outside = Path.combine(
      PathOperation.difference,
      Path()..addRect(
        Rect.fromLTWH(-2000, -2000, size.width + 4000, size.height + 4000),
      ),
      Path()..addRRect(box),
    );
    canvas.save();
    canvas.clipPath(outside);
    for (final shadow in shadows) {
      final rect = box.outerRect
          .shift(shadow.offset)
          .inflate(shadow.spreadRadius);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          rect,
          Radius.circular(math.max(0, radius + shadow.spreadRadius)),
        ),
        shadow.toPaint(),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(OutsideShadowPainter old) =>
      old.radius != radius || !listEquals(old.shadows, shadows);
}

/// Matriks warna 5×4 (baris-utama, untuk [ColorFilter.matrix]) yang meniru
/// `saturate(s)` lalu `brightness(b)` di CSS prototipe. Bobot luminans sama
/// dengan spesifikasi filter CSS.
List<double> duneGlassMatrix({
  required double saturate,
  required double brightness,
}) {
  const r = 0.2126, g = 0.7152, b = 0.0722;
  final s = saturate;
  final k = brightness;
  return [
    k * (r + (1 - r) * s), k * (g - g * s), k * (b - b * s), 0, 0, //
    k * (r - r * s), k * (g + (1 - g) * s), k * (b - b * s), 0, 0, //
    k * (r - r * s), k * (g - g * s), k * (b + (1 - b) * s), 0, 0, //
    0, 0, 0, 1, 0,
  ];
}

/// Penyaring kaca: blur lalu jenuh dan terang, seperti `backdrop-filter`
/// di prototipe.
ImageFilter duneGlassFilter(DuneTokens tokens) {
  final blur = ImageFilter.blur(
    sigmaX: tokens.glassBlur,
    sigmaY: tokens.glassBlur,
  );
  if (tokens.glassSaturate == 1 && tokens.glassBrightness == 1) return blur;
  return ImageFilter.compose(
    outer: ColorFilter.matrix(
      duneGlassMatrix(
        saturate: tokens.glassSaturate,
        brightness: tokens.glassBrightness,
      ),
    ),
    inner: blur,
  );
}

/// Kaca buram dengan [BackdropFilter]. Mahal di HP lemah: paling banyak dua
/// per halaman dan jangan di dalam daftar yang digulir.
class DuneGlass extends StatelessWidget {
  const DuneGlass({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = 24,
    this.onImage = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  /// Kaca di atas gambar: dasar [DuneTokens.onImageBase] digambar sebagai
  /// lapisan sendiri dan lapisan terangnya utuh. Tanpa ini warna dasar di
  /// `BoxDecoration` yang juga punya `gradient` hanya mengalikan kepekatan
  /// gradasi (di Siang, yang dasarnya bening, isinya jadi tidak tergambar).
  final bool onImage;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final shape = BorderRadius.circular(radius);
    return CustomPaint(
      painter: OutsideShadowPainter(
        radius: radius,
        shadows: [
          if (tokens.isDay) BoxShadow(color: tokens.glassRing, spreadRadius: 1),
          BoxShadow(
            color: tokens.shadow,
            blurRadius: 40,
            spreadRadius: -18,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: shape,
        child: BackdropFilter(
          filter: duneGlassFilter(tokens),
          child: CustomPaint(
            foregroundPainter: _RimPainter(
              color: tokens.glassRim,
              radius: radius,
              innerTop: tokens.glassInnerTop,
              innerBottom: tokens.glassInnerBottom,
            ),
            child: ColoredBox(
              color: onImage ? tokens.onImageBase : const Color(0x00000000),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: onImage ? null : tokens.glassBase,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0, 0.3, 0.66, 1],
                    colors: tokens.glassFill,
                  ),
                ),
                child: Padding(padding: padding, child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tepi kaca: terang di sisi atas lalu memudar, atau penuh saat terpilih.
class _RimPainter extends CustomPainter {
  _RimPainter({
    required this.color,
    required this.radius,
    this.full = false,
    this.innerTop = const Color(0x00000000),
    this.innerBottom = const Color(0x00000000),
  });

  final Color color;
  final double radius;
  final bool full;

  /// Garis 1 piksel di sisi dalam atas dan bawah (kilap dan lekuk kaca).
  final Color innerTop;
  final Color innerBottom;

  @override
  void paint(Canvas canvas, Size size) {
    final width = full ? 2.0 : 1.0;
    final rect = (Offset.zero & size).deflate(width / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    if (full) {
      paint.color = color;
    } else {
      paint.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: const [0, 0.5],
        colors: [
          color,
          color.withValues(alpha: color.a * 0.3),
        ],
      ).createShader(rect);
    }
    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(radius - width / 2),
    );
    canvas.drawRRect(rrect, paint);
    if (innerTop.a > 0 || innerBottom.a > 0) {
      canvas.save();
      canvas.clipRRect(rrect);
      final line = Paint()..strokeWidth = 1;
      final inset = radius * 0.45;
      if (innerTop.a > 0) {
        line.color = innerTop;
        canvas.drawLine(
          Offset(inset, 1.5),
          Offset(size.width - inset, 1.5),
          line,
        );
      }
      if (innerBottom.a > 0) {
        line.color = innerBottom;
        canvas.drawLine(
          Offset(inset, size.height - 1.5),
          Offset(size.width - inset, size.height - 1.5),
          line,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_RimPainter old) =>
      old.color != color ||
      old.radius != radius ||
      old.full != full ||
      old.innerTop != innerTop ||
      old.innerBottom != innerBottom;
}
