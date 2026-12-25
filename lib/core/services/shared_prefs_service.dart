import 'package:shared_preferences/shared_preferences.dart';

class SharedPrefsService {
  static const _kIsRegistered = 'isRegistered';
  static const _kBiometricEnabled = 'biometricEnabled';
  static const _kBiometricFailureCount = 'biometricFailureCount';
  static const _kBiometricLockedUntil = 'biometricLockedUntil';
  static const _kThemeMode = 'themeMode';
  static const _kAppearance = 'tampilan';
  static const _kLastPayment = 'metodeTerakhir';
  static const _kHideBalance = 'sembunyikanSaldo';
  static const _kRecapsOpened = 'rekapDibuka';
  static const _kNewMedals = 'medaliBaru';
  static const _kProfileCovers = 'sampulProfil';
  static const _kDisplayName = 'displayName';
  static const _kAutoLockSeconds = 'autoLockSeconds';
  static const _kLanguage = 'language';
  static const _kWidgetHideAmounts = 'widgetHideAmounts';
  static const _kDailyReminder = 'dailyReminderEnabled';
  static const _kDailyReminderMinutes = 'dailyReminderMinutes';
  static const _kRecurringReminderMinutes = 'recurringReminderMinutes';
  static const _kLastBackupAt = 'lastBackupAt';
  static const _kDraftNotifications = 'draftNotifications';
  static const _kFabHintSeen = 'fabHintSeen';

  Future<bool> getIsRegistered() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kIsRegistered) ?? false;
  }

  Future<void> setIsRegistered(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kIsRegistered, value);
  }

  Future<bool> getBiometricEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kBiometricEnabled) ?? false;
  }

  Future<void> setBiometricEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kBiometricEnabled, value);
  }

  Future<int> getBiometricFailureCount() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kBiometricFailureCount) ?? 0;
  }

  Future<void> setBiometricFailureCount(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kBiometricFailureCount, value);
  }

  Future<DateTime?> getBiometricLockedUntil() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_kBiometricLockedUntil);
    return value == null ? null : DateTime.tryParse(value);
  }

  Future<void> setBiometricLockedUntil(DateTime? value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value == null) {
      await prefs.remove(_kBiometricLockedUntil);
    } else {
      await prefs.setString(
        _kBiometricLockedUntil,
        value.toUtc().toIso8601String(),
      );
    }
  }

  Future<String> getThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kThemeMode) ?? 'system';
  }

  Future<void> setThemeMode(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kThemeMode, value);
  }

  /// Pilihan tema (klasik, dune-malam, dune-siang). Sengaja bukan 'themeMode',
  /// karena kunci lama itu bisa berisi 'system' atau 'dark'.
  Future<String?> getAppearance() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kAppearance);
  }

  /// Metode pembayaran terakhir yang dicatat, "metode|penyedia" (penyedia boleh
  /// kosong). Dibaca oleh form Catat supaya metode yang sama langsung terpilih.
  Future<String?> getLastPayment() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kLastPayment);
  }

  Future<void> setLastPayment(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLastPayment, value);
  }

  /// Bulan (`yyyy-MM`) yang rekap bulanannya sudah dibuka, untuk medali.
  Future<Set<String>> getRecapsOpened() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_kRecapsOpened) ?? const []).toSet();
  }

  Future<void> addRecapOpened(String month) async {
    final prefs = await SharedPreferences.getInstance();
    final current = (prefs.getStringList(_kRecapsOpened) ?? const []).toSet();
    if (current.add(month)) {
      await prefs.setStringList(_kRecapsOpened, current.toList());
    }
  }

  /// Medali yang baru didapat dan belum dilihat di halaman Medali.
  Future<Set<String>> getNewMedals() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_kNewMedals) ?? const []).toSet();
  }

  Future<void> setNewMedals(Set<String> keys) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kNewMedals, keys.toList());
  }

  Future<bool> getHideBalance() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kHideBalance) ?? false;
  }

  Future<void> setHideBalance(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kHideBalance, value);
  }

  Future<void> setAppearance(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kAppearance, value);
  }

  /// Pilihan sampul Profil tema Dune (JSON, lihat ProfileCoverService).
  Future<String?> getProfileCovers() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kProfileCovers);
  }

  Future<void> setProfileCovers(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kProfileCovers, value);
  }

  Future<String> getDisplayName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kDisplayName) ?? '';
  }

  Future<void> setDisplayName(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kDisplayName, value);
  }

  Future<int> getAutoLockSeconds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kAutoLockSeconds) ?? 0;
  }

  Future<void> setAutoLockSeconds(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kAutoLockSeconds, value);
  }

  Future<String> getLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kLanguage) ?? 'id';
  }

  Future<void> setLanguage(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLanguage, value);
  }

  /// Widget layar utama menyamarkan nominal (bawaan: ya, karena app dikunci).
  Future<bool> getWidgetHideAmounts() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kWidgetHideAmounts) ?? true;
  }

  Future<void> setWidgetHideAmounts(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kWidgetHideAmounts, value);
  }

  /// Pengingat harian "Sudah catat pengeluaran hari ini?" (bawaan: aktif).
  Future<bool> getDailyReminderEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kDailyReminder) ?? true;
  }

  Future<void> setDailyReminderEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kDailyReminder, value);
  }

  /// Jam pengingat harian dalam menit sejak tengah malam (bawaan 21.00).
  Future<int> getDailyReminderMinutes() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getInt(_kDailyReminderMinutes) ?? 21 * 60;
    return value.clamp(0, 24 * 60 - 1);
  }

  Future<void> setDailyReminderMinutes(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kDailyReminderMinutes, value);
  }

  /// Jam pengingat transaksi berulang dalam menit sejak tengah malam
  /// (bawaan 08.00). Satu jam untuk semua aturan.
  Future<int> getRecurringReminderMinutes() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getInt(_kRecurringReminderMinutes) ?? 8 * 60;
    return value.clamp(0, 24 * 60 - 1);
  }

  Future<void> setRecurringReminderMinutes(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kRecurringReminderMinutes, value);
  }

  /// Waktu cadangan .tally terakhir dibuat di HP ini.
  Future<DateTime?> getLastBackupAt() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_kLastBackupAt);
    return value == null ? null : DateTime.tryParse(value)?.toLocal();
  }

  Future<void> setLastBackupAt(DateTime value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLastBackupAt, value.toUtc().toIso8601String());
  }

  /// Notifikasi saat pembayaran terdeteksi jadi draf (bawaan: aktif).
  /// Petunjuk "tahan tombol tambah" sudah pernah ditampilkan.
  Future<bool> getFabHintSeen() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kFabHintSeen) ?? false;
  }

  Future<void> setFabHintSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kFabHintSeen, true);
  }

  Future<bool> getDraftNotificationsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kDraftNotifications) ?? true;
  }

  Future<void> setDraftNotificationsEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kDraftNotifications, value);
  }

  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
