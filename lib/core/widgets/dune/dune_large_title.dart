import 'package:flutter/material.dart';

/// Judul besar yang menyusut ke bilah atas saat halaman digulir (W08, gerak
/// `judul`): sampai [distance] piksel gulir, judul mengecil ke skala [scale]
/// dan naik [lift] piksel. Letaknya mengikuti posisi gulir, jadi ikut jari
/// dan berhenti di antara bila gulir berhenti di tengah. Ini bukan gerak
/// otomatis, jadi tetap berlaku saat animasi sistem dimatikan.
class DuneLargeTitle extends StatelessWidget {
  const DuneLargeTitle({
    super.key,
    required this.controller,
    required this.child,
    this.alignment = Alignment.centerLeft,
    this.distance = defaultDistance,
    this.scale = defaultScale,
    this.lift = defaultLift,
  });

  /// Gulir (piksel) yang dibutuhkan sampai judul selesai menyusut.
  static const defaultDistance = 70.0;

  /// Skala akhir judul.
  static const defaultScale = 0.84;

  /// Seberapa jauh judul naik (piksel) di akhir.
  static const defaultLift = 13.0;

  final ScrollController controller;
  final Widget child;

  /// Titik tetap skala: sisi kiri judul tidak bergeser saat mengecil.
  final Alignment alignment;
  final double distance;
  final double scale;
  final double lift;

  /// Kemajuan 0 sampai 1 untuk gulir [offset]. Tarikan melewati ujung atas
  /// (gulir negatif) tidak membesarkan judul.
  static double progress(double offset, {double distance = defaultDistance}) =>
      (offset / distance).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    child: child,
    builder: (context, child) {
      final offset = controller.hasClients ? controller.offset : 0.0;
      final t = progress(offset, distance: distance);
      // Selalu berlapis Transform, supaya anaknya tidak dibangun ulang saat
      // judul mulai atau selesai bergerak.
      return Transform.translate(
        offset: Offset(0, -lift * t),
        child: Transform.scale(
          scale: 1 + (scale - 1) * t,
          alignment: alignment,
          child: child,
        ),
      );
    },
  );
}
