import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../theme/dune/dune_icons.dart';
import '../../theme/dune/dune_theme.dart';
import '../../theme/dune/dune_tokens.dart';
import '../fab_hold_menu.dart';

/// Jari-jari tetes pilihan dan jarak busurnya dari pusat tombol tambah.
abstract final class DuneFabMenuLayout {
  static const double dropRadius = 29;
  static const double arcRadius = 152;
  static const double stepDegrees = 45;
  static const Size cell = Size(96, 104);
}

/// Pusat tiap tetes: empat tetes membelah dari tombol di busur, 45 derajat
/// satu sama lain, simetris di atas tombol. Item pertama paling kiri.
List<Offset> duneFabMenuCenters({
  required Offset fabCenter,
  required int count,
}) {
  final start = 90 + (count - 1) / 2 * DuneFabMenuLayout.stepDegrees;
  return [
    for (var i = 0; i < count; i++)
      () {
        final angle =
            (start - i * DuneFabMenuLayout.stepDegrees) * math.pi / 180;
        return Offset(
          fabCenter.dx + math.cos(angle) * DuneFabMenuLayout.arcRadius,
          fabCenter.dy - math.sin(angle) * DuneFabMenuLayout.arcRadius,
        );
      }(),
  ];
}

/// Daerah sentuh tiap tetes: lingkaran ditambah namanya di bawah.
List<Rect> duneFabMenuRects({required Offset fabCenter, required int count}) =>
    [
      for (final c in duneFabMenuCenters(fabCenter: fabCenter, count: count))
        Rect.fromCenter(
          center: c.translate(0, 17),
          width: DuneFabMenuLayout.cell.width,
          height: DuneFabMenuLayout.cell.height,
        ),
    ];

/// Lapisan menu tahan-geser bergaya Dune (W12): halaman di belakang gelap dan
/// buram, empat tetes membelah dari tombol dengan jembatan cair yang putus.
class DuneFabMenuLayer extends StatelessWidget {
  const DuneFabMenuLayer({
    super.key,
    required this.items,
    required this.fabCenter,
    required this.hover,
    required this.reduce,
  });

