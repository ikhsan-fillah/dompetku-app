import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FailingPrefs extends SharedPrefsService {
  @override
  Future<void> setAppearance(String value) async => throw StateError('penuh');
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(Get.reset);

  test('pemasangan baru dan pembaruan app memakai Tally klasik', () async {
    // Versi lama bisa menyimpan themeMode 'dark'; itu tidak boleh memicu Dune.
    SharedPreferences.setMockInitialValues({'themeMode': 'dark'});
    final service = AppearanceService(SharedPrefsService());
    await service.load();
    expect(service.current, Appearance.classic);
  });

  test('nilai tak dikenal kembali ke klasik', () {
    expect(Appearance.parse('dune-senja'), Appearance.classic);
  });

  for (final appearance in Appearance.values) {
    test('pilihan ${appearance.storageValue} bertahan', () async {
      final prefs = SharedPrefsService();
      await AppearanceService(prefs).select(Appearance.duneNight);
      final service = AppearanceService(prefs);
      await service.load();
      expect(await service.select(appearance), isTrue);
      final reopened = AppearanceService(prefs);
      await reopened.load();
      expect(reopened.current, appearance);
    });
  }

  test('gagal menyimpan mengembalikan tema sebelumnya', () async {
    final service = AppearanceService(_FailingPrefs());
    expect(await service.select(Appearance.duneDay), isFalse);
    expect(service.current, Appearance.classic);
  });

  test('hapus semua data mengembalikan tema klasik', () async {
    final service = Get.put(AppearanceService(SharedPrefsService()));
    await service.select(Appearance.duneNight);
    AppearanceService.resetIfRegistered();
    expect(service.current, Appearance.classic);
  });
}
