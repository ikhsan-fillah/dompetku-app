import 'package:flutter/material.dart';

/// Warna tema Dune. Nilainya sama dengan kanvas halaman "Dune Malam" dan
/// "Dune Siang". Halaman Dune membaca warna dari sini, tidak dari AppColors.
@immutable
class DuneTokens extends ThemeExtension<DuneTokens> {
  const DuneTokens({
    required this.isDay,
    required this.background,
    required this.text,
    required this.textSoft,
    required this.textMuted,
    required this.accent,
    required this.earn,
    required this.danger,
    required this.gold,
    required this.hairline,
    required this.panelTop,
    required this.panelBottom,
    required this.panelRim,
    required this.glassTop,
    required this.glassBottom,
    required this.glassRim,
    required this.glassBase,
    required this.glassFill,
    required this.glassBlur,
    required this.shadow,
    this.panelRing = const Color(0x00000000),
    this.glassRing = const Color(0x00000000),
    this.glassInnerTop = const Color(0x00000000),
    this.glassInnerBottom = const Color(0x00000000),
    this.glassSaturate = 1,
    this.glassBrightness = 1,
  });

  static const night = DuneTokens(
    isDay: false,
    background: Color(0xFF15100C),
    text: Color(0xFFF1E6D2),
    textSoft: Color(0xFFD9C2A2),
    textMuted: Color(0xFFAE9A86),
    accent: Color(0xFFF29A4A),
    earn: Color(0xFF5AB4E8),
    danger: Color(0xFFEE8460),
    gold: Color(0xFFD9B26A),
    hairline: Color(0x17F1D6B0),
    panelTop: Color(0x17FFE2BA),
    panelBottom: Color(0x0AFFE2BA),
    panelRim: Color(0x29FFEED4),
    glassTop: Color(0x21FFE2BA),
    glassBottom: Color(0x47140C08),
    glassRim: Color(0x6BFFF4E2),
    // Kaca baru di kanvas: dasar rgba(31,18,11,.58) di bawah kilap amber.
    glassBase: Color(0x941F120B),
    glassFill: [
      Color(0x26FFE2BA),
      Color(0x12FFE2BA),
      Color(0x0FC8AA8C),
      Color(0x1F140C08),
    ],
    glassBlur: 20,
    // Garis dalam kaca Malam: terang di atas, gelap di bawah.
    glassInnerTop: Color(0x6BFFF4E2),
    glassInnerBottom: Color(0x59000000),
    glassSaturate: 1.3,
    glassBrightness: 0.78,
    shadow: Color(0xE6000000),
  );

  static const day = DuneTokens(
    isDay: true,
    background: Color(0xFFEAD7B9),
    text: Color(0xFF2B1D14),
    textSoft: Color(0xFF553D2B),
    textMuted: Color(0xFF654A37),
    // Sedikit lebih gelap dari kanvas (#9A4A0E, 4,44:1) agar lolos 4,5:1.
    accent: Color(0xFF95460C),
    earn: Color(0xFF1A5F8A),
    danger: Color(0xFFA23A1E),
    gold: Color(0xFF7A5C16),
    hairline: Color(0x1F2B1D14),
    // Kaca tipis kanvas Siang: .62 di atas, .42 di bawah, dengan cincin gelap
    // tipis di luar supaya kartu terbaca di atas pasir terang.
    panelTop: Color(0x9EFFFAF0),
    panelBottom: Color(0x6BFFFAF0),
    panelRim: Color(0x5AFFFFFF),
    glassTop: Color(0x9EFFFAF0),
    glassBottom: Color(0x61FFF6E6),
    glassRim: Color(0xFFFFFFFF),
    glassBase: Color(0x00000000),
    glassFill: [
      Color(0xDBFFFFFF),
      Color(0x99FFFCF6),
      Color(0x80FDF3E2),
      Color(0xB3FFFCF6),
    ],
    glassBlur: 11,
    glassSaturate: 1.35,
    glassBrightness: 1.06,
    shadow: Color(0x8C543010),
    panelRing: Color(0x52784A1E),
    glassRing: Color(0x5C784A1E),
  );

