import 'package:shared_preferences/shared_preferences.dart';

/// Pilihan bentuk grafik tren di Laporan: batang (bawaan) atau garis.
/// Disimpan supaya pilihan bertahan antar buka.
abstract final class TrendStylePreference {
  static const _key = 'grafikTrenGaris';

  static Future<bool> loadAsLine() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_key) ?? false;
  }

  static Future<void> saveAsLine(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, value);
  }
}
