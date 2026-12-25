import 'package:shared_preferences/shared_preferences.dart';

/// Pengaturan auto-detect: app yang dipantau dan mode simpan otomatis.
class AutoDetectSettings {
  static const _kSaveAuto = 'autoDetectSaveAuto';

  /// Nama sumber yang dimatikan, dipisah koma. Kotlin membaca kunci yang sama
  /// dari `FlutterSharedPreferences` (`flutter.deteksiMati`).
  static const offSourcesKey = 'deteksiMati';

  static const monitoredApps = {
    'id.co.bca.mobile',
    'com.gojek.gopay',
    'com.gojek.app',
    'com.shopee.id',
    'id.dana',
    'id.co.bri.brimo',
    'com.jago.digitalBanking',
    'ovo.id',
    'com.telkom.mwallet',
    'id.bmri.livin',
    'src.com.bni',
    'com.bsm.activity2',
    'com.bcadigital.blu',
    'id.co.bankbkemobile.digitalbank',
    'com.btpn.dc',
  };

  Future<Set<String>> getApps() async => monitoredApps;

  Future<bool> getSaveAuto() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kSaveAuto) ?? false;
  }

  Future<void> setSaveAuto(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kSaveAuto, value);
  }

  /// Sumber (nama dari `NotificationParser`, mis. `GoPay`) yang dimatikan.
  /// Bawaan semua menyala.
  Future<Set<String>> getOffSources() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(offSourcesKey) ?? '';
    return {
      for (final part in raw.split(','))
        if (part.trim().isNotEmpty) part.trim(),
    };
  }

  Future<void> setSourceEnabled(String source, bool on) async {
    final prefs = await SharedPreferences.getInstance();
    final off = await getOffSources();
    if (on) {
      off.remove(source);
    } else {
      off.add(source);
    }
    if (off.isEmpty) {
      await prefs.remove(offSourcesKey);
    } else {
      await prefs.setString(offSourcesKey, (off.toList()..sort()).join(','));
    }
  }
}
