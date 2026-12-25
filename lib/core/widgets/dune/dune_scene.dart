import 'dart:ui' show Color;

import '../../theme/dune/dune_assets.dart';

/// Gambar kecil di atas pemandangan (bulan, medali). Letak dan ukuran pada
/// bingkai 390 lebar.
class DuneSprite {
  const DuneSprite(
    this.art,
    this.dx,
    this.dy,
    this.size, {
    this.tintNight,
    this.tintDay,
  });

  /// Pengali warna gambar (bulan lebih hangat atau lebih gelap) per mode.
  final Color? tintNight;
  final Color? tintDay;

  final DuneArt art;
  final double dx;
  final double dy;
  final double size;
}

/// Pemandangan latar sebuah halaman Dune: gambar, letaknya, dan bayangan
/// turun ke warna latar. Angka mengikuti prototipe (`gen/v7.py`, `baru.py`)
/// pada bingkai 390 × 844; di layar lain letaknya diskalakan menurut lebar.
class DuneScene {
  const DuneScene({
    required this.art,
    this.width = 520,
    this.dx = -65,
    this.dy = -250,
    this.stops = _latarStops,
    this.alphas = _latarAlphas,
    this.tintRgb = const [24, 11, 5],
    this.sprites = const [],
  });

  /// Gambar. Berkas Siang dipilih lewat [DuneArt.resolve].
  final DuneArt art;

  /// Lebar, x, dan y gambar pada bingkai 390 lebar.
  final double width;
  final double dx;
  final double dy;

  /// Letak bayangan (0-1 dari tinggi layar) dan pekatnya di Malam. Titik
  /// ber-alpha 1 di ujung adalah warna latar penuh; bila titik terakhir belum
  /// di 100% sisanya juga warna latar.
  final List<double> stops;
  final List<double> alphas;

  /// Warna bayangan di Malam (RGB).
  final List<int> tintRgb;

  /// Gambar kecil di atas pemandangan, di bawah bayangan tidak: digambar di
  /// atas bayangan supaya tidak ikut gelap.
  final List<DuneSprite> sprites;

  static const _latarStops = [0.0, 0.34, 0.66];
  static const _latarAlphas = [0.6, 0.56, 0.74];

  /// Latar tenang halaman daftar: gurun yang sudah buram.
  const DuneScene.latar({DuneArt art = DuneArt.desertBlur, double dy = -250})
    : this(art: art, dy: dy);

  /// Beranda: gurun senja penuh di belakang gerbang cacing. Bayangannya
  /// digambar sendiri oleh Beranda (sedikit lebih pekat di belakang cacing).
  static const beranda = DuneScene(
    art: DuneArt.desert,
    width: 470,
    dx: -40,
    dy: -175,
  );

  /// Transaksi: gurun jelas di atas, lalu memudar ke latar.
  static const transaksi = DuneScene(
    art: DuneArt.desert,
    width: 390,
    dx: 0,
    dy: -222,
    stops: [0, 0.14, 0.24, 0.40],
    alphas: [0.50, 0.30, 0.22, 1],
    tintRgb: [30, 13, 6],
  );

  /// Anggaran: gurun buram besar, jam pasir di kanan atas.
  static const anggaran = DuneScene(
    art: DuneArt.desertBlur,
    width: 560,
    dx: -120,
    dy: -330,
    stops: [0, 0.26, 0.44, 0.55],
    alphas: [0.72, 0.2, 0.1, 1],
  );

  /// Detail kategori.
  static const kategoriDetail = DuneScene(
    art: DuneArt.desert,
    width: 390,
    dx: 0,
    dy: -128,
    stops: [0, 0.22, 0.3, 0.39, 0.52],
    alphas: [0.42, 0.3, 0.34, 0.74, 1],
    tintRgb: [30, 13, 6],
  );

  /// Tabungan dan halaman air lain: gurun malam buram.
  static const tabungan = DuneScene(
    art: DuneArt.desertNightBlur,
    width: 640,
    dx: -120,
    dy: -370,
    stops: [0, 0.34, 0.7],
    alphas: [0.5, 0.1, 1],
    tintRgb: [14, 12, 16],
  );

