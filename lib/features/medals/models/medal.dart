/// 12 medali. `asset` memakai nama berkas gambar (`medali-<asset>.webp`).
enum MedalKey {
  tikusGurun('tikus-gurun'),
  tetesAir('tetes-air'),
  cincinAir('cincin-air'),
  pintuSietch('pintu-sietch'),
  mawCacing('maw-cacing'),
  thumper('thumper'),
  bulanKembar('bulan-kembar'),
  pisauKris('pisau-kris'),
  kelelawarCielago('kelelawar-cielago'),
  elangGurun('elang-gurun'),
  ornitopter('ornitopter'),
  troutPasir('trout-pasir');

  const MedalKey(this.asset);

  /// Kunci yang disimpan di tabel `medals` dan nama berkas gambar.
  final String asset;

  static MedalKey? fromAsset(String value) {
    for (final key in values) {
      if (key.asset == value) return key;
    }
    return null;
  }
}

/// Medali yang sudah didapat dan kapan.
class EarnedMedal {
  const EarnedMedal({required this.key, required this.earnedAt});

  final MedalKey key;
  final DateTime earnedAt;
}
