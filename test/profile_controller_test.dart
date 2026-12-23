import 'package:dompetku_app/core/database/app_database.dart';
import 'package:dompetku_app/core/services/local_data_reset_service.dart';
import 'package:dompetku_app/core/services/secure_storage_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/services/biometric_service.dart';
import 'package:dompetku_app/features/auth/controllers/auth_controller.dart';
import 'package:dompetku_app/features/auth/models/app_session_model.dart';
import 'package:dompetku_app/features/auth/repositories/session_repository.dart';
import 'package:dompetku_app/features/profile/controllers/profile_controller.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository.dart';
import 'package:dompetku_app/core/utils/date_range.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_test/flutter_test.dart';

class _FakeSharedPrefsService extends SharedPrefsService {
  bool biometric = false;
  String theme = 'light';
  String name = '';
  String language = 'id';
  int autoLock = 0;
  bool failBiometricWrite = false;
  bool failAutoLockWrite = false;
  bool failThemeWrite = false;

  @override
  Future<bool> getBiometricEnabled() async => biometric;

  @override
  Future<String> getThemeMode() async => theme;

  @override
  Future<String> getDisplayName() async => name;

  @override
  Future<String> getLanguage() async => language;

  @override
  Future<void> setLanguage(String value) async {
    language = value;
  }

  @override
  Future<int> getAutoLockSeconds() async => autoLock;

  @override
  Future<void> setBiometricEnabled(bool value) async {
    if (failBiometricWrite) throw StateError('write failed');
    biometric = value;
  }

  @override
  Future<void> setThemeMode(String value) async {
    if (failThemeWrite) throw StateError('write failed');
    theme = value;
  }

  @override
  Future<void> setDisplayName(String value) async {
    name = value;
  }

  @override
  Future<void> setAutoLockSeconds(int value) async {
    if (failAutoLockWrite) throw StateError('write failed');
    autoLock = value;
  }
}

class _FakeAppDatabase extends AppDatabase {
  @override
  Future<void> deleteDatabaseFile() async {}
}

class _FakeSecureStorage extends SecureStorageService {
  @override
  Future<void> deleteAll() async {}
}

class _FakeResetService extends LocalDataResetService {
  _FakeResetService()
    : super(
        _FakeAppDatabase(),
        _FakeSharedPrefsService(),
        _FakeSecureStorage(),
      );

  bool fail = false;
  int calls = 0;

  @override
  Future<void> resetAll() async {
    calls++;
    if (fail) throw StateError('reset failed');
  }
}

class _FakeSessionRepository implements SessionRepository {
  @override
  Future<AppSessionModel> read() async => const AppSessionModel(
    isRegistered: true,
    biometricEnabled: true,
    biometricFailureCount: 0,
  );

  @override
  Future<void> saveBiometricFailureState({
    required int count,
    DateTime? lockedUntil,
  }) async {}

  @override
  Future<void> setBiometricEnabled(bool value) async {}

  @override
  Future<void> setRegistered(bool value) async {}
}

class _FakeBiometricService implements BiometricService {
  @override
  Future<bool> authenticate() async => true;

  @override
  Future<bool> isAvailable() async => true;
}

class _FakeAuthController extends AuthController {
  _FakeAuthController()
    : super(_FakeSessionRepository(), _FakeBiometricService());

  int lockCalls = 0;

  @override
  void lock() {
    lockCalls++;
    super.lock();
  }
}

