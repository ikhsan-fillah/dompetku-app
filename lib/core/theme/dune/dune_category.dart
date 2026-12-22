import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../app_colors.dart';
import '../category_style.dart';
import 'dune_icons.dart';
import 'dune_tokens.dart';

/// Ikon dan warna kategori di tema Dune. Data di database tidak diubah: warna
/// yang tersimpan hanya dipetakan ke palet gurun saat ditampilkan.
abstract final class DuneCategory {
  static const _icons = <String, IconData>{
    'restaurant': DuneIcons.makan,
    'directions_car': DuneIcons.transport,
    'shopping_bag': DuneIcons.belanja,
    'receipt_long': DuneIcons.tagihan,
    'movie': DuneIcons.hiburan,
    'health_and_safety': DuneIcons.kesehatan,
    'school': DuneIcons.pendidikan,
    'payments': DuneIcons.gaji,
    // Belum ada di font ikon Dune; garis tipis Lucide paling mendekati.
    'fitness_center': LucideIcons.dumbbell300,
    'family_restroom': LucideIcons.users300,
    'more_horiz': LucideIcons.ellipsis300,
    'work': LucideIcons.briefcase300,
    'business_center': LucideIcons.briefcase300,
    'trending_up': LucideIcons.trendingUp300,
    'card_giftcard': LucideIcons.gift300,
  };

  static IconData icon(String key) => _icons[key] ?? LucideIcons.layoutGrid300;

  // Warna klasik -> (Malam, Siang).
  static final _colors = <Color, (Color, Color)>{
    AppColors.catFood: (const Color(0xFFE8862F), const Color(0xFFA04A0A)),
    AppColors.catTransport: (const Color(0xFF5AB4E8), const Color(0xFF1A5F8A)),
    AppColors.catShopping: (const Color(0xFFD9B26A), const Color(0xFF7A5C16)),
    AppColors.catBills: (const Color(0xFFB98BD6), const Color(0xFF6E4592)),
    AppColors.catEntertainment: (
      const Color(0xFFE06C9F),
      const Color(0xFFA23A6A),
    ),
    AppColors.catHealth: (const Color(0xFF7FC8A9), const Color(0xFF27694D)),
    AppColors.catEducation: (const Color(0xFFC9A06A), const Color(0xFF72552A)),
    AppColors.catOther: (const Color(0xFFC9A77E), const Color(0xFF6B5240)),
    AppColors.incomeSalary: (const Color(0xFF7CC8F4), const Color(0xFF1A5F8A)),
  };

  static Color color(DuneTokens tokens, int stored) {
    final classic = CategoryStyle.color(stored);
    final pair = _colors[classic];
    if (pair != null) return tokens.isDay ? pair.$2 : pair.$1;
    // Warna lain tetap dikenali rona-nya, hanya terangnya yang disesuaikan
    // supaya terlihat di latar gurun.
    final hsl = HSLColor.fromColor(classic);
    return hsl
        .withLightness(
          tokens.isDay
              ? hsl.lightness.clamp(0.0, 0.28)
              : hsl.lightness.clamp(0.66, 1.0),
        )
        .toColor();
  }
}
