import 'package:flutter/material.dart';

import '../../theme/dune/dune_tokens.dart';

/// Latar pekat semua kolom cari Dune (angka prototipe). Kaca bening tidak
/// cukup di sini: kolom cari berdiri atau lewat di atas judul dan isi halaman,
/// yang di Malam ikut terbaca di baliknya.
class DuneSearchPill extends StatelessWidget {
  const DuneSearchPill({super.key, required this.child, this.height = 46});

  final Widget child;
  final double height;

  @override
  Widget build(BuildContext context) {
    final tokens = DuneTokens.of(context);
    final day = tokens.isDay;
    final base = Color(day ? 0xFFF0DFC2 : 0xFF2A1C13);
    Color over(int argb) => Color.alphaBlend(Color(argb), base);
    final radius = BorderRadius.circular(height / 2);
    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: day ? const [0, 0.45, 1] : null,
          colors: day
              ? [over(0xB8FFFFFF), over(0x66FFFAF0), over(0x8FFFFFFF)]
              : [over(0x1FFFE2BA), over(0x08FFE2BA)],
        ),
        boxShadow: day
            ? [
                BoxShadow(
                  color: tokens.shadow.withValues(alpha: 0.25),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                  spreadRadius: -4,
                ),
              ]
            : null,
      ),
      // Cincin 1 px di atas isi, tidak menggeser isinya.
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: Color(day ? 0x52784A1E : 0x2EFFE2BA)),
      ),
      child: child,
    );
  }
}
