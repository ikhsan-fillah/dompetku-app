import 'package:flutter/material.dart';

import '../../theme/dune/dune_tokens.dart';
import 'dune_scene.dart';

/// Memuat gambar latar [scene] lebih awal, dengan ukuran decode yang sama
/// dengan `DuneImage`, supaya halaman tujuan tidak mendekodenya saat sedang
/// bergerak masuk. Aman dipanggil berkali-kali; gagal muat diabaikan.
Future<void> duneWarmUp(
  BuildContext context,
  DuneScene scene, {
  required bool isDay,
}) {
  final media = MediaQuery.of(context);
  // Urutan hitungnya sama dengan latar halaman, supaya kunci cache-nya sama.
  final width =
      (scene.width * (media.size.width / 390) * media.devicePixelRatio).ceil();
  return precacheImage(
    ResizeImage(AssetImage(scene.art.resolve(isDay: isDay)), width: width),
    context,
    onError: (_, _) {},
  );
}

/// [duneWarmUp] untuk tema Dune yang sedang dipakai di [context].
Future<void> duneWarmUpHere(BuildContext context, DuneScene scene) {
  final tokens = DuneTokens.maybeOf(context);
  if (tokens == null) return Future<void>.value();
  return duneWarmUp(context, scene, isDay: tokens.isDay);
}
