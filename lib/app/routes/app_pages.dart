import 'dart:async';

import '../../core/services/data_refresh_service.dart';
import '../../features/transaction/repositories/transaction_repository.dart';
import 'package:get/get.dart';

import '../../features/auth/controllers/auth_controller.dart';
import '../../features/auth/pages/biometric_setup_page.dart';
import '../../features/auth/pages/biometric_unlock_page.dart';
import '../../features/auth/pages/pin_create_page.dart';
import '../../features/auth/pages/pin_unlock_page.dart';
import '../../features/auth/pages/login_page.dart';
import '../../features/budget/bindings/budget_binding.dart';
import '../../features/budget/views/budget_archive_page.dart';
import '../../features/budget/views/worm_alert_page.dart';
import '../../features/category/controllers/category_controller.dart';
import '../../features/category/controllers/category_detail_controller.dart';
import '../../features/category/pages/category_detail_page.dart';
import '../../features/category/pages/category_manage_page.dart';
import '../../features/autodetect/pages/auto_detect_page.dart';
import '../../features/profile/pages/dune_cover_page.dart';
import '../../features/profile/pages/theme_page.dart';
import '../../core/theme/dune/dune_route_theme.dart';
import '../../core/widgets/dune/dune_motion.dart';
import '../../features/recap/pages/recaps_page.dart';
import '../../features/drafts/controllers/draft_controller.dart';
import '../../features/drafts/pages/drafts_page.dart';
import '../../features/drafts/repositories/draft_repository.dart';
import '../../features/goals/data/goal_repository.dart';
import '../../features/calendar/controllers/calendar_controller.dart';
import '../../features/medals/data/medal_repository.dart';
import '../../features/medals/pages/medals_page.dart';
import '../../features/medals/services/medal_watcher.dart';
import '../../features/calendar/data/no_spend_repository.dart';
import '../../features/calendar/pages/calendar_page.dart';
import '../../features/recurring/controllers/recurring_controller.dart';
import '../../features/recurring/controllers/recurring_form_controller.dart';
import '../../features/recurring/pages/recurring_page.dart';
import '../../features/recurring/repositories/recurring_repository_impl.dart';
import '../../features/receipt/services/ml_kit_receipt_text_recognizer.dart';
import '../../features/receipt/services/receipt_ocr_service.dart';
import '../../features/receipt/views/receipt_review_page.dart';
import '../../features/report/views/report_page.dart';
import '../../features/shell/controllers/main_shell_controller.dart';
import '../../features/shell/pages/main_shell_page.dart';
import '../../features/splash/pages/splash_page.dart';
import '../../features/transaction/controllers/transaction_form_controller.dart';
import 'app_routes.dart';
import '../../features/goals/pages/goals_page.dart';
import '../../features/recurring/services/recurring_reminders.dart';
import '../../features/backup/pages/backup_page.dart';
import '../../features/backup/controllers/backup_controller.dart';
import '../../features/backup/services/backup_service.dart';
import '../../core/database/app_database.dart';
import '../../core/services/shared_prefs_service.dart';
import '../../features/category/repositories/category_repository.dart';
import '../../features/budget/repositories/budget_repository.dart';
import '../../features/drafts/services/draft_notifications.dart';