void main() {
  late _FakeSharedPrefsService preferences;
  late _FakeResetService resetService;
  late ProfileController controller;
  late List<ThemeMode> appliedThemes;
  late List<String> appliedLanguages;

  setUp(() {
    preferences = _FakeSharedPrefsService();
    resetService = _FakeResetService();
    appliedThemes = [];
    appliedLanguages = [];
    controller = ProfileController(
      preferences,
      resetService: resetService,
      themeApplier: appliedThemes.add,
      languageApplier: appliedLanguages.add,
    );
  });

  test('load membaca preferensi profil', () async {
    preferences.biometric = true;
    preferences.theme = 'light';
    preferences.name = '  Ikhsan  ';
    preferences.autoLock = 300;

    await controller.load();

    expect(controller.biometricEnabled.value, isTrue);
    expect(controller.themeMode.value, 'light');
    expect(controller.displayName.value, '  Ikhsan  ');
    expect(controller.autoLockSeconds.value, 300);
  });

  test('load memakai nilai langsung untuk durasi tidak valid', () async {
    preferences.autoLock = 42;

    await controller.load();

    expect(controller.autoLockSeconds.value, 0);
  });

  test('load menormalkan tema tidak dikenal menjadi sistem', () async {
    preferences.theme = 'ungu';

    await controller.load();

    expect(controller.themeMode.value, 'light');
    expect(preferences.theme, 'light');
  });

  test('setBiometricEnabled menyimpan dan memperbarui state', () async {
    final saved = await controller.setBiometricEnabled(true);

    expect(saved, isTrue);
    expect(preferences.biometric, isTrue);
    expect(controller.biometricEnabled.value, isTrue);
    expect(controller.savingBiometric.value, isFalse);
    expect(controller.error.value, isNull);
  });

  test('setBiometricEnabled menyimpan nilai false', () async {
    preferences.biometric = true;
    controller.biometricEnabled.value = true;

    final saved = await controller.setBiometricEnabled(false);

    expect(saved, isTrue);
    expect(preferences.biometric, isFalse);
    expect(controller.biometricEnabled.value, isFalse);
  });

  test('setBiometricEnabled menangani kegagalan penyimpanan', () async {
    preferences.failBiometricWrite = true;

    final saved = await controller.setBiometricEnabled(true);

    expect(saved, isFalse);
    expect(controller.biometricEnabled.value, isFalse);
    expect(controller.savingBiometric.value, isFalse);
    expect(controller.error.value, 'Gagal menyimpan pengaturan biometrik.');
  });

  test('setDisplayName menormalisasi lalu menyimpan nama', () async {
    await controller.setDisplayName('  Ikhsan   Fillah  ');

    expect(controller.displayName.value, 'Ikhsan Fillah');
    expect(preferences.name, 'Ikhsan Fillah');
    expect(controller.greetingName, 'Ikhsan Fillah');
    expect(controller.initial, 'I');
  });

  test('setThemeMode menyimpan dan menerapkan tema', () async {
    final saved = await controller.setThemeMode('dark');

    expect(saved, isTrue);
    expect(controller.themeMode.value, 'dark');
    expect(preferences.theme, 'dark');
    expect(appliedThemes, [ThemeMode.dark]);
    expect(controller.savingTheme.value, isFalse);
    expect(controller.error.value, isNull);
  });

  test('setThemeMode menolak nilai tidak valid', () async {
    final saved = await controller.setThemeMode('biru');

    expect(saved, isFalse);
    expect(controller.themeMode.value, 'light');
    expect(preferences.theme, 'light');
    expect(appliedThemes, isEmpty);
  });

  test('setThemeMode menangani kegagalan penyimpanan', () async {
    preferences.failThemeWrite = true;

    final saved = await controller.setThemeMode('dark');

    expect(saved, isFalse);
    expect(controller.themeMode.value, 'light');
    expect(appliedThemes, isEmpty);
    expect(controller.savingTheme.value, isFalse);
    expect(controller.error.value, 'Gagal menyimpan tema.');
  });

  test('themeModeFor memetakan nilai tersimpan ke ThemeMode', () {
    expect(ProfileController.themeModeFor('light'), ThemeMode.light);
    expect(ProfileController.themeModeFor('dark'), ThemeMode.dark);
    expect(ProfileController.themeModeFor('tidak-dikenal'), ThemeMode.light);
  });

  test('setAutoLockSeconds menyimpan durasi yang valid', () async {
    final saved = await controller.setAutoLockSeconds(60);

    expect(saved, isTrue);
    expect(preferences.autoLock, 60);
    expect(controller.autoLockSeconds.value, 60);
    expect(controller.savingAutoLock.value, isFalse);
    expect(controller.error.value, isNull);
  });

  test('setAutoLockSeconds menolak durasi yang tidak tersedia', () async {
    final saved = await controller.setAutoLockSeconds(42);

    expect(saved, isFalse);
    expect(preferences.autoLock, 0);
    expect(controller.autoLockSeconds.value, 0);
  });

  test('setAutoLockSeconds menangani kegagalan penyimpanan', () async {
    preferences.failAutoLockWrite = true;

    final saved = await controller.setAutoLockSeconds(300);

    expect(saved, isFalse);
    expect(controller.autoLockSeconds.value, 0);
    expect(controller.savingAutoLock.value, isFalse);
    expect(controller.error.value, 'Gagal menyimpan durasi kunci otomatis.');
  });

  test('resetAllData menghapus data dan mengatur ulang state profil', () async {
    controller.biometricEnabled.value = true;
    controller.themeMode.value = 'dark';
    controller.displayName.value = 'Ikhsan';
    controller.autoLockSeconds.value = 900;

    final reset = await controller.resetAllData();

    expect(reset, isTrue);
    expect(resetService.calls, 1);
    expect(controller.biometricEnabled.value, isFalse);
    expect(controller.themeMode.value, 'light');
    expect(appliedThemes.last, ThemeMode.light);
    expect(controller.displayName.value, isEmpty);
    expect(controller.autoLockSeconds.value, 0);
    expect(controller.resettingData.value, isFalse);
    expect(controller.error.value, isNull);
  });

  test('resetAllData menangani kegagalan reset', () async {
    resetService.fail = true;

    final reset = await controller.resetAllData();

    expect(reset, isFalse);
    expect(resetService.calls, 1);
    expect(controller.resettingData.value, isFalse);
    expect(controller.error.value, 'Gagal menghapus semua data. Coba lagi.');
  });

  test('resetAllData gagal tanpa layanan reset', () async {
    final controllerWithoutReset = ProfileController(preferences);

    final reset = await controllerWithoutReset.resetAllData();

    expect(reset, isFalse);
  });

  test('lockApp mencabut akses tanpa mereset preferensi profil', () async {
    final auth = _FakeAuthController()..unlock();
    final controller = ProfileController(preferences, authController: auth);
    controller.displayName.value = 'Ikhsan';
    controller.autoLockSeconds.value = 300;

    final locked = await controller.lockApp();

    expect(locked, isTrue);
    expect(auth.lockCalls, 1);
    expect(auth.isUnlocked.value, isFalse);
    expect(controller.displayName.value, 'Ikhsan');
    expect(controller.autoLockSeconds.value, 300);
    expect(controller.lockingApp.value, isFalse);
  });

  test('lockApp gagal bila AuthController tidak tersedia', () async {
    expect(await controller.lockApp(), isFalse);
    expect(controller.lockingApp.value, isFalse);
  });

  test('bahasa bawaan Indonesia dan load membaca bahasa tersimpan', () async {
    await controller.load();
    expect(controller.language.value, 'id');

    preferences.language = 'en';
    await controller.load();
    expect(controller.language.value, 'en');
  });

  test('load mengganti bahasa tak dikenal menjadi Indonesia', () async {
    preferences.language = 'fr';

    await controller.load();

    expect(controller.language.value, 'id');
  });

  test('setLanguage menyimpan pilihan dan menerapkan bahasa', () async {
    final saved = await controller.setLanguage('en');

    expect(saved, isTrue);
    expect(preferences.language, 'en');
    expect(controller.language.value, 'en');
    expect(appliedLanguages, ['en']);
  });

  test('setLanguage menolak kode bahasa tidak dikenal', () async {
    final saved = await controller.setLanguage('fr');

    expect(saved, isFalse);
    expect(preferences.language, 'id');
    expect(appliedLanguages, isEmpty);
  });

  test('resetAllData mengembalikan bahasa ke Indonesia', () async {
    await controller.setLanguage('en');
    appliedLanguages.clear();

    await controller.resetAllData();

    expect(controller.language.value, 'id');
    expect(appliedLanguages, ['id']);
  });

  test(
    'sinceLabel: kosong sebelum ada transaksi, lalu "Mencatat sejak"',
    () async {
      final preferences = _FakeSharedPrefsService();
      final empty = ProfileController(
        preferences,
        transactions: _SinceTransactions(null),
      );
      await empty.loadTransactionCount();
      expect(empty.sinceLabel, isNull);

      final filled = ProfileController(
        preferences,
        transactions: _SinceTransactions(DateTime(2026, 5, 14)),
      );
      await filled.loadTransactionCount();
      expect(filled.sinceLabel, 'Mencatat sejak Mei 2026');
    },
  );
}

class _SinceTransactions implements TransactionRepository {
  _SinceTransactions(this.first);
  final DateTime? first;

  @override
  Future<int> count({DateRange? range}) async => first == null ? 0 : 3;

  @override
  Future<DateTime?> firstTransactionDate() async => first;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
