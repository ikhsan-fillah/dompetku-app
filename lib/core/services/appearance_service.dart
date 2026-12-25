import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import 'shared_prefs_service.dart';

/// Pilihan tema. Tally klasik adalah bawaan; Dune hanya tampil bila dipilih.
enum Appearance {
  classic('klasik', 'Tally klasik'),
  duneNight('dune-malam', 'Dune Malam'),
  duneDay('dune-siang', 'Dune Siang');

  const Appearance(this.storageValue, this.label);

  final String storageValue;

  /// Nama Indonesia, sekaligus kunci terjemahan.
  final String label;

  bool get isDune => this != classic;

  static Appearance parse(String? value) => values.firstWhere(
    (appearance) => appearance.storageValue == value,
    orElse: () => classic,
  );
}

class AppearanceService extends GetxService {
  AppearanceService(this._preferences);

  final SharedPrefsService _preferences;
  final _current = Appearance.classic.obs;

  /// Lama perpindahan halaman: klasik tetap bawaan Get, Dune sedikit lebih
  /// panjang supaya gerak kedalamannya terasa.
  static const classicTransition = Duration(milliseconds: 300);
  static const duneTransition = Duration(milliseconds: 320);

  @override
  void onInit() {
    super.onInit();
    ever(_current, (_) => _applyTransitionDuration());
  }

  void _applyTransitionDuration() {
    // Tanpa GetMaterialApp (mis. tes unit) tidak ada yang perlu diatur.
    if (!Get.isRegistered<GetMaterialController>()) return;
    Get.config(
      defaultDurationTransition: _current.value.isDune
          ? duneTransition
          : classicTransition,
    );
  }

  Appearance get current => _current.value;

  Future<void> load() async {
    _current.value = Appearance.parse(await _preferences.getAppearance());
    _applyTransitionDuration();
  }

  /// Tampilan langsung berganti; bila gagal tersimpan, kembali ke sebelumnya.
  Future<bool> select(Appearance value) async {
    final previous = _current.value;
    if (previous == value) return true;
    _current.value = value;
    try {
      await _preferences.setAppearance(value.storageValue);
      return true;
    } catch (_) {
      _current.value = previous;
      return false;
    }
  }

  /// Dipanggil setelah "Hapus semua data", saat preferensi sudah kosong.
  static void resetIfRegistered() {
    if (!Get.isRegistered<AppearanceService>()) return;
    Get.find<AppearanceService>()._current.value = Appearance.classic;
  }
}

/// Membangun ulang anaknya saat tema berganti. Tanpa [AppearanceService]
/// (misalnya di tes halaman lama) selalu memakai Tally klasik.
class AppearanceBuilder extends StatelessWidget {
  const AppearanceBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, Appearance appearance) builder;

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<AppearanceService>()) {
      return builder(context, Appearance.classic);
    }
    final service = Get.find<AppearanceService>();
    return Obx(() => builder(context, service.current));
  }
}