  static DuneTokens of(BuildContext context) {
    final tokens = Theme.of(context).extension<DuneTokens>();
    assert(tokens != null, 'Halaman Dune harus berada di dalam DuneScope.');
    return tokens ?? night;
  }

  /// Garis tepi kontrol. Di Siang [panelRim] putih, jadi tidak terlihat di atas
  /// kartu terang.
  Color get controlRim => isDay ? text.withValues(alpha: 0.22) : panelRim;

  /// Dasar di bawah panel, kaca, dan tombol bulat yang berdiri di atas gambar
  /// (bukan latar polos), supaya teks di atasnya tetap terbaca (minimal
  /// 4,5:1 di titik paling terang gambar).
  Color get onImageBase =>
      isDay ? const Color(0x8CFFF6E6) : const Color(0xA81F120B);

  /// Null di luar [DuneScope]. Untuk komponen yang dipakai kedua tema.
  static DuneTokens? maybeOf(BuildContext context) =>
      Theme.of(context).extension<DuneTokens>();

  final bool isDay;
  final Color background;
  final Color text;
  final Color textSoft;
  final Color textMuted;

  /// Rempah: aksi, pilihan aktif, dan tautan.
  final Color accent;

  /// Biru Ibad: hanya uang masuk dan tabungan.
  final Color earn;

  /// Karat: hanya lewat batas dan tindakan berbahaya.
  final Color danger;
  final Color gold;
  final Color hairline;
  final Color panelTop;
  final Color panelBottom;
  final Color panelRim;
  final Color glassTop;
  final Color glassBottom;
  final Color glassRim;

  /// Dasar kaca di bawah [glassFill]; bening di Siang.
  final Color glassBase;

  /// Empat warna kilap kaca dari atas ke bawah, pada posisi 0, .3, .66, 1.
  final List<Color> glassFill;

  /// Sigma blur latar kaca.
  final double glassBlur;
  final Color shadow;

  /// Cincin gelap 1 px di luar kartu kaca tipis dan kaca utama. Hanya Siang;
  /// bening di Malam.
  final Color panelRing;
  final Color glassRing;

  /// Kaca juga menjenuhkan dan mengubah terang isi di belakangnya, seperti
  /// `saturate()` dan `brightness()` di prototipe (1 = tidak berubah).
  final Color glassInnerTop;
  final Color glassInnerBottom;
  final double glassSaturate;
  final double glassBrightness;

  @override
  DuneTokens copyWith() => this;

  @override
  DuneTokens lerp(covariant DuneTokens? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return DuneTokens(
      isDay: t < 0.5 ? isDay : other.isDay,
      background: mix(background, other.background),
      text: mix(text, other.text),
      textSoft: mix(textSoft, other.textSoft),
      textMuted: mix(textMuted, other.textMuted),
      accent: mix(accent, other.accent),
      earn: mix(earn, other.earn),
      danger: mix(danger, other.danger),
      gold: mix(gold, other.gold),
      hairline: mix(hairline, other.hairline),
      panelTop: mix(panelTop, other.panelTop),
      panelBottom: mix(panelBottom, other.panelBottom),
      panelRim: mix(panelRim, other.panelRim),
      glassTop: mix(glassTop, other.glassTop),
      glassBottom: mix(glassBottom, other.glassBottom),
      glassRim: mix(glassRim, other.glassRim),
      glassBase: mix(glassBase, other.glassBase),
      glassFill: [
        for (var i = 0; i < glassFill.length; i++)
          mix(glassFill[i], other.glassFill[i]),
      ],
      glassBlur: glassBlur + (other.glassBlur - glassBlur) * t,
      shadow: mix(shadow, other.shadow),
      panelRing: mix(panelRing, other.panelRing),
      glassRing: mix(glassRing, other.glassRing),
      glassInnerTop: mix(glassInnerTop, other.glassInnerTop),
      glassInnerBottom: mix(glassInnerBottom, other.glassInnerBottom),
      glassSaturate: glassSaturate + (other.glassSaturate - glassSaturate) * t,
      glassBrightness:
          glassBrightness + (other.glassBrightness - glassBrightness) * t,
    );
  }
}
