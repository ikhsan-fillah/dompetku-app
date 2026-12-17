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

  static void reset() => _transactionId = null;
}
