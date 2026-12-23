import 'package:dompetku_app/core/services/balance_privacy_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(Get.reset);

  test('saldo tampil di awal', () async {
    final service = BalancePrivacyService(SharedPrefsService());
    await service.load();
    expect(service.hidden.value, isFalse);
    expect(service.show(1500000, (v) => 'Rp $v'), 'Rp 1500000');
  });

  test('sembunyikan bertahan setelah app dibuka lagi', () async {
    final first = BalancePrivacyService(SharedPrefsService());
    await first.load();
    await first.toggle();
    expect(first.hidden.value, isTrue);
    expect(first.show(1500000, (v) => 'Rp $v'), BalancePrivacyService.mask);

    final second = BalancePrivacyService(SharedPrefsService());
    await second.load();
    expect(second.hidden.value, isTrue);
    await second.toggle();
    expect(second.hidden.value, isFalse);
  });

  test('hapus semua data mengembalikan saldo tampil', () async {
    final service = Get.put(BalancePrivacyService(SharedPrefsService()));
    await service.toggle();
    SharedPreferences.setMockInitialValues({});
    BalancePrivacyService.resetIfRegistered();
    expect(service.hidden.value, isFalse);
  });

  test('tanpa layanan terdaftar nominal selalu tampil', () {
    expect(BalancePrivacyService.format(1000, (v) => 'Rp $v'), 'Rp 1000');
  });
}