  /// Cadangan data.
  static const cadangan = DuneScene(
    art: DuneArt.desertNightBlur,
    width: 640,
    dx: -120,
    dy: -400,
    stops: [0, 0.28, 0.52],
    alphas: [0.5, 0.1, 1],
    tintRgb: [14, 12, 16],
  );

  /// Kalender: malam penuh, isi di tengah ditutup lebih pekat.
  static const kalender = DuneScene(
    art: DuneArt.desertNight,
    width: 520,
    dx: -65,
    dy: 0,
    stops: [0, 0.24, 0.4, 0.74, 1],
    alphas: [0, 0.1, 0.72, 0.72, 0.35],
    tintRgb: [13, 12, 18],
    sprites: [
      DuneSprite(DuneArt.moonLarge, 234, 112, 104),
      DuneSprite(DuneArt.moonSmall, 332, 92, 40),
    ],
  );

  /// Draf dari notifikasi: malam dengan bulan penuh.
  static const draf = DuneScene(
    art: DuneArt.desertNight,
    width: 400,
    dx: -5,
    dy: 0,
    stops: [0, 0.3, 1],
    alphas: [0.35, 0, 0.5],
    tintRgb: [12, 10, 14],
    sprites: [
      DuneSprite(
        DuneArt.moonLargeFull,
        240,
        152,
        166,
        tintNight: Color(0xFFF2E6C0),
        tintDay: Color(0xFFB8AE94),
      ),
    ],
  );

  /// Berulang: gurun siang di Malam dan Siang.
  static const berulang = DuneScene(
    art: DuneArt.desertDay,
    width: 390,
    dx: 0,
    dy: -118,
    stops: [0, 0.22, 0.33, 0.47],
    alphas: [0.2, 0, 0, 1],
    tintRgb: [255, 240, 214],
  );

  /// Transaksi kosong (L60): gurun senja penuh, gelap di atas dan di kaki.
  static const kosongTransaksi = DuneScene(
    art: DuneArt.desert,
    width: 470,
    dx: -40,
    dy: -40,
    stops: [0, 0.34, 0.62, 0.92],
    alphas: [0.66, 0.04, 0.44, 1],
    tintRgb: [30, 13, 6],
  );

  /// Pencarian tanpa hasil (L61).
  static const kosongCari = DuneScene(
    art: DuneArt.desert,
    width: 520,
    dx: -65,
    dy: -210,
    stops: [0, 0.3, 0.62, 0.9],
    alphas: [0.72, 0.5, 0.52, 1],
    tintRgb: [30, 13, 6],
  );

  /// Lembar Urutkan dan saring serta Pilih periode (L13, L25): gurun senja
  /// di balik lembar, dibayangi pekat.
  static const lembarSenja = DuneScene(
    art: DuneArt.desert,
    width: 470,
    dx: -40,
    dy: -120,
    stops: [0, 0.3, 0.75],
    alphas: [0.38, 0.26, 0.6],
    tintRgb: [30, 13, 6],
  );

  /// Lembar Pilih tanggal dan Periode kustom (L26, L27): malam berbintang.
  static const lembarMalam = DuneScene(
    art: DuneArt.desertNight,
    width: 470,
    dx: -40,
    dy: -20,
    stops: [0, 0.4, 0.75],
    alphas: [0.3, 0.2, 0.85],
    tintRgb: [13, 12, 18],
  );

  /// Draf kosong (L64): bulan besar di balik teks, gurun gelap di kaki.
  static const kosongDraf = DuneScene(
    art: DuneArt.moonrise,
    width: 620,
    dx: -115,
    dy: -430,
    stops: [0, 0.3, 0.55, 0.8, 1],
    alphas: [0.58, 0.36, 0.34, 0.84, 0.96],
    tintRgb: [20, 10, 6],
  );

  /// Daftar Rekap: malam buram.
  static const rekapDaftar = DuneScene(art: DuneArt.desertNightBlur, dy: -300);

  static const all = [
    transaksi,
    anggaran,
    kategoriDetail,
    tabungan,
    cadangan,
    kalender,
    draf,
    berulang,
    rekapDaftar,
    DuneScene.latar(),
  ];
}
