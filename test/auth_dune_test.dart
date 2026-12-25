import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/pin_service.dart';
import 'package:dompetku_app/core/services/biometric_service.dart';
import 'package:dompetku_app/core/services/secure_storage_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/features/auth/controllers/auth_controller.dart';
import 'package:dompetku_app/features/auth/models/app_session_model.dart';
import 'package:dompetku_app/features/auth/pages/biometric_setup_page.dart';
import 'package:dompetku_app/features/auth/pages/biometric_unlock_page.dart';
import 'package:dompetku_app/features/auth/pages/login_page.dart';
import 'package:dompetku_app/features/auth/pages/pin_create_page.dart';
import 'package:dompetku_app/features/auth/repositories/session_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Sessions implements SessionRepository {
  var _session = const AppSessionModel(
    isRegistered: true,
    biometricEnabled: true,
    biometricFailureCount: 0,
  );

  @override
  Future<AppSessionModel> read() async => _session;

  @override
  Future<void> setRegistered(bool value) async {}

  @override
  Future<void> setBiometricEnabled(bool value) async {}

  @override
  Future<void> saveBiometricFailureState({
    required int count,
    DateTime? lockedUntil,
  }) async {
    _session = AppSessionModel(
      isRegistered: true,
      biometricEnabled: true,
      biometricFailureCount: count,
      biometricLockedUntil: lockedUntil,
    );
  }
}

class _Biometric implements BiometricService {
  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<bool> authenticate() async => false;
}

class _Storage extends SecureStorageService {
  final store = <String, String>{};

  @override
  Future<void> write({required String key, required String value}) async =>
      store[key] = value;

  @override
  Future<String?> read(String key) async => store[key];

  @override
  Future<void> delete(String key) async => store.remove(key);
}

void main() {
  tearDown(Get.reset);

  Future<void> show(
    WidgetTester tester,
    Widget page,
    Appearance appearance,
    double scale,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final service = AppearanceService(SharedPrefsService());
    await service.select(appearance);
    Get.put(service);
    final auth = AuthController(_Sessions(), _Biometric());
    await auth.markRegistered();
    Get.put(auth);
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: true,
            textScaler: TextScaler.linear(scale),
          ),
          child: child!,
        ),
        home: page,
      ),
    );
    await tester.pumpAndSettle();
  }

  // Teks judul per tema: klasik, Dune.
  final pages = <String, (Widget Function(), String, String)>{
    'Mulai': (
      () => const LoginPage(),
      'Mulai kelola uangmu',
      'Mulai kelola uangmu',
    ),
    'Pasang kunci': (
      () => const BiometricSetupPage(),
      'Pasang kunci dulu.',
      'Pasang kunci dulu',
    ),
    'Buka kunci': (
      () => const BiometricUnlockPage(),
      'Verifikasi untuk membuka',
      'Sentuh untuk masuk',
    ),
    'Buat PIN': (
      () => PinCreatePage(pinService: PinService(_Storage()), onCreated: () {}),
      'Buat PIN',
      'Buat PIN',
    ),
  };

  for (final entry in pages.entries) {
    for (final appearance in Appearance.values) {
      for (final scale in [1.0, 1.3]) {
        testWidgets(
          '${entry.key} $appearance @ $scale: tampil tanpa overflow',
          (tester) async {
            await show(tester, entry.value.$1(), appearance, scale);
            final isDune =
                appearance == Appearance.duneNight ||
                appearance == Appearance.duneDay;
            expect(
              find.text(isDune ? entry.value.$3 : entry.value.$2),
              findsOneWidget,
            );
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }

  testWidgets('Dune: keypad PIN tetap bisa dipakai membuat PIN', (
    tester,
  ) async {
    final pins = PinService(_Storage());
    var created = false;
    await show(
      tester,
      PinCreatePage(pinService: pins, onCreated: () => created = true),
      Appearance.duneNight,
      1,
    );
    for (final digit in '123456123456'.split('')) {
      await tester.tap(find.text(digit).first);
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(created, isTrue);
    expect(await pins.verify('123456'), isTrue);
  });
}
