import 'package:get/get.dart';

import 'shared_prefs_service.dart';

/// Sembunyikan saldo di Beranda (ikon mata). Pilihannya tersimpan di HP dan
/// dipakai kedua tampilan, klasik dan Dune.
class BalancePrivacyService extends GetxService {
  BalancePrivacyService(this._preferences);

  final SharedPrefsService _preferences;
  final hidden = false.obs;

  /// Pengganti nominal saat disembunyikan.
  static const mask = 'Rp ••••••';

  Future<void> load() async {
    try {
      hidden.value = await _preferences.getHideBalance();
    } catch (_) {
      hidden.value = false;
    }
  }

  Future<void> toggle() async {
    final next = !hidden.value;
    hidden.value = next;
    try {
      await _preferences.setHideBalance(next);
    } catch (_) {
      hidden.value = !next;
    }
  }

  /// [value] diformat, atau [mask] bila disembunyikan.
  String show(int value, String Function(int value) format) =>
      hidden.value ? mask : format(value);

  /// Dipakai halaman: tanpa layanan terdaftar (misalnya di tes halaman lama)
  /// nominal selalu tampil. Membaca [hidden] di dalam Obx supaya ikut berubah.
  static String format(int value, String Function(int value) format) =>
      Get.isRegistered<BalancePrivacyService>()
      ? Get.find<BalancePrivacyService>().show(value, format)
      : format(value);

  static bool get isHidden =>
      Get.isRegistered<BalancePrivacyService>() &&
      Get.find<BalancePrivacyService>().hidden.value;

  /// Dipanggil setelah "Hapus semua data", saat preferensi sudah kosong.
  static void resetIfRegistered() {
    if (!Get.isRegistered<BalancePrivacyService>()) return;
    Get.find<BalancePrivacyService>().hidden.value = false;
  }
}
