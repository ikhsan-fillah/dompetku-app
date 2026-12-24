import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'medal.dart';

/// Teks dan gambar tiap medali. Nama berbeda per tema; syaratnya sama.
extension MedalInfo on MedalKey {
  /// Berkas gambar Dune (kunci gambar = [asset]).
  String get image => 'assets/dune/medali-$asset.webp';

  String get duneName => switch (this) {
    MedalKey.tikusGurun => 'Tikus gurun',
    MedalKey.tetesAir => 'Tetes pertama',
    MedalKey.cincinAir => 'Cincin air',
    MedalKey.pintuSietch => 'Penjaga sietch',
    MedalKey.mawCacing => 'Pemanggil cacing',
    MedalKey.thumper => 'Pemukul thumper',
    MedalKey.bulanKembar => 'Dua bulan',
    MedalKey.pisauKris => 'Pisau kris',
    MedalKey.kelelawarCielago => 'Kurir cielago',
    MedalKey.elangGurun => 'Elang gurun',
    MedalKey.ornitopter => 'Ornitopter',
    MedalKey.troutPasir => 'Trout pasir',
  };

  String get classicName => switch (this) {
    MedalKey.tikusGurun => '30 hari beruntun',
    MedalKey.tetesAir => 'Setoran pertama',
    MedalKey.cincinAir => 'Tiga tujuan',
    MedalKey.pintuSietch => 'Setengah jalan',
    MedalKey.mawCacing => 'Kembali terkendali',
    MedalKey.thumper => 'Empat tagihan',
    MedalKey.bulanKembar => 'Dua rekap',
    MedalKey.pisauKris => 'Penyaring draf',
    MedalKey.kelelawarCielago => '50 draf',
    MedalKey.elangGurun => 'Pemasukan naik',
    MedalKey.ornitopter => 'Perjalanan hemat',
    MedalKey.troutPasir => 'Belanja turun',
  };

  String get requirement => switch (this) {
    MedalKey.tikusGurun => 'Catat 30 hari berturut-turut.',
    MedalKey.tetesAir => 'Setor ke tujuan tabungan untuk pertama kali.',
    MedalKey.cincinAir => 'Punya tiga tujuan tabungan yang belum tercapai.',
    MedalKey.pintuSietch => 'Isi satu tujuan tabungan sampai 50%.',
    MedalKey.mawCacing =>
      'Lewat batas anggaran satu kategori, lalu bulan berikutnya di bawah batas.',
    MedalKey.thumper =>
      'Empat transaksi berulang pengeluaran sudah tercatat dan tidak menunggu draf.',
    MedalKey.bulanKembar => 'Buka rekap dua bulan berurutan.',
    MedalKey.pisauKris => 'Buang 10 draf.',
    MedalKey.kelelawarCielago =>
      'Konfirmasi 50 draf dari notifikasi pembayaran.',
    MedalKey.elangGurun => 'Pemasukan naik tiga bulan berturut-turut.',
    MedalKey.ornitopter =>
      'Selesaikan satu bulan anggaran Transportasi di bawah batas.',
    MedalKey.troutPasir =>
      'Pengeluaran turun 20% atau lebih dari bulan sebelumnya (masing-masing minimal 10 transaksi).',
  };

  /// Syarat singkat untuk tema Dune (dua baris di bawah koin).
  String get duneRequirement => switch (this) {
    MedalKey.tikusGurun => '30 hari mencatat beruntun',
    MedalKey.tetesAir => 'Setoran tabungan pertama',
    MedalKey.cincinAir => '3 tangki tabungan aktif',
    MedalKey.pintuSietch => 'Dana darurat 50%',
    MedalKey.mawCacing => 'Lewat batas lalu kembali di bawahnya',
    MedalKey.thumper => '4 tagihan berulang tepat waktu',
    MedalKey.bulanKembar => 'Rekap 2 bulan berturut-turut',
    MedalKey.pisauKris => 'Hapus 10 draf palsu',
    MedalKey.kelelawarCielago => '50 draf dikonfirmasi',
    MedalKey.elangGurun => 'Pemasukan naik 3 bulan',
    MedalKey.ornitopter => 'Transportasi di bawah anggaran',
    MedalKey.troutPasir => 'Belanja turun 20%',
  };

  /// Urutan koleksi di tema Dune (menurut prototipe).
  static const duneOrder = [
    MedalKey.mawCacing,
    MedalKey.tikusGurun,
    MedalKey.tetesAir,
    MedalKey.cincinAir,
    MedalKey.pintuSietch,
    MedalKey.thumper,
    MedalKey.bulanKembar,
    MedalKey.pisauKris,
    MedalKey.elangGurun,
    MedalKey.ornitopter,
    MedalKey.kelelawarCielago,
    MedalKey.troutPasir,
  ];

  /// Ikon untuk tema klasik, yang tidak memakai gambar Dune.
  IconData get icon => switch (this) {
    MedalKey.tikusGurun => LucideIcons.flame,
    MedalKey.tetesAir => LucideIcons.droplet,
    MedalKey.cincinAir => LucideIcons.target,
    MedalKey.pintuSietch => LucideIcons.flag,
    MedalKey.mawCacing => LucideIcons.undo2,
    MedalKey.thumper => LucideIcons.repeat,
    MedalKey.bulanKembar => LucideIcons.moon,
    MedalKey.pisauKris => LucideIcons.scissors,
    MedalKey.kelelawarCielago => LucideIcons.mailCheck,
    MedalKey.elangGurun => LucideIcons.trendingUp,
    MedalKey.ornitopter => LucideIcons.plane,
    MedalKey.troutPasir => LucideIcons.trendingDown,
  };
}
