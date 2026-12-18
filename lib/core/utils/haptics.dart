import 'dart:async';

import 'package:flutter/services.dart';

/// Katalog getaran bernama. Setiap interaksi memakai satu nama, bukan
/// memanggil `HapticFeedback` langsung, supaya rasanya konsisten dan bisa
/// dimatikan di satu tempat.
///
/// Pemetaan ke `HapticFeedback` adalah usulan desain; kekuatan getaran
/// bergantung perangkat.
abstract final class AppHaptics {
  /// Matikan semua getaran. Belum ada UI pengaturan; disiapkan saja.
  static bool enabled = true;

  /// Jeda antar ketukan pada pola bertingkat.
  static const Duration _successGap = Duration(milliseconds: 60);
  static const Duration _warnGap = Duration(milliseconds: 70);

  /// Perpindahan kecil (mis. melewati sebuah tanda).
  static void tick() {
    if (!enabled) return;
    unawaited(HapticFeedback.selectionClick());
  }

  /// Pilihan berganti (segmen, item menu, segmen donat).
  static void sel() => tick();

  /// Sesuatu terangkat atau melewati ambang (mulai seret, ambang geser).
  static void lift() {
    if (!enabled) return;
    unawaited(HapticFeedback.lightImpact());
  }

  /// Penekanan tegas.
  static void press() {
    if (!enabled) return;
    unawaited(HapticFeedback.mediumImpact());
  }

  /// Berhasil: ketukan sedang lalu ringan.
  static void success() {
    if (!enabled) return;
    unawaited(
      _pattern([
        HapticFeedback.mediumImpact,
        HapticFeedback.lightImpact,
      ], _successGap),
    );
  }

  /// Peringatan: dua ketukan berat.
  static void warn() {
    if (!enabled) return;
    unawaited(
      _pattern([
        HapticFeedback.heavyImpact,
        HapticFeedback.heavyImpact,
      ], _warnGap),
    );
  }

  /// Gagal atau terlewati: tiga ketukan berat.
  static void error() {
    if (!enabled) return;
    unawaited(
      _pattern([
        HapticFeedback.heavyImpact,
        HapticFeedback.heavyImpact,
        HapticFeedback.heavyImpact,
      ], _warnGap),
    );
  }

  static Future<void> _pattern(
    List<Future<void> Function()> steps,
    Duration gap,
  ) async {
    for (var i = 0; i < steps.length; i++) {
      if (!enabled) return;
      await steps[i]();
      if (i < steps.length - 1) await Future<void>.delayed(gap);
    }
  }
}
