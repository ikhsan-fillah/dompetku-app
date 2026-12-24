import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/motion/dune_spring.dart';
import '../../../core/theme/dune/dune_assets.dart';
import '../../../core/theme/dune/dune_theme.dart';
import '../../../core/theme/dune/dune_tokens.dart';
import '../../../core/utils/haptics.dart';

/// Warna teks kartu Rekap Dune. Malam dan Siang mengikuti `ukuran/`: Siang
/// memakai cokelat tua, Malam krem. [fixedDay] untuk kartu yang gambarnya
/// selalu terang di kedua tema (Tanpa putus dan Paling sering).
class StoryInk {
  const StoryInk._({
    required this.text,
    required this.soft,
    required this.warm,
    required this.cool,
    required this.hot,
    required this.isDay,
  });

  factory StoryInk.of(BuildContext context, {bool fixedDay = false}) {
    final tokens = DuneTokens.of(context);
    if (fixedDay) {
      return const StoryInk._(
        text: Color(0xFF33200F),
        soft: Color(0xFF4F3520),
        warm: Color(0xFF7C3806),
        cool: Color(0xFF124A70),
        hot: Color(0xFF8A2A10),
        isDay: true,
      );
    }
    return tokens.isDay
        ? const StoryInk._(
            text: Color(0xFF2B1D14),
            soft: Color(0xFF432E1E),
            warm: Color(0xFF7C3806),
            cool: Color(0xFF124A70),
            hot: Color(0xFF8A2A10),
            isDay: true,
          )
        : const StoryInk._(
            text: Color(0xFFF1E6D2),
            soft: Color(0xFFD9C2A2),
            warm: Color(0xFFFFC47C),
            cool: Color(0xFFA9DBF8),
            hot: Color(0xFFFFA27C),
            isDay: false,
          );
  }

  final Color text;
  final Color soft;
  final Color warm;
  final Color cool;
  final Color hot;
  final bool isDay;

  TextStyle body(
    BuildContext context, {
    required double size,
    FontWeight weight = FontWeight.w400,
    Color? color,
    double? lineHeight,
    List<FontFeature>? features,
  }) => TextStyle(
    fontFamily: DuneTheme.fontFamily,
    fontSize: size,
    fontWeight: weight,
    height: lineHeight == null ? 1.25 : lineHeight / size,
    color: color ?? text,
    fontFeatures: features,
    // Prototipe memakai Manrope 400 yang lebih sempit dari berkas 500 yang
    // kita punya; jarak huruf dirapatkan supaya lebar teks sama.
    letterSpacing:
        size * (size >= 30 ? -0.036 : (weight.index <= 3 ? -0.028 : -0.014)),
  );
}

/// Ukuran bingkai kartu: lebar layar, skala dari bingkai 390 dan jarak ekstra
/// bila status bar lebih tinggi dari 44 (dipakai tiap kartu Rekap).
class StoryMetrics {
  const StoryMetrics({
    required this.width,
    required this.height,
    required this.inset,
  });

  factory StoryMetrics.of(BuildContext context) {
    final mq = MediaQuery.of(context);
    return StoryMetrics(
      width: mq.size.width,
      height: mq.size.height,
      inset: math.max(0.0, mq.viewPadding.top - 44),
    );
  }

  final double width;
  final double height;
  final double inset;

  double get k => width / 390;

  /// Gambar pemandangan: ukuran dan letak diskalakan menurut lebar layar.
  Widget art(
    DuneArt art, {
    required double x,
    required double y,
    required double w,
    required double h,
    required bool isDay,
    BoxFit fit = BoxFit.cover,
  }) => Positioned(
    left: x * k,
    top: y * k,
    width: w * k,
    height: h * k,
    child: DuneImage(art, isDay: isDay, fit: fit),
  );

  /// Isi kartu: x dari kiri, y dari atas bingkai (ditambah [inset]); lebar
  /// [w] bila diberikan, bila tidak sampai [right] dari tepi kanan.
  Widget at({
    required double x,
    required double y,
    double? w,
    double? h,
    double right = 24,
    required Widget child,
  }) => Positioned(
    left: x,
    top: y + inset,
    width: w,
    height: h,
    right: w == null ? right : null,
    child: child,
  );
}

