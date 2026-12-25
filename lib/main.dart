import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:flutter/services.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'app/bindings/initial_binding.dart';
import 'app/routes/app_pages.dart';
import 'app/routes/app_routes.dart';
import 'core/services/app_lock_service.dart';
import 'core/i18n/app_language.dart';
import 'core/i18n/app_translations.dart';
import 'core/services/app_version.dart';
import 'core/services/appearance_service.dart';
import 'core/services/balance_privacy_service.dart';
import 'core/services/data_refresh_service.dart';
import 'core/services/day_change_watcher.dart';
import 'core/services/shared_prefs_service.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/controllers/auth_controller.dart';
import 'features/autodetect/services/auto_detect_service.dart';
import 'features/profile/services/profile_cover_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemStatusBarContrastEnforced: false,
    ),
  );
  await AppVersion.init();
  final language = await SharedPrefsService().getLanguage();
  // Dimuat sebelum runApp supaya frame pertama sudah memakai tema pilihan.
  final appearance = AppearanceService(SharedPrefsService());
  await appearance.load();
  Get.put(appearance, permanent: true);
  Get.put(ProfileCoverService(SharedPrefsService()), permanent: true);
  final privacy = BalancePrivacyService(SharedPrefsService());
  await privacy.load();
  Get.put(privacy, permanent: true);
  runApp(MyApp(language: language));
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, this.language = AppLanguage.defaultCode});

  final String language;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  late final _days = DayChangeWatcher(onNewDay: _onNewDay);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _days.start();
  }

  /// Lewat tengah malam selagi terbuka: layar yang mendengarkan memuat ulang.
  /// Saat terkunci tidak perlu, membuka kunci sudah memuat ulang.
  void _onNewDay() {
    if (!Get.isRegistered<AuthController>() ||
        !Get.isRegistered<DataRefreshService>() ||
        !Get.find<AuthController>().isUnlocked.value) {
      return;
    }
    Get.find<DataRefreshService>().bump();
  }

  @override
  void dispose() {
    _days.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!Get.isRegistered<AuthController>() ||
        !Get.isRegistered<AppLockService>()) {
      return;
    }
    final lockService = Get.find<AppLockService>();
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      lockService.onBackgrounded(DateTime.now());
      return;
    }
    if (state != AppLifecycleState.resumed) return;
    // Jam pewaktu bisa tertinggal selagi ponsel tidur.
    _days.start();

    final auth = Get.find<AuthController>();
    if (auth.biometricEnabled.value && lockService.shouldLock(DateTime.now())) {
      auth.lock();
      lockService.onForegrounded();
      if (Get.currentRoute != AppRoutes.biometricUnlock) {
        Get.offAllNamed(AppRoutes.biometricUnlock);
      }
      return;
    }
    lockService.onForegrounded();
    if (auth.isUnlocked.value && Get.isRegistered<AutoDetectService>()) {
      // Ambil notifikasi yang masuk selagi app tidak mendengarkan.
      unawaited(Get.find<AutoDetectService>().drainPending());
    }
    if (auth.isUnlocked.value && Get.isRegistered<DataRefreshService>()) {
      Get.find<DataRefreshService>().bump();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      translations: AppTranslations(),
      locale: AppLanguage.localeFor(widget.language),
      fallbackLocale: AppLanguage.localeFor(AppLanguage.defaultCode),
      supportedLocales: const [Locale('id', 'ID'), Locale('en', 'US')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: AppTheme.light,
      themeMode: ThemeMode.light,
      initialBinding: InitialBinding(),
      initialRoute: AppRoutes.splash,
      getPages: AppPages.pages,
      // Kartu yang digeser menutup sendiri saat kartu lain dibuka.
      // Ikon bilah status gelap untuk semua halaman klasik. Halaman Dune
      // memasang gayanya sendiri di bawahnya (DuneScope), jadi ikon putih dari
      // halaman Dune tidak tertinggal saat kembali ke klasik.
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
          systemStatusBarContrastEnforced: false,
        ),
        child: SlidableAutoCloseBehavior(child: child ?? const SizedBox()),
      ),
    );
  }
}
