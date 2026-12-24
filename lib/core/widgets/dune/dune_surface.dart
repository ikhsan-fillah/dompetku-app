import 'dart:ui';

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
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    return CustomPaint(
      foregroundPainter: _RimPainter(
        color: selected ? tokens.accent : tokens.panelRim,
        radius: radius,
        full: selected,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          boxShadow: tokens.isDay
              ? [
                  BoxShadow(color: tokens.panelRing, spreadRadius: 1),
                  BoxShadow(
                    color: tokens.shadow.withValues(alpha: 0.4),
                    blurRadius: 16,
                    spreadRadius: -10,
                    offset: const Offset(0, 8),
                  ),
                ]
              : null,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [tokens.panelTop, tokens.panelBottom],
          ),
        ),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Kaca buram dengan [BackdropFilter]. Mahal di HP lemah: paling banyak dua
/// per halaman dan jangan di dalam daftar yang digulir.
class DuneGlass extends StatelessWidget {
  const DuneGlass({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = 24,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final shape = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        boxShadow: [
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
          filter: ImageFilter.blur(
            sigmaX: tokens.glassBlur,
            sigmaY: tokens.glassBlur,
          ),
          child: CustomPaint(
            foregroundPainter: _RimPainter(
              color: tokens.glassRim,
              radius: radius,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: tokens.glassBase,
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
    );
  }
}

/// Tepi kaca: terang di sisi atas lalu memudar, atau penuh saat terpilih.
class _RimPainter extends CustomPainter {
  _RimPainter({required this.color, required this.radius, this.full = false});

  final Color color;
  final double radius;
  final bool full;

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
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(radius - width / 2)),
      paint,
    );
  }

  @override
  bool shouldRepaint(_RimPainter old) =>
      old.color != color || old.radius != radius || old.full != full;
}