/// Gradasi penutup di atas gambar supaya teks terbaca.
class StoryScrim extends StatelessWidget {
  const StoryScrim({super.key, required this.stops, required this.colors});

  final List<double> stops;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: stops,
            colors: colors,
          ),
        ),
      ),
    ),
  );
}

/// Kalimat yang muncul kata demi kata (`kata`). [text] boleh memuat `\n`.
/// Dengan animasi sistem mati semua kata langsung tampil; pembaca layar
/// membaca kalimat utuh.
class DuneWords extends StatefulWidget {
  const DuneWords(
    this.text, {
    super.key,
    required this.style,
    this.delay = Duration.zero,
    this.wordGap,
    this.textAlign = WrapAlignment.start,
  });

  final String text;
  final TextStyle style;
  final Duration delay;

  /// Jarak antar kata; bawaannya 0,17 em.
  final double? wordGap;
  final WrapAlignment textAlign;

  @override
  State<DuneWords> createState() => _DuneWordsState();
}

class _DuneWordsState extends State<DuneWords>
    with SingleTickerProviderStateMixin {
  static const _step = 70;
  static const _each = 420;

  late final List<List<String>> _lines = [
    for (final line in widget.text.split('\n'))
      line.split(' ').where((w) => w.isNotEmpty).toList(),
  ];
  late final int _count = _lines.fold(0, (n, l) => n + l.length);
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _each + _step * math.max(0, _count - 1)),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _controller.value = 1;
    } else if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      Future<void>.delayed(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gap = widget.wordGap ?? (widget.style.fontSize ?? 16) * 0.17;
    var index = 0;
    final children = <Widget>[];
    for (var l = 0; l < _lines.length; l++) {
      if (l > 0) children.add(const SizedBox(width: double.infinity));
      for (final word in _lines[l]) {
        final i = index++;
        children.add(
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final ms =
                  _controller.value * _controller.duration!.inMilliseconds;
              final p = ((ms - i * _step) / _each).clamp(0.0, 1.0);
              final eased = Curves.easeOutCubic.transform(p);
              return Opacity(
                opacity: eased,
                child: Transform.translate(
                  offset: Offset(0, (1 - eased) * 12),
                  child: child,
                ),
              );
            },
            child: Text(word, style: widget.style),
          ),
        );
      }
    }
    return Semantics(
      label: widget.text.replaceAll('\n', ' '),
      excludeSemantics: true,
      child: Wrap(
        alignment: widget.textAlign,
        spacing: gap,
        children: children,
      ),
    );
  }
}

/// Angka yang bergulir per digit (`angka`): tiap digit naik dari 0 ke
/// nilainya, digit di kanan menyusul. Karakter selain digit diam.
class DuneRollNumber extends StatefulWidget {
  const DuneRollNumber(
    this.text, {
    super.key,
    required this.style,
    this.delay = Duration.zero,
    this.mainAxisSize = MainAxisSize.min,
  });

  final String text;
  final TextStyle style;
  final Duration delay;
  final MainAxisSize mainAxisSize;

  @override
  State<DuneRollNumber> createState() => _DuneRollNumberState();
}

