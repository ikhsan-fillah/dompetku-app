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

  /// Bayangan kaca ringan Siang dan cincin luarnya.
  static List<BoxShadow> panelShadows(DuneTokens tokens) => [
    BoxShadow(color: tokens.panelRing, spreadRadius: 1),
    BoxShadow(
      color: tokens.shadow.withValues(alpha: 0.4),
      blurRadius: 16,
      spreadRadius: -10,
      offset: const Offset(0, 8),
    ),
  ];

  @override
  Widget build(BuildContext context) => DuneThinGlass(
    radius: radius,
    selected: selected,
    onImage: onImage,
    child: Padding(padding: padding, child: child),
  );
}

/// Kaca ringan tanpa blur: satu resep untuk panel, tombol bulat, pintasan,
/// chip tidak terpilih, ubin, bilah, dan isian. Lapisannya dari bawah: dasar
/// (sendiri, supaya tidak hilang tertimpa gradasi), gradasi, warna pilihan,
/// isi, lalu tepi rata 1 px yang lebih terang di atas.
class DuneThinGlass extends StatelessWidget {
  const DuneThinGlass({
    super.key,
    required this.child,
    this.radius = 24,
    this.selected = false,
    this.onImage = false,
    this.base,
    this.tint,
    this.rim,
    this.rimWidth = 2,
    this.edgeProgress = 1,
    this.shadow = true,
  });

  final Widget child;

  /// Radius sudut; lebih besar dari setengah tinggi berarti kapsul.
  final double radius;

  /// Tepi penuh warna aksen.
  final bool selected;

  /// Siang: diberi dasar [DuneTokens.onImageBase] di atas gambar. Malam
  /// selalu berdasar gelap.
  final bool onImage;

  /// Pengganti dasar untuk kaca yang melayang di atas teks dan harus pekat.
  final Color? base;

  /// Warna pilihan di atas gradasi, di bawah isi.
  final Color? tint;

  /// Tepi satu warna (terpilih, galat) sebagai ganti tepi resep.
  final Color? rim;
  final double rimWidth;

  /// 0..1: bagian tepi yang tergambar (chip yang dilepas menggambar dirinya).
  final double edgeProgress;

  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final shape = BorderRadius.circular(radius);
    return CustomPaint(
      painter: shadow
          ? OutsideShadowPainter(
              radius: radius,
              shadows: tokens.isDay
                  ? DunePanel.panelShadows(tokens)
                  : const [
                      BoxShadow(
                        color: Color(0xCC000000),
                        blurRadius: 30,
                        spreadRadius: -20,
                        offset: Offset(0, 16),
                      ),
                    ],
            )
          : null,
      foregroundPainter: DuneEdgePainter(
        radius: radius,
        isDay: tokens.isDay,
        rim: selected ? tokens.accent : rim,
        rimWidth: rimWidth,
        progress: edgeProgress,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: shape,
          color:
              base ??
              (tokens.isDay
                  ? (onImage ? tokens.onImageBase : null)
                  : const Color(0x9E1F120B)),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: shape,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: tokens.isDay
                  ? [tokens.panelTop, tokens.panelBottom]
                  : const [Color(0x21FFE2BA), Color(0x0DFFE2BA)],
            ),
          ),
          child: tint == null
              ? child
              : DecoratedBox(
                  decoration: BoxDecoration(borderRadius: shape, color: tint),
                  child: child,
                ),
        ),
      ),
    );
  }
}

/// Tepi kaca: cincin rata sekeliling dengan sisi atas lebih terang. Di Siang
/// putih, ditambah bayang cokelat di dalam bawah.
class DuneEdgePainter extends CustomPainter {
  const DuneEdgePainter({
    required this.radius,
    required this.isDay,
    this.strong = false,
    this.rim,
    this.rimWidth = 2,
    this.progress = 1,
  });

  final double radius;
  final bool isDay;

