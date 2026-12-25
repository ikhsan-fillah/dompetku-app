import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Pilihan ikon tujuan di tema Dune: garis tipis, lima kolom. Yang disimpan di
/// database tetap emoji, jadi tampilan klasik dan data lama tidak berubah;
/// emoji di luar daftar tetap ditampilkan sebagai emoji.
abstract final class DuneGoalIcons {
  /// Emoji dan ikon garisnya, urut seperti kisi di prototipe (L23).
  static const options = <(String emoji, IconData icon, String name)>[
    ('💻', LucideIcons.laptop300, 'Laptop'),
    ('🏝️', LucideIcons.palmtree300, 'Liburan'),
    ('🛡️', LucideIcons.shieldCheck300, 'Dana darurat'),
    ('🏠', LucideIcons.house300, 'Rumah'),
    ('🚗', LucideIcons.car300, 'Kendaraan'),
    ('🎓', LucideIcons.graduationCap300, 'Pendidikan'),
    ('💍', LucideIcons.gem300, 'Pernikahan'),
    ('📱', LucideIcons.smartphone300, 'Ponsel'),
    ('✈️', LucideIcons.send300, 'Perjalanan'),
    ('🎁', LucideIcons.gift300, 'Hadiah'),
  ];

  /// Ikon garis untuk [emoji]; null bila bukan salah satu pilihan.
  static IconData? iconFor(String emoji) {
    for (final option in options) {
      if (option.$1 == emoji) return option.$2;
    }
    return null;
  }
}