class _DuneRollNumberState extends State<DuneRollNumber>
    with SingleTickerProviderStateMixin {
  static const _stagger = 90;
  static const _each = 760;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(
      milliseconds:
          _each + _stagger * math.max(0, _digitCount(widget.text) - 1),
    ),
  );
  bool _started = false;

  static int _digitCount(String s) =>
      s.runes.where((c) => c >= 0x30 && c <= 0x39).length;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _controller.value = 1;
    } else if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      Future<void>.delayed(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.style.fontSize ?? 16;
    final ratio = widget.style.height ?? 1.2;
    final lh = size * ratio;
    final style = widget.style.copyWith(height: ratio);
    final chars = widget.text.characters.toList();
    var digit = 0;
    final children = <Widget>[];
    for (final ch in chars) {
      final code = ch.runes.first;
      if (code >= 0x30 && code <= 0x39) {
        final d = code - 0x30;
        final i = digit++;
        final width = (TextPainter(
          text: TextSpan(text: ch, style: style),
          textDirection: TextDirection.ltr,
        )..layout()).width;
        children.add(
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final ms =
                  _controller.value * _controller.duration!.inMilliseconds;
              final p = ((ms - i * _stagger) / _each).clamp(0.0, 1.0);
              final eased = Curves.easeOutCubic.transform(p);
              final target = d == 0 ? 10 : d;
              return SizedBox(
                width: width,
                height: lh,
                child: ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.topCenter,
                    minWidth: width,
                    maxWidth: width,
                    minHeight: 0,
                    maxHeight: lh * 11,
                    child: Transform.translate(
                      offset: Offset(0, -lh * target * eased),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var n = 0; n <= 10; n++)
                            SizedBox(
                              height: lh,
                              child: Text('${n % 10}', style: style),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      } else {
        children.add(
          SizedBox(
            height: lh,
            child: Text(ch, style: style),
          ),
        );
      }
    }
    return Semantics(
      label: widget.text,
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(mainAxisSize: MainAxisSize.min, children: children),
      ),
    );
  }
}

/// Goresan lidi per hari/bulan/kunjungan: kelompok lima, muncul satu per
/// satu. Dibatasi [maxCount] supaya tetap rapi (angka aslinya ada di teks).
class DuneTally extends StatefulWidget {
  const DuneTally({
    super.key,
    required this.count,
    required this.color,
    this.height = 26,
    this.maxCount = 60,
    this.animate = true,
    this.rowGap = 0.3,
  });

  final int count;
  final Color color;
  final double height;
  final int maxCount;
  final bool animate;

  /// Jarak antar baris goresan, kelipatan tinggi.
  final double rowGap;

  @override
  State<DuneTally> createState() => _DuneTallyState();
}

class _DuneTallyState extends State<DuneTally>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!widget.animate ||
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = math.min(widget.count, widget.maxCount);
    final h = widget.height;
    final groups = (count + 4) ~/ 5;
    final pitch = h * 1.65;
    return LayoutBuilder(
      builder: (context, box) {
        final perRow = math.max(1, (box.maxWidth / pitch).floor());
        final lines = math.max(1, (groups / perRow).ceil());
        return AnimatedBuilder(
          animation: _controller,
          builder: (context, child) => ClipRect(
            clipper: _RevealClipper(
              Curves.easeOutCubic.transform(_controller.value),
            ),
            child: child,
          ),
          child: SizedBox(
            width: box.maxWidth.isFinite ? box.maxWidth : groups * pitch,
            height: lines * h + (lines - 1) * h * widget.rowGap + 2,
            child: CustomPaint(
              painter: _TallyPainter(
                count: count,
                color: widget.color,
                height: h,
                perRow: perRow,
                rowGap: widget.rowGap,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Goresan lidi bergaya prototipe: empat tegak dan satu coret miring per
/// kelompok, ujung bulat.
class _TallyPainter extends CustomPainter {
  const _TallyPainter({
    required this.count,
    required this.color,
    required this.height,
    required this.perRow,
    required this.rowGap,
  });

  final double rowGap;
  final int count;
  final Color color;
  final double height;
  final int perRow;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(1.5, height * 0.13);
    final s = height * 0.34;
    final pitch = height * 1.65;
    final inset = paint.strokeWidth / 2;
    final top = inset;
    final bottom = height - inset;
    var drawn = 0;
    var g = 0;
    while (drawn < count) {
      final row = g ~/ perRow;
      final x0 = (g % perRow) * pitch + inset;
      final y = row * height * (1 + rowGap);
      final n = math.min(5, count - drawn);
      final verticals = math.min(4, n);
      for (var i = 0; i < verticals; i++) {
        final x = x0 + i * s;
        canvas.drawLine(Offset(x, y + top), Offset(x, y + bottom), paint);
      }
      if (n == 5) {
        canvas.drawLine(
          Offset(x0 - s * 0.35, y + height * 0.8),
          Offset(x0 + 3 * s + s * 0.35, y + height * 0.2),
          paint,
        );
      }
      drawn += n;
      g++;
    }
  }

  @override
  bool shouldRepaint(_TallyPainter old) =>
      old.count != count || old.color != color || old.height != height;
}

class _RevealClipper extends CustomClipper<Rect> {
  const _RevealClipper(this.t);

  final double t;

  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, 0, size.width * t, size.height);

  @override
  bool shouldReclip(_RevealClipper old) => old.t != t;
}

/// Nilai 0-1 yang naik dengan pegas saat kartu tampil (untuk batang, donat,
/// dan jam pasir yang mengisi berurutan). [delay] menunda mulainya. Dengan
/// animasi sistem mati nilainya langsung 1.
class StoryProgress extends StatefulWidget {
  const StoryProgress({
    super.key,
    required this.builder,
    this.delay = Duration.zero,
  });

  final Widget Function(BuildContext context, double value) builder;
  final Duration delay;

  @override
  State<StoryProgress> createState() => _StoryProgressState();
}

class _StoryProgressState extends State<StoryProgress> {
  double _target = 0;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _target = 1;
    } else {
      Future<void>.delayed(widget.delay + const Duration(milliseconds: 60), () {
        if (mounted) setState(() => _target = 1);
      });
    }
  }

  @override
  Widget build(BuildContext context) => DuneSpringBuilder(
    target: _target,
    spring: DuneSprings.halus,
    builder: (context, v, _) => widget.builder(context, v),
  );
}

/// Susuri dengan jari (W20 `susur`): geser horizontal atau ketuk di atas
/// deretan [count] titik/batang yang berjarak [pitch] mulai dari [left];
/// [builder] menerima indeks yang sedang disentuh (atau null) dan menggambar
/// garis tegak serta angkanya. Satu getar ringan tiap titik baru. Ketuk titik
/// yang sama sekali lagi untuk melepas. Gerak ini tidak bergantung pada
/// animasi sistem: tetap ikut jari.
class StoryScrub extends StatefulWidget {
  const StoryScrub({
    super.key,
    required this.count,
    required this.left,
    required this.pitch,
    required this.builder,
  });

  final int count;
  final double left;
  final double pitch;
  final Widget Function(BuildContext context, int? active) builder;

  @override
  State<StoryScrub> createState() => _StoryScrubState();
}

class _StoryScrubState extends State<StoryScrub> {
  int? _active;

  int _indexAt(double dx) {
    final i = ((dx - widget.left) / widget.pitch).floor();
    return i.clamp(0, math.max(0, widget.count - 1));
  }

  void _touch(double dx, {bool toggle = false}) {
    if (widget.count == 0) return;
    final i = _indexAt(dx);
    if (toggle && i == _active) {
      setState(() => _active = null);
      return;
    }
    if (i == _active) return;
    AppHaptics.tick();
    setState(() => _active = i);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.translucent,
    onTapUp: (d) => _touch(d.localPosition.dx, toggle: true),
    onHorizontalDragStart: (d) => _touch(d.localPosition.dx),
    onHorizontalDragUpdate: (d) => _touch(d.localPosition.dx),
    child: widget.builder(context, _active),
  );
}

/// Garis tegak dan gelembung angka untuk [StoryScrub]: [cx] tengah batang,
/// [top] dan [bottom] batas garis, [text] isi gelembung.
List<Widget> storyScrubReadout(
  BuildContext context, {
  required double cx,
  required double top,
  required double bottom,
  required String text,
  required StoryInk ink,
}) {
  const w = 170.0;
  final left = (cx - w / 2).clamp(8.0, 390 - 8 - w);
  final line = ink.isDay ? const Color(0xFF3E2A18) : const Color(0xFFFFE6C2);
  return [
    Positioned(
      left: cx - 0.75,
      top: top,
      width: 1.5,
      height: bottom - top,
      child: IgnorePointer(
        child: ColoredBox(color: line.withValues(alpha: 0.8)),
      ),
    ),
    Positioned(
      left: left,
      top: top - 30,
      width: w,
      height: 26,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: ink.isDay
                ? const Color(0xF2FFF8EC)
                : const Color(0xF22A1810),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Center(
            child: Text(
              text,
              maxLines: 1,
              style: ink.body(
                context,
                size: 12,
                weight: FontWeight.w700,
                lineHeight: 18,
              ),
            ),
          ),
        ),
      ),
    ),
  ];
}

/// Ringkasan teks sebuah grafik untuk pembaca layar (W20): satu label berisi
/// angka utamanya, sedangkan batang, cincin, dan kotak penyusunnya
/// disembunyikan dari pembaca layar karena hanya hiasan.
class StoryChart extends StatelessWidget {
  const StoryChart({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  /// Menggabung butir ringkasan dengan koma.
  static String join(Iterable<String> items) => items.join(', ');

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    image: true,
    label: label,
    excludeSemantics: true,
    child: child,
  );
}
