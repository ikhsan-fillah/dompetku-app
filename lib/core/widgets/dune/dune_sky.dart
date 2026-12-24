import 'dart:async';

import 'package:flutter/material.dart';

/// Warna langit di belakang Beranda Dune. Gambar dasarnya senja; tiga lainnya
/// adalah lapisan warna tipis di atas gambar itu, seperti di prototipe.
enum DuneSkyTone {
  fajar,
  siang,
  senja,
  malam;

  /// Langit menurut jam lokal: fajar 04.00-05.59, siang 06.00-15.59, senja
  /// 16.00-18.29, malam 18.30-03.59. Batasnya pilihan app, bukan hitungan
  /// matahari, jadi sama di semua kota dan di semua musim.
  static DuneSkyTone at(DateTime now) {
    final minutes = now.hour * 60 + now.minute;
    if (minutes >= 4 * 60 && minutes < 6 * 60) return fajar;
    if (minutes >= 6 * 60 && minutes < 16 * 60) return siang;
    if (minutes >= 16 * 60 && minutes < 18 * 60 + 30) return senja;
    return malam;
  }

  /// Senja adalah gambar dasar, jadi tidak perlu lapisan.
  bool get hasLayer => this != senja;
}

/// Lapisan langit yang mengikuti jam. Ditaruh di atas gambar gurun dan di
/// bawah selimut gelap. Berganti lembut saat jam berganti, dan langsung bila
/// HP meminta gerak dikurangi.
class DuneSky extends StatefulWidget {
  const DuneSky({
    super.key,
    required this.isDay,
    this.now = DateTime.now,
    this.refresh = const Duration(minutes: 5),
  });

  final bool isDay;

  /// Jam saat ini. Dioper supaya bisa dites.
  final DateTime Function() now;

  /// Seberapa sering jam diperiksa ulang selama halaman terbuka.
  final Duration refresh;

  @override
  State<DuneSky> createState() => _DuneSkyState();
}

class _DuneSkyState extends State<DuneSky> {
  late DuneSkyTone _tone = DuneSkyTone.at(widget.now());
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(widget.refresh, (_) {
      final next = DuneSkyTone.at(widget.now());
      if (next != _tone && mounted) setState(() => _tone = next);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return IgnorePointer(
      child: AnimatedSwitcher(
        duration: reduce ? Duration.zero : const Duration(milliseconds: 900),
        child: _Layer(
          key: Key('dune-sky-${_tone.name}'),
          tone: _tone,
          isDay: widget.isDay,
        ),
      ),
    );
  }
}

class _Layer extends StatelessWidget {
  const _Layer({super.key, required this.tone, required this.isDay});

  final DuneSkyTone tone;
  final bool isDay;

  static LinearGradient _gradient(List<Color> colors, [List<double>? stops]) =>
      LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: colors,
        stops: stops,
      );

  @override
  Widget build(BuildContext context) {
    if (!tone.hasLayer) return const SizedBox.expand();
    final gradient = switch ((tone, isDay)) {
      (DuneSkyTone.malam, false) => _gradient(
        const [Color(0xC7080C22), Color(0x801A1C3E), Color(0x660E0C16)],
        const [0, 0.55, 1],
      ),
      (DuneSkyTone.malam, true) => _gradient(
        const [Color(0x662C3468), Color(0x3D786082), Color(0x00786082)],
        const [0, 0.6, 1],
      ),
      (DuneSkyTone.fajar, _) => _gradient(
        const [Color(0x993E4684), Color(0x6BCE7A7A), Color(0x47F0AA7A)],
        const [0, 0.48, 1],
      ),
      (DuneSkyTone.siang, false) => _gradient(
        const [Color(0xB8265C84), Color(0x6B6C8C96), Color(0x33E6BE78)],
        const [0, 0.45, 1],
      ),
      (DuneSkyTone.siang, true) => _gradient(
        const [Color(0x9996CEEC), Color(0x4DFAECC8), Color(0x00FAECC8)],
        const [0, 0.6, 1],
      ),
      _ => _gradient(const [Colors.transparent, Colors.transparent]),
    };
    return SizedBox.expand(
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: gradient),
        child: tone == DuneSkyTone.malam && !isDay
            ? const CustomPaint(painter: _StarsPainter())
            : null,
      ),
    );
  }
}

/// Bintang kecil di langit atas, posisi tetap seperti di prototipe.
class _StarsPainter extends CustomPainter {
  const _StarsPainter();

  static const _stars = <(double, double, double)>[
    (0.12, 0.09, 1.2),
    (0.28, 0.05, 1),
    (0.44, 0.12, 1.4),
    (0.61, 0.06, 1),
    (0.78, 0.14, 1.3),
    (0.90, 0.07, 1),
    (0.06, 0.22, 1),
    (0.94, 0.25, 1.2),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFFFFF2D8);
    for (final (x, y, r) in _stars) {
      canvas.drawCircle(
        Offset(size.width * x, size.height * y * 0.6),
        r,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_StarsPainter oldDelegate) => false;
}
