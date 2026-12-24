import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/services/appearance_service.dart';
import '../../../core/theme/app_colors.dart';

/// Warna kartu Rekap. Di Tally klasik sama dengan [AppColors]; di Dune memakai
/// nada gurun (cokelat tua, krem, pasir, amber) dengan hubungan terang-gelap
/// yang sama, jadi kartu selang-seling tetap terbaca. Dibaca saat dibangun:
/// tema tidak bisa berganti selama kartu dibuka.
abstract final class RecapPalette {
  static bool get _dune =>
      Get.isRegistered<AppearanceService>() &&
      Get.find<AppearanceService>().current.isDune;

  /// Kartu sedang tampil di tema Dune (Malam atau Siang).
  static bool get isDune => _dune;

  /// Dune Siang: dipakai memilih gambar pemandangan.
  static bool get isDay =>
      Get.isRegistered<AppearanceService>() &&
      Get.find<AppearanceService>().current == Appearance.duneDay;

  static Color get ink => _dune ? const Color(0xFF1D120B) : AppColors.ink;
  static Color get ink2 => _dune ? const Color(0xFF4A3626) : AppColors.ink2;
  static Color get paper => _dune ? const Color(0xFFF3E5C8) : AppColors.paper;
  static Color get paper2 => _dune ? const Color(0xFFE4CDA3) : AppColors.paper2;
  static Color get card => _dune ? const Color(0xFFFBF1DA) : AppColors.card;
  static Color get mut => _dune ? const Color(0xFF8A6F4F) : AppColors.mut;
  static Color get line => _dune ? const Color(0xFFCDB487) : AppColors.line;
  static Color get spend => _dune ? const Color(0xFFB8651B) : AppColors.spend;
  static Color get spendSoft =>
      _dune ? const Color(0xFFF1D9B6) : AppColors.spendSoft;
  static Color get earn => _dune ? const Color(0xFF2F6B84) : AppColors.earn;
  static Color get earnSoft =>
      _dune ? const Color(0xFFD6E4EA) : AppColors.earnSoft;
  static Color get warn => _dune ? const Color(0xFF9A6A12) : AppColors.warn;
  static Color get crit => _dune ? const Color(0xFF9C3B12) : AppColors.crit;
}