class AppPages {
  /// Semua halaman memakai transisi kedalaman Dune. Di tampilan klasik transisi
  /// itu menyerahkan ke tema Material, jadi gerak klasik tidak berubah.
  static final pages = _withDepth(<GetPage>[
    GetPage(name: AppRoutes.splash, page: () => const SplashPage()),
    GetPage(name: AppRoutes.login, page: () => const LoginPage()),
    GetPage(
      name: AppRoutes.profileCover,
      page: () => const DuneCoverPage(),
      middlewares: [FinancialRouteGuard()],
      customTransition: DuneDepthTransition(),
    ),
    GetPage(
      name: AppRoutes.home,
      page: () => const MainShellPage(),
      middlewares: [FinancialRouteGuard()],
      binding: BindingsBuilder(() {
        if (!Get.isRegistered<DataRefreshService>()) {
          final refresh = Get.put(DataRefreshService(), permanent: true);
          // Pengingat harian bergantung pada ada/tidaknya transaksi hari ini.
          debounce<int>(refresh.version, (_) {
            if (Get.isRegistered<RecurringReminderService>()) {
              Get.find<RecurringReminderService>().reschedule();
            }
            // Notifikasi dan angka di ikon mengikuti jumlah draf menunggu.
            if (Get.isRegistered<DraftNotificationService>()) {
              Get.find<DraftNotificationService>().refresh();
            }
          }, time: const Duration(seconds: 2));
        }
        if (!Get.isRegistered<MedalWatcher>()) {
          final db = Get.find<AppDatabase>();
          Get.put<MedalRepository>(MedalRepositoryImpl(db), permanent: true);
          Get.put(
            MedalWatcher(
              medals: Get.find<MedalRepository>(),
              transactions: Get.find<TransactionRepository>(),
              budgets: Get.find<BudgetRepository>(),
              categories: Get.find<CategoryRepository>(),
              goals: Get.find<GoalRepository>(),
              rules: () => Get.find<RecurringRepositoryImpl>().getAll(),
              noSpend: Get.find<NoSpendRepository>(),
              drafts: Get.find<DraftRepository>(),
              prefs: Get.find<SharedPrefsService>(),
            ),
            permanent: true,
          );
          // Pemeriksaan pertama setelah aplikasi dibuka.
          unawaited(Get.find<MedalWatcher>().check());
        }
        Get.put(MainShellController());
        Get.lazyPut(
          () => TransactionFormController(
            Get.find(),
            Get.find(),
            ocr: ReceiptOcrService(MlKitReceiptTextRecognizer()),
            drafts: Get.isRegistered<DraftRepository>()
                ? Get.find<DraftRepository>()
                : null,
            preferences: SharedPrefsService(),
          ),
          fenix: true,
        );
        BudgetBinding().dependencies();
      }),
    ),
    GetPage(
      name: AppRoutes.wormAlert,
      page: () => const WormAlertPage(),
      middlewares: [FinancialRouteGuard()],
    ),
    GetPage(
      name: AppRoutes.budgetArchive,
      page: () => const BudgetArchivePage(),
      middlewares: [FinancialRouteGuard()],
      binding: BudgetBinding(),
    ),
    GetPage(
      name: AppRoutes.categories,
      page: () => const CategoryManagePage(),
      middlewares: [FinancialRouteGuard()],
      binding: BindingsBuilder(() {
        if (!Get.isRegistered<CategoryController>()) {
          Get.put(CategoryController(Get.find()));
        }
      }),
    ),
    GetPage(
      name: AppRoutes.categoryDetail,
      page: () => const CategoryDetailPage(),
      middlewares: [FinancialRouteGuard()],
      binding: BindingsBuilder(() {
        Get.put(CategoryDetailController(Get.find(), Get.find()));
      }),
    ),
    GetPage(
      name: AppRoutes.report,
      page: () => const ReportPage(),
      middlewares: [FinancialRouteGuard()],
    ),
    GetPage(
      name: AppRoutes.biometricSetup,
      page: () => const BiometricSetupPage(),
    ),
    GetPage(
      name: AppRoutes.biometricUnlock,
      page: () => const BiometricUnlockPage(),
    ),
    GetPage(
      name: AppRoutes.pinCreate,
      page: () => PinCreatePage(
        pinService: Get.find<AuthController>().pinService,
        onCreated: () => Get.offAllNamed(AppRoutes.home),
      ),
    ),
    GetPage(name: AppRoutes.pinUnlock, page: () => const PinUnlockPage()),
    GetPage(
      name: AppRoutes.backup,
      page: () => const BackupPage(),
      middlewares: [FinancialRouteGuard()],
      binding: BindingsBuilder(() {
        Get.lazyPut(
          () => BackupController(
            backup: BackupService(Get.find<AppDatabase>()),
            preferences: Get.find<SharedPrefsService>(),
            transactions: Get.find<TransactionRepository>(),
            categories: Get.find<CategoryRepository>(),
            budgets: Get.find<BudgetRepository>(),
          ),
        );
      }),
    ),
    GetPage(
      name: AppRoutes.theme,
      page: () => const ThemePage(),
      middlewares: [FinancialRouteGuard()],
    ),
    GetPage(
      name: AppRoutes.goals,
      page: () => const GoalsPage(),
      middlewares: [FinancialRouteGuard()],
    ),
    GetPage(
      name: AppRoutes.calendar,
      page: () => const CalendarPage(),
      middlewares: [FinancialRouteGuard()],
      binding: BindingsBuilder(() {
        Get.put(
          CalendarController(
            Get.find<TransactionRepository>(),
            Get.find<NoSpendRepository>(),
          ),
        );
      }),
    ),
    GetPage(
      name: AppRoutes.medals,
      page: () => const MedalsPage(),
      middlewares: [FinancialRouteGuard()],
    ),
    GetPage(
      name: AppRoutes.recaps,
      page: () => const RecapsPage(),
      middlewares: [FinancialRouteGuard()],
    ),
    GetPage(
      name: AppRoutes.autoDetect,
      page: () => const AutoDetectPage(),
      middlewares: [FinancialRouteGuard()],
    ),
    GetPage(
      name: AppRoutes.drafts,
      page: () => const DraftsPage(),
      middlewares: [FinancialRouteGuard()],
      binding: BindingsBuilder(() {
        Get.put(
          DraftController(
            Get.find<DraftRepository>(),
            Get.find<TransactionRepository>(),
          ),
        );
      }),
    ),
    GetPage(
      name: AppRoutes.recurring,
      page: () => const RecurringPage(),
      middlewares: [FinancialRouteGuard()],
      binding: BindingsBuilder(() {
        Get.put(RecurringController(Get.find<RecurringRepositoryImpl>()));
        Get.put(RecurringFormController(Get.find<RecurringRepositoryImpl>()));
      }),
    ),
    GetPage(
      name: AppRoutes.receiptReview,
      page: () => const ReceiptReviewPage(),
    ),
  ]);

  static List<GetPage> _withDepth(List<GetPage> pages) => [
    for (final page in pages)
      page.copy(
        page: () => DuneRouteTheme(child: page.page()),
        customTransition: page.customTransition ?? DuneDepthTransition(),
      ),
  ];
}

/// Aplikasi pribadi: cukup sudah pernah login (terdaftar) untuk masuk.
class FinancialRouteGuard extends GetMiddleware {
  @override
  GetPage? onPageCalled(GetPage? page) {
    if (page == null) return null;
    if (!Get.isRegistered<AuthController>() ||
        !Get.find<AuthController>().isRegistered.value) {
      return page.copy(name: AppRoutes.splash, page: () => const SplashPage());
    }
    return page;
  }
}