  /// Tepi kaca besar ([DuneGlass]).
  final bool strong;
  final Color? rim;
  final double rimWidth;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || size.isEmpty) return;
    final box = Offset.zero & size;
    final shape = RRect.fromRectAndRadius(box, Radius.circular(radius));
    final solid = rim;
    final width = solid != null ? rimWidth : (isDay ? 1.5 : 1.0);
    final line = shape.deflate(width / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    if (solid != null) {
      paint.color = solid;
    } else {
      final top = isDay
          ? Color.fromRGBO(255, 255, 255, strong ? 0.98 : 0.95)
          : Color.fromRGBO(255, 244, 226, strong ? 0.62 : 0.46);
      final side = isDay
          ? Color.fromRGBO(255, 255, 255, strong ? 0.8 : 0.55)
          : Color.fromRGBO(255, 226, 186, strong ? 0.34 : 0.24);
      if (isDay) {
        canvas.save();
        canvas.clipRRect(shape);
        final height = math.min(22.0, size.height * 0.4);
        final lip = Rect.fromLTWH(0, size.height - height, size.width, height);
        canvas.drawRect(
          lip,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0x0096561E),
                Color.fromRGBO(150, 86, 30, strong ? 0.26 : 0.2),
              ],
            ).createShader(lip),
        );
        canvas.restore();
      }
      paint.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: [0, (18 / size.height).clamp(0.12, 0.5), 1],
        colors: [top, side, side],
      ).createShader(box);
    }
    if (progress >= 1) {
      canvas.drawRRect(line, paint);
      return;
    }
    final path = Path()..addRRect(line);
    for (final metric in path.computeMetrics()) {
      canvas.drawPath(metric.extractPath(0, metric.length * progress), paint);
    }
  }

  @override
  bool shouldRepaint(DuneEdgePainter old) =>
      old.radius != radius ||
      old.isDay != isDay ||
      old.strong != strong ||
      old.rim != rim ||
      old.rimWidth != rimWidth ||
      old.progress != progress;
}

// Untuk bidang pekat (lembar, dialog, toast, menu) dan kontrol yang tidak bisa
// dibungkus kaca: angka kacanya tetap dari satu tempat.

/// Warna atas bidang pekat Dune.
Color duneOpaqueTop(DuneTokens t) => Color.alphaBlend(t.glassTop, t.background);

/// Garis tepi satu warna bergaya kaca ringan.
Color duneEdgeColor(DuneTokens t) =>
    t.isDay ? const Color(0x52784A1E) : const Color(0x3DFFE2BA);

/// Garis atas lembar yang menempel di bawah layar.
Color duneTopEdge(DuneTokens t) =>
    t.isDay ? const Color(0xF2FFFFFF) : const Color(0x75FFF4E2);

/// Ibu jari sakelar pilihan (bukan kaca).
Color duneThumb(DuneTokens t) => t.isDay ? const Color(0xF2FFFFFF) : t.glassTop;

/// Isian kolom teks: dasar dan gradasi kaca ringan dilebur jadi satu warna.
Color duneFieldFill(DuneTokens t) => t.isDay
    ? t.panelTop
    : Color.alphaBlend(const Color(0x17FFE2BA), const Color(0x9E1F120B));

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
      // Kotak kecil habis oleh spread negatif: tidak ada bayangan.
      if (rect.width <= 0 || rect.height <= 0) continue;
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
    this.sandFade = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  /// Siang di atas gambar: diberi dasar [DuneTokens.onImageBase]. Malam selalu
  /// berdasar [DuneTokens.glassBase]. Dasar digambar sebagai lapisan sendiri:
  /// warna di `BoxDecoration` yang juga punya `gradient` hilang.
  final bool onImage;

  /// Siang: lebih putih di atas, menyerap pasir di bawah (kartu draf).
  final bool sandFade;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final shape = BorderRadius.circular(radius);
    Widget body = Padding(padding: padding, child: child);
    if (sandFade && tokens.isDay) {
      final white = tokens.glassFill.first;
      body = DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0, 0.55, 1],
            colors: [
              white.withValues(alpha: 0.9),
              white.withValues(alpha: 0.55),
              white.withValues(alpha: 0.2),
            ],
          ),
        ),
        child: body,
      );
    }
    return CustomPaint(
      painter: OutsideShadowPainter(
        radius: radius,
        shadows: [
          BoxShadow(
            color: tokens.isDay ? tokens.glassRing : const Color(0x47000000),
            spreadRadius: 1,
          ),
          BoxShadow(
            color: tokens.shadow,
            blurRadius: 40,
            spreadRadius: tokens.isDay ? -18 : -14,
            offset: Offset(0, tokens.isDay ? 18 : 20),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: shape,
        child: BackdropFilter(
          filter: duneGlassFilter(tokens),
          child: CustomPaint(
            foregroundPainter: DuneEdgePainter(
              radius: radius,
              isDay: tokens.isDay,
              strong: true,
            ),
            child: ColoredBox(
              color: !tokens.isDay
                  ? tokens.glassBase
                  : onImage
                  ? tokens.onImageBase
                  : const Color(0x00000000),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0, 0.3, 0.66, 1],
                    colors: tokens.glassFill,
                  ),
                ),
                child: body,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
