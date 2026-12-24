/// Penanda ringan "item ini baru saja dibuat", supaya daftar bisa memberi
/// gerak sekali pada barisnya (mis. cap "Tercatat"). Tidak disimpan ke DB.
abstract final class NewItemSignal {
  static int? _transactionId;

  /// Dipanggil setelah transaksi baru berhasil disimpan.
  static void markTransaction(int id) => _transactionId = id;

  /// True tepat sekali untuk [id] yang ditandai; selanjutnya false.
  static bool takeTransaction(int id) {
    if (_transactionId != id) return false;
    _transactionId = null;
    return true;
  }

  /// Catatan terakhir yang disimpan lewat form, untuk toast Urungkan dan
  /// gerak terbang (W13). Tidak habis dibaca, beda dengan [takeTransaction].
  static ({int id, String title, int amount, bool isIncome})? lastCreated;

  static void reset() {
    _transactionId = null;
    lastCreated = null;
  }
}