  final List<FabMenuItem> items;
  final Offset fabCenter;
  final ValueNotifier<int?> hover;
  final bool reduce;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final centers = duneFabMenuCenters(
      fabCenter: fabCenter,
      count: items.length,
    );
    final duration = reduce
        ? Duration.zero
        : Duration(milliseconds: 380 + 30 * items.length);
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: duration,
        curve: Curves.linear,
        builder: (context, clock, _) {
          final fade = Curves.easeOut.transform(math.min(1, clock * 2.4));
          return Stack(
            children: [
              // Redup sampai di atas bilah navigasi; bilah dan tombolnya
              // tetap terang seperti di prototipe.
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: fabCenter.dy - 8,
                // BackdropFilter tidak memotong dirinya sendiri.
                child: ClipRect(
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(
                      sigmaX: 7 * fade,
                      sigmaY: 7 * fade,
                    ),
                    child: ColoredBox(
                      color:
                          (tokens.isDay
                                  ? const Color(0xFFF3E4CB)
                                  : const Color(0xFF100804))
                              .withValues(
                                alpha: (tokens.isDay ? 0.66 : 0.78) * fade,
                              ),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: CustomPaint(
                  painter: _GuidePainter(
                    fabCenter: fabCenter,
                    accent: tokens.accent,
                    ink: tokens.isDay
                        ? const Color(0xFF8A5A2B)
                        : const Color(0xFFFFE2BA),
                    progress: fade,
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: fabCenter.dy - 238 - 12,
                child: Opacity(
                  opacity: fade,
                  child: Text(
                    'Geser ke pilihan, lalu lepas'.tr,
                    textAlign: TextAlign.center,
                    style: DuneText.body(
                      context,
                      size: 15,
                      weight: FontWeight.w400,
                      color: tokens.isDay
                          ? const Color(0xFF432E1E)
                          : const Color(0xFFD9C2A2),
                      height: 1.5,
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: CustomPaint(
                  painter: _DripPainter(
                    fabCenter: fabCenter,
                    centers: centers,
                    clock: clock,
                    count: items.length,
                    color: tokens.accent,
                    reduce: reduce,
                  ),
                ),
              ),
              Positioned(
                left: fabCenter.dx - 33,
                top: fabCenter.dy - 33,
                width: 66,
                height: 66,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFFFC482), Color(0xFFE8862F)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: tokens.accent.withValues(alpha: 0.45),
                        blurRadius: 24,
                      ),
                    ],
                  ),
                  child: const Icon(
                    DuneIcons.tutup,
                    size: 30,
                    color: Color(0xFF1A0F08),
                  ),
                ),
              ),
              for (var i = 0; i < items.length; i++)
                _Drop(
                  item: items[i],
                  index: i,
                  fabCenter: fabCenter,
                  target: centers[i],
                  clock: clock,
                  count: items.length,
                  hover: hover,
                  reduce: reduce,
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Seberapa jauh tetes ke-[index] sudah bergerak: 0 di tombol, 1 di tempatnya,
/// sedikit lewat lalu kembali (pegas pantul). Tetes dekat kanan muncul dulu.
double _dropProgress(double clock, int index, int count) {
  final order = count - 1 - index;
  final start = 30 * order / (380 + 30 * count);
  final span = 380 / (380 + 30 * count);
  final t = ((clock - start) / span).clamp(0.0, 1.0);
  return Curves.easeOutBack.transform(t);
}

class _Drop extends StatelessWidget {
  const _Drop({
    required this.item,
    required this.index,
    required this.fabCenter,
    required this.target,
    required this.clock,
    required this.count,
    required this.hover,
    required this.reduce,
  });

  final FabMenuItem item;
  final int index;
  final Offset fabCenter;
  final Offset target;
  final double clock;
  final int count;
  final ValueNotifier<int?> hover;
  final bool reduce;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final p = reduce ? 1.0 : _dropProgress(clock, index, count);
    final center = Offset.lerp(fabCenter, target, p)!;
    const r = DuneFabMenuLayout.dropRadius;
    return Positioned(
      left: center.dx - DuneFabMenuLayout.cell.width / 2,
      top: center.dy - r - 8,
      width: DuneFabMenuLayout.cell.width,
      child: Opacity(
        opacity: p.clamp(0.0, 1.0),
        child: ValueListenableBuilder<int?>(
          valueListenable: hover,
          builder: (context, value, _) {
            final active = value == index;
            return AnimatedScale(
              duration: reduce
                  ? Duration.zero
                  : const Duration(milliseconds: 140),
              scale: active ? 1.12 : 1,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 8),
                  Container(
                    width: r * 2,
                    height: r * 2,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: active
                          ? const Color(0xFFF29A4A)
                          : tokens.isDay
                          ? const Color(0xFFFFF8EC).withValues(alpha: 0.78)
                          : const Color(0xFF1F120B).withValues(alpha: 0.7),
                      border: Border.all(
                        color: active
                            ? const Color(0xFFF29A4A)
                            : (tokens.isDay
                                      ? const Color(0xFFFFFFFF)
                                      : const Color(0xFFFFE2BA))
                                  .withValues(alpha: tokens.isDay ? 0.9 : 0.28),
                      ),
                      boxShadow: active
                          ? [
                              BoxShadow(
                                color: const Color(
                                  0xFFF29A4A,
                                ).withValues(alpha: 0.5),
                                blurRadius: 22,
                              ),
                            ]
                          : null,
                    ),
                    child: Icon(
                      item.icon,
                      size: 28,
                      color: active
                          ? const Color(0xFF1A0F08)
                          : tokens.isDay
                          ? const Color(0xFF2B1D14)
                          : const Color(0xFFF1E6D2),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.label,
                    maxLines: 1,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.visible,
                    softWrap: false,
                    style: DuneText.body(
                      context,
                      size: 13,
                      weight: FontWeight.w700,
                      color: active
                          ? (tokens.isDay
                                ? const Color(0xFF8A3E08)
                                : tokens.accent)
                          : tokens.isDay
                          ? const Color(0xFF2B1D14)
                          : const Color(0xFFFFF4E6),
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Cincin tipis dan busur putus-putus tempat tetes berhenti.
class _GuidePainter extends CustomPainter {
  _GuidePainter({
    required this.fabCenter,
    required this.accent,
    required this.ink,
    required this.progress,
  });

  final Offset fabCenter;
  final Color accent;
  final Color ink;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = ink.withValues(alpha: 0.2 * progress);
    canvas.drawCircle(fabCenter, 197, ring);
    // Dari sedikit di bawah tetes kiri sampai sedikit di bawah tetes kanan,
    // berupa titik-titik kecil.
    const sweepStart = 190.5 * math.pi / 180;
    const total = 159 * math.pi / 180;
    const dots = 56;
    final dot = Paint()..color = accent.withValues(alpha: 0.6 * progress);
    for (var i = 0; i <= dots; i++) {
      final angle = sweepStart + total * i / dots;
      canvas.drawCircle(
        fabCenter +
            Offset(math.cos(angle), math.sin(angle)) *
                DuneFabMenuLayout.arcRadius,
        1.1,
        dot,
      );
    }
  }

  @override
  bool shouldRepaint(_GuidePainter old) =>
      old.fabCenter != fabCenter || old.progress != progress;
}

/// Jembatan cair dari tombol ke tiap tetes: menipis di tengah lalu putus.
class _DripPainter extends CustomPainter {
  _DripPainter({
    required this.fabCenter,
    required this.centers,
    required this.clock,
    required this.count,
    required this.color,
    required this.reduce,
  });

  final Offset fabCenter;
  final List<Offset> centers;
  final double clock;
  final int count;
  final Color color;
  final bool reduce;

  @override
  void paint(Canvas canvas, Size size) {
    if (reduce) return;
    for (var i = 0; i < centers.length; i++) {
      final order = count - 1 - i;
      final start = 30 * order / (380 + 30 * count);
      final span = 380 / (380 + 30 * count);
      final t = ((clock - start) / span).clamp(0.0, 1.0);
      // Jembatan hanya ada saat tetes masih dekat; putus di sekitar 0,55.
      if (t <= 0 || t >= 0.62) continue;
      final head = Offset.lerp(
        fabCenter,
        centers[i],
        Curves.easeOut.transform(t),
      )!;
      final axis = head - fabCenter;
      final length = axis.distance;
      if (length < 1) continue;
      final dir = axis / length;
      final normal = Offset(-dir.dy, dir.dx);
      const rFab = 26.0;
      const rDrop = 24.0;
      final waist = (1 - t / 0.62).clamp(0.0, 1.0);
      final a = fabCenter + dir * rFab;
      final b = head - dir * rDrop;
      final mid = Offset.lerp(a, b, 0.5)!;
      final wFab = rFab * 0.9;
      final wDrop = rDrop * 0.9 * (0.5 + 0.5 * waist);
      final wMid = 3 + 9 * waist;
      final path = Path()
        ..moveTo(a.dx + normal.dx * wFab, a.dy + normal.dy * wFab)
        ..quadraticBezierTo(
          mid.dx + normal.dx * wMid,
          mid.dy + normal.dy * wMid,
          b.dx + normal.dx * wDrop,
          b.dy + normal.dy * wDrop,
        )
        ..lineTo(b.dx - normal.dx * wDrop, b.dy - normal.dy * wDrop)
        ..quadraticBezierTo(
          mid.dx - normal.dx * wMid,
          mid.dy - normal.dy * wMid,
          a.dx - normal.dx * wFab,
          a.dy - normal.dy * wFab,
        )
        ..close();
      canvas.drawPath(
        path,
        Paint()..color = color.withValues(alpha: 0.55 * waist + 0.1),
      );
    }
  }

  @override
  bool shouldRepaint(_DripPainter old) => old.clock != clock;
}
