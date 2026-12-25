import 'package:flutter/material.dart';

import '../widgets/dune/dune_surface.dart';
import 'app_colors.dart';
import 'app_text.dart';
import 'dune/dune_theme.dart';
import 'dune/dune_tokens.dart';

/// Warna dan teks yang mengikuti tampilan pemanggil: Tally klasik di luar
/// [DuneScope], Dune di dalamnya. Untuk komponen dan lembar yang dipakai kedua
/// tema, supaya tidak ada dua salinan kode hanya karena beda warna.
///
/// Aturan warna Dune: aksen amber; biru hanya uang masuk dan tabungan; merah
/// hanya saat melewati batas. Karena itu pengeluaran biasa memakai [spend]
/// yang amber di Dune, bukan merah.
class Skin {
  const Skin._(this._dune);

  factory Skin.of(BuildContext context) => Skin._(DuneTokens.maybeOf(context));

  final DuneTokens? _dune;

  bool get isDune => _dune != null;

  Color get ink => _dune?.text ?? AppColors.ink;
  Color get ink2 => _dune?.textSoft ?? AppColors.ink2;
  Color get mut => _dune?.textMuted ?? AppColors.mut;
  Color get line => _dune?.controlRim ?? AppColors.line;

  /// Garis tipis di dalam kartu (pemisah, tepi petak kecil).
  /// Alur kosong tempat isian (jalur cincin, trek batang).
  Color get track => _dune?.panelRim ?? AppColors.paper2;

  Color get line2 => _dune?.panelRim ?? AppColors.line2;

  /// Pita samar untuk pembeda (mis. pekan selang-seling di grafik).
  Color get band => _dune == null
      ? AppColors.paper
      : (_dune.isDay ? const Color(0x0A000000) : const Color(0x0DFFFFFF));

  /// Latar lembut bagi hijau/merah (lencana, banner perubahan).
  Color get earnSoft =>
      _dune == null ? AppColors.earnSoft : earn.withValues(alpha: 0.16);
  Color get spendSoft =>
      _dune == null ? AppColors.spendSoft : spend.withValues(alpha: 0.16);

  /// Latar kartu atau kolom kecil.
  Color get card => _dune == null ? AppColors.card : duneFieldFill(_dune);

  /// Latar wadah segmen dan pilihan terpilih.
  Color get well => _dune == null ? AppColors.paper2 : duneFieldFill(_dune);

  /// Warna teks di atas isian [ink] (chip terpilih).
  Color get onInk => _dune?.background ?? AppColors.paper;

  Color get accent => _dune?.accent ?? AppColors.accent;

  /// Isian benda yang dipilih atau menyala (bulatan PIN, piringan tombol):
  /// tinta di klasik, amber di Dune. Teks di atasnya memakai [onInk].
  Color get pick => _dune?.accent ?? AppColors.ink;
  Color get accentSoft =>
      _dune == null ? AppColors.accentSoft : duneFieldFill(_dune);

  /// Pengeluaran biasa.
  Color get spend => _dune?.accent ?? AppColors.spend;

  /// Pesan galat dan lewat batas.
  Color get alert => _dune?.danger ?? AppColors.spend;
  Color get earn => _dune?.earn ?? AppColors.earn;

  TextStyle body(
    BuildContext context, {
    double size = 13,
    FontWeight? weight,
    Color? color,
    double? height,
    double? letterSpacing,
  }) {
    final style = _dune == null
        ? AppText.body(
            size: size,
            weight: weight ?? FontWeight.w400,
            color: color ?? AppColors.ink,
            height: height,
            letterSpacing: letterSpacing,
          )
        : DuneText.body(
            context,
            size: size,
            weight: weight ?? FontWeight.w500,
            color: color,
            height: height ?? 1.45,
          );
    return _dune != null && letterSpacing != null
        ? style.copyWith(letterSpacing: letterSpacing)
        : style;
  }

  /// Judul dan angka besar.
  TextStyle display(
    BuildContext context, {
    double size = 19,
    Color? color,
    FontWeight? weight,
    double? height,
    double? letterSpacing,
  }) => _dune == null
      ? AppText.display(
          size: size,
          color: color ?? AppColors.ink,
          weight: weight ?? FontWeight.w500,
          height: height,
          letterSpacing: letterSpacing,
        )
      : DuneText.amount(context, size: size, color: color);

  /// Angka dan nominal kecil.
  TextStyle mono(
    BuildContext context, {
    double size = 12.5,
    FontWeight? weight,
    Color? color,
    double? letterSpacing,
  }) => _dune == null
      ? AppText.mono(
          size: size,
          weight: weight ?? FontWeight.w500,
          color: color ?? AppColors.ink,
          letterSpacing: letterSpacing ?? -0.02 * 12.5,
        )
      : DuneText.amount(
          context,
          size: size,
          color: color,
        ).copyWith(letterSpacing: 0, fontWeight: weight ?? FontWeight.w500);

  /// Judul kecil di atas bagian, huruf kapital.
  TextStyle label(BuildContext context) => _dune == null
      ? AppText.label()
      : DuneText.body(
          context,
          size: 10.5,
          weight: FontWeight.w700,
          color: _dune.textMuted,
        ).copyWith(letterSpacing: 1.2);
}
