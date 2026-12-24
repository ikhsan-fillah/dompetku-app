import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/balance_privacy_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/state/resource_state.dart';
import 'package:dompetku_app/core/theme/app_colors.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/core/theme/dune/dune_tokens.dart';
import 'package:dompetku_app/core/widgets/app_bottom_nav.dart';
import 'package:dompetku_app/core/widgets/dune/dune_nav_bar.dart';
import 'package:dompetku_app/core/widgets/dune/dune_sky.dart';
import 'package:dompetku_app/features/category/repositories/category_repository.dart';
import 'package:dompetku_app/features/dashboard/controllers/dashboard_controller.dart';
import 'package:dompetku_app/features/dashboard/models/dashboard_summary_model.dart';
import 'package:dompetku_app/features/dashboard/models/dashboard_view_models.dart';
import 'package:dompetku_app/features/dashboard/models/expense_slice.dart';
import 'package:dompetku_app/features/dashboard/services/financial_calculation_service.dart';
import 'package:dompetku_app/features/budget/controllers/budget_controller.dart';
import 'package:dompetku_app/features/budget/models/budget_model.dart';
import 'package:dompetku_app/features/budget/models/budget_view_model.dart';
import 'package:dompetku_app/features/budget/repositories/budget_repository.dart';
import 'package:dompetku_app/features/budget/services/budget_pace_service.dart';
import 'package:dompetku_app/features/budget/services/daily_allowance_service.dart';
import 'package:dompetku_app/features/home/pages/dune_home_page.dart';
import 'package:dompetku_app/features/home/pages/home_page.dart';
import 'package:dompetku_app/features/home/widgets/dune_home_gate.dart';
import 'package:dompetku_app/features/profile/controllers/profile_controller.dart';
import 'package:dompetku_app/features/profile/pages/dune_cover_page.dart';
import 'package:dompetku_app/features/profile/pages/dune_profile_page.dart';
import 'package:dompetku_app/features/profile/services/profile_cover_service.dart';
import 'package:dompetku_app/features/profile/widgets/dune_cover.dart';
import 'package:dompetku_app/features/shell/controllers/main_shell_controller.dart';
import 'package:dompetku_app/features/shell/pages/main_shell_page.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository.dart';
import 'package:dompetku_app/features/medals/data/medal_repository.dart';
import 'package:dompetku_app/features/medals/models/medal.dart';
import 'package:dompetku_app/features/goals/data/goal_repository.dart';
import 'package:dompetku_app/features/goals/models/savings_goal.dart';
import 'package:dompetku_app/features/drafts/repositories/draft_repository.dart';
import 'profil_harness.dart';
import 'package:dompetku_app/core/widgets/app_skeleton.dart';
import 'package:dompetku_app/core/widgets/app_state_view.dart';
import 'package:dompetku_app/core/theme/dune/dune_assets.dart';
import 'package:dompetku_app/core/theme/dune/dune_theme.dart';
import 'package:dompetku_app/features/transaction/widgets/payment_provider_picker.dart';
import 'package:dompetku_app/core/widgets/dune/dune_page.dart';
import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/services/pin_service.dart';
import 'package:dompetku_app/features/auth/controllers/auth_controller.dart';
import 'package:dompetku_app/features/auth/pages/biometric_setup_page.dart';
import 'package:dompetku_app/features/auth/pages/biometric_unlock_page.dart';
import 'package:dompetku_app/features/auth/pages/login_page.dart';
import 'package:dompetku_app/features/auth/pages/pin_create_page.dart';
import 'package:dompetku_app/features/auth/pages/pin_unlock_page.dart';
import 'package:dompetku_app/features/auth/widgets/dune_auth.dart';
import 'package:dompetku_app/features/splash/widgets/dune_splash_view.dart';
import 'package:dompetku_app/features/backup/controllers/backup_controller.dart';
import 'package:dompetku_app/features/backup/pages/backup_page.dart';
import 'package:dompetku_app/features/backup/services/backup_service.dart';
import 'package:dompetku_app/core/utils/date_range.dart';
import 'package:dompetku_app/features/category/controllers/category_detail_controller.dart';
import 'package:dompetku_app/features/category/pages/category_detail_page.dart';
import 'package:dompetku_app/features/transaction/models/transaction_model.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository.dart';
import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/features/category/controllers/category_controller.dart';
import 'package:dompetku_app/features/category/models/category_model.dart';
import 'package:dompetku_app/features/category/pages/category_manage_page.dart';
import 'package:dompetku_app/features/category/widgets/category_form_sheet.dart';
import 'package:dompetku_app/core/theme/dune/dune_icons.dart';
import 'package:dompetku_app/core/widgets/dune/dune_switch.dart';
import 'package:dompetku_app/features/profile/pages/theme_page.dart';
import 'package:dompetku_app/features/recurring/models/recurring_rule.dart';
import 'package:dompetku_app/features/recurring/controllers/recurring_controller.dart';
import 'package:dompetku_app/features/recurring/pages/recurring_page.dart';
import 'package:dompetku_app/features/autodetect/pages/auto_detect_page.dart';
import 'package:dompetku_app/features/autodetect/services/auto_detect_service.dart';
import 'package:dompetku_app/features/recurring/pages/recurring_add_sheet.dart';
import 'package:dompetku_app/features/recurring/controllers/recurring_form_controller.dart';
import 'package:dompetku_app/features/recurring/repositories/recurring_repository_impl.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Transactions implements TransactionRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      switch (invocation.memberName) {
        #count => Future<int>.value(128),
        #firstTransactionDate => Future<DateTime?>.value(DateTime(2025, 10, 14)),
        _ => throw UnimplementedError('${invocation.memberName}'),
      };
}

class _BudgetRepo implements BudgetRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) async => const [];
}

class _Budgets extends BudgetController {
  _Budgets() : super(_BudgetRepo());

  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> load({bool silent = false}) async {}
}

BudgetViewModel _budget(
  String name,
  int limit,
  int used,
  int category,
  BudgetPace pace,
) => BudgetViewModel(
  budget: BudgetModel(
    id: category,
    name: name,
    amountLimit: limit,
    categoryId: category,
    startDate: DateTime(2026, 12, 1),
    endDate: DateTime(2026, 12, 31),
    isArchived: false,
    createdAt: DateTime(2026, 12, 1),
    updatedAt: DateTime(2026, 12, 1),
  ),
  used: used,
  pace: pace,
);

class _Categories implements CategoryRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

/// Datanya diisi langsung oleh tes, tidak dari database.
class _Dashboard extends DashboardController {
  _Dashboard()
    : super(_Transactions(), FinancialCalculationService(), _Categories());

  var retries = 0;

  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> refreshDashboard({bool silent = false}) async => retries++;
}

final _data = DashboardData(
  summary: const DashboardSummaryModel(
    income: 5000000,
    expense: 1580000,
    balance: 3420000,
  ),
  trend: const [],
  previousPeriodExpenseChange: 0,
  expenses: const [
    ExpenseSlice(
      categoryId: 1,
      name: 'Makanan & minuman',
      colorValue: 0xFFE57373,
      amount: 1280000,
      percent: 81,
    ),
    ExpenseSlice(
      categoryId: 2,
      name: 'Transportasi',
      colorValue: 0xFF64B5F6,
      amount: 300000,
      percent: 19,
    ),
  ],
  favorites: const [
    CategoryCardData(
      categoryId: 1,
      name: 'Makanan & minuman',
      iconKey: 'restaurant',
      colorValue: 0xFFE57373,
      amount: 1280000,
      sharePercent: 81,
    ),
  ],
  recent: [
    RecentTransactionItem(
      id: 1,
      title: 'Gaji asisten lab',
      categoryName: 'Gaji',
      iconKey: 'payments',
      colorValue: 0xFF43A047,
      amount: 1500000,
      isIncome: true,
      date: DateTime.now(),
    ),
  ],
  insight: const DashboardInsight(message: 'Belanja naik 18%.'),
);


class _Medals implements MedalRepository {
  @override
  Future<List<EarnedMedal>> getAll() async => [
    for (final k in [
      MedalKey.mawCacing,
      MedalKey.tikusGurun,
      MedalKey.tetesAir,
      MedalKey.cincinAir,
      MedalKey.pintuSietch,
      MedalKey.thumper,
      MedalKey.bulanKembar,
    ])
      EarnedMedal(key: k, earnedAt: DateTime(2026, 1, 1)),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Goals implements GoalRepository {
  @override
  Future<List<SavingsGoal>> getAll() async => [
    for (var i = 0; i < 3; i++)
      SavingsGoal(
        name: 'Tujuan $i',
        emoji: 'x',
        targetAmount: 100,
        savedAmount: 10,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Rules implements RecurringRepositoryImpl {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();

  @override
  Future<List<RecurringRule>> getAll() async => [
    for (var i = 0; i < 4; i++)
      RecurringRule(
        name: 'r$i',
        type: RecurringType.expense,
        categoryId: 1,
        amount: 1,
        frequency: RecurringFrequency.monthly,
        startDate: DateTime(2026),
        mode: RecurringMode.ask,
        isActive: true,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ),
  ];
}

class _Drafts implements DraftRepository {
  @override
  Future<int> countPending() async => 3;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

void main() {
  late _Dashboard dashboard;

  Future<void> setUpApp(Appearance appearance) async {
    Get.reset();
    final prefs = await setUpPrefs(appearance);
    Get.put(prefs);
    Get.put(ProfileCoverService(prefs));
    Get.put(
      ProfileController(
        prefs,
        transactions: _Transactions(),
        themeApplier: (_) {},
      ),
    );
    Get.put(MainShellController());
    dashboard = _Dashboard();
    Get.put<DashboardController>(dashboard);
    dashboard.hasAnyTransactions.value = true;
    dashboard.hasTransactionsInPeriod.value = true;
    dashboard.state.value = ResourceState.success(_data);
    Get.put<BudgetController>(_Budgets());
    Get.put<MedalRepository>(_Medals());
    Get.put<GoalRepository>(_Goals());
    Get.put<DraftRepository>(_Drafts());
    Get.put<RecurringRepositoryImpl>(_Rules());
  }

  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    testWidgets('render L48 ${appearance.name}', (tester) async {
      await loadDuneFonts();
      await setUpApp(appearance);
      Get.find<MainShellController>().select(3);
      await showPage(tester, const MainShellPage());
      await shot(tester, 'L48-${sideName(appearance)}');
    });
  }

  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    testWidgets('render L49 ${appearance.name}', (tester) async {
      await loadDuneFonts();
      await setUpApp(appearance);
      await showPage(tester, const DuneCoverPage());
      await shot(tester, 'L49-${sideName(appearance)}');
    });
  }

  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    testWidgets('render L50 ${appearance.name}', (tester) async {
      await loadDuneFonts();
      await setUpApp(appearance);
      await showPage(tester, const ThemePage());
      await shot(tester, 'L50-${sideName(appearance)}');
    });
  }

  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    testWidgets('render L51 ${appearance.name}', (tester) async {
      await loadDuneFonts();
      await setUpApp(appearance);
      Get.put(CategoryController(_CategoryRepo()));
      await showPage(tester, const CategoryManagePage());
      await shot(tester, 'L51-${sideName(appearance)}');
    });
  }
  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    testWidgets('render L52 ${appearance.name}', (tester) async {
      await loadDuneFonts();
      await setUpApp(appearance);
      Get.routing.args = {'categoryId': 1};
      final controller = Get.put(
        CategoryDetailController(_DetailRepo(), _CategoryRepo()),
      );
      await showPage(tester, const CategoryDetailPage());
      await tester.pump();
      expect(controller.categoryId, 1);
      await shot(tester, 'L52-${sideName(appearance)}');
    });
  }

  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    testWidgets('render L53 ${appearance.name}', (tester) async {
      await loadDuneFonts();
      await setUpApp(appearance);
      Get.put(CategoryController(_CategoryRepo()));
      await showPage(tester, const CategoryManagePage());
      await tester.pump();
      final context = tester.element(find.text('Makanan').first);
      // ignore: unawaited_futures
      showCategorySheet(context);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Kesehatan');
      await tester.tap(find.byIcon(DuneIcons.kesehatan).last);
      await tester.tap(find.byType(DuneSwitch));
      await tester.pumpAndSettle();
      await shot(tester, 'L53-${sideName(appearance)}');
    });
  }

  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    testWidgets('render L54 ${appearance.name}', (tester) async {
      await loadDuneFonts();
      await setUpApp(appearance);
      Get.put(RecurringController(_RecStore(), clock: () => DateTime(2026, 12, 19)));
      await showPage(tester, const RecurringPage());
      await tester.pump();
      await shot(tester, 'L54-${sideName(appearance)}');
    });
  }

  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    testWidgets('render L55 ${appearance.name}', (tester) async {
      await loadDuneFonts();
      await setUpApp(appearance);
      Get.put(CategoryController(_CategoryRepo()));
      Get.put(RecurringFormController(_RecStore(), now: () => DateTime(2026, 12, 19)));
      await showPage(tester, const CategoryManagePage());
      await tester.pump();
      final context = tester.element(find.text('Makanan').first);
      // ignore: unawaited_futures
      showRecurringAddSheet(context, categories: _FormCategories());
      await tester.pumpAndSettle();
      final form = Get.find<RecurringFormController>();
      await tester.enterText(find.byKey(const Key('amount')), '54990');
      await tester.enterText(find.byType(TextField).last, 'Spotify Premium');
      form.categoryId.value = 5;
      form.startDate.value = DateTime(2026, 12, 22);
      form.mode.value = RecurringMode.auto;
      form.remindDaysBefore.value = 0;
      await tester.pumpAndSettle();
      await shot(tester, 'L55-${sideName(appearance)}');
    });
  }

  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    testWidgets('render L56 ${appearance.name}', (tester) async {
      await loadDuneFonts();
      await setUpApp(appearance);
      SharedPreferences.setMockInitialValues({
        'displayName': 'Ikzy',
        'deteksiMati': 'DANA,ShopeePay',
      });
      Get.put<AutoDetectService>(_AutoService());
      await showPage(tester, const AutoDetectPage());
      await tester.pump();
      await shot(tester, 'L56-${sideName(appearance)}');
    });
  }

  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    testWidgets('render L57 ${appearance.name}', (tester) async {
      await loadDuneFonts();
      await setUpApp(appearance);
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      SharedPreferences.setMockInitialValues({
        'displayName': 'Ikzy',
        'lastBackupAt': DateTime(yesterday.year, yesterday.month, yesterday.day, 21, 30).toIso8601String(),
      });
      Get.put(BackupController(
        backup: _BackupStub(),
        preferences: SharedPrefsService(),
        transactions: _TxStub(),
        categories: _CatStub(),
        budgets: _BudStub(),
      ));
      await showPage(tester, const BackupPage());
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
        await tester.pump(const Duration(milliseconds: 400));
      }
      await shot(tester, 'L57-${sideName(appearance)}');
    });
  }

  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    testWidgets('render L01 ${appearance.name}', (tester) async {
      await loadDuneFonts();
      await setUpApp(appearance);
      await showPage(
        tester,
        AuthModeSwitch(
          dune: (context) => const DuneSplashView(loader: AlwaysStoppedAnimation(0.3)),
          classic: (context) => const SizedBox(),
        ),
      );
      await tester.pump();
      await shot(tester, 'L01-${sideName(appearance)}');
    });

    testWidgets('render L02 ${appearance.name}', (tester) async {
      await loadDuneFonts();
      await setUpApp(appearance);
      Get.put<AuthController>(_AuthStub());
      await showPage(tester, const LoginPage());
      await tester.pump(const Duration(seconds: 2));
      await shot(tester, 'L02-${sideName(appearance)}');
    });

    testWidgets('render L03 ${appearance.name}', (tester) async {
      await loadDuneFonts();
      await setUpApp(appearance);
      Get.put<AuthController>(_AuthStub());
      await showPage(tester, const BiometricSetupPage());
      await tester.pump(const Duration(seconds: 1));
      await shot(tester, 'L03-${sideName(appearance)}');
    });

    testWidgets('render L04 ${appearance.name}', (tester) async {
      await loadDuneFonts();
      await setUpApp(appearance);
      await showPage(tester, PinCreatePage(pinService: _PinStub(), onCreated: () {}));
      await tester.pump(const Duration(seconds: 1));
      await shot(tester, 'L04-${sideName(appearance)}');
    });

    testWidgets('render L05 ${appearance.name}', (tester) async {
      await loadDuneFonts();
      await setUpApp(appearance);
      Get.put<AuthController>(_AuthStub());
      await showPage(tester, const BiometricUnlockPage());
      await tester.pump(const Duration(seconds: 1));
      await shot(tester, 'L05-${sideName(appearance)}');
    });

    testWidgets('render L06 ${appearance.name}', (tester) async {
      await loadDuneFonts();
      await setUpApp(appearance);
      Get.put<AuthController>(_AuthStub());
      await showPage(tester, const PinUnlockPage());
      await tester.pump(const Duration(seconds: 1));
      await shot(tester, 'L06-${sideName(appearance)}');
    });
  }

  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    testWidgets('render W24 ${appearance.name}', (tester) async {
      await loadDuneFonts();
      await setUpApp(appearance);
      await showPage(
        tester,
        AuthModeSwitch(
          dune: (context) => DunePage(
            title: 'Pilih bank',
            child: Center(
              child: PaymentProviderPicker(
                method: PaymentMethod.bankTransfer,
                selected: 'bca',
                onSelect: (_) {},
              ),
            ),
          ),
          classic: (context) => const SizedBox(),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      await shot(tester, 'W24-${sideName(appearance)}');
    });
  }

  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    testWidgets('render L58 ${appearance.name}', (tester) async {
      await loadDuneFonts();
      await setUpApp(appearance);
      await showPage(
        tester,
        AuthModeSwitch(
          dune: (context) => Stack(
            fit: StackFit.expand,
            children: [
              const DuneAuthBackdrop(
                art: DuneArt.desert,
                dx: 0,
                dy: -150,
                width: 390,
                height: 845,
              ),
              Positioned(
                left: 20,
                top: 54,
                child: Text('Transaksi', style: DuneText.title(context, size: 17)),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: 300,
                bottom: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: DuneTokens.of(context).isDay ? const Color(0xFFF1E3C8) : const Color(0xFF1A1410),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.only(top: 22),
                    child: ListSkeleton(),
                  ),
                ),
              ),
            ],
          ),
          classic: (context) => const SizedBox(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 700));
      await shot(tester, 'L58-${sideName(appearance)}');
    });

    testWidgets('render L59 ${appearance.name}', (tester) async {
      await loadDuneFonts();
      await setUpApp(appearance);
      await showPage(
        tester,
        AuthModeSwitch(
          dune: (context) => Stack(
            fit: StackFit.expand,
            children: [
              const DuneAuthBackdrop(
                art: DuneArt.desertBlur,
                dx: -120,
                dy: -300,
                width: 560,
                height: 1214,
              ),
              Positioned(
                left: 20,
                top: 54,
                child: Text('Anggaran', style: DuneText.title(context, size: 17)),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: 140,
                height: 440,
                child: AppErrorView(message: 'Gagal memuat anggaran', onRetry: () {}),
              ),
            ],
          ),
          classic: (context) => const SizedBox(),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      await shot(tester, 'L59-${sideName(appearance)}');
    });
  }
}

class _CategoryRepo implements CategoryRepository {
  static CategoryModel _c(
    int id,
    String name,
    String icon,
    Color color,
    bool fav,
  ) => CategoryModel(
    id: id,
    name: name,
    type: TransactionType.expense,
    iconKey: icon,
    colorValue: color.toARGB32(),
    isDefault: true,
    isFavorite: fav,
    sortOrder: id,
    isArchived: false,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );

  @override
  Future<List<CategoryModel>> getAll({bool includeArchived = false}) async => [
    _c(1, 'Makanan', 'restaurant', AppColors.catFood, true),
    _c(2, 'Transportasi', 'directions_car', AppColors.catTransport, true),
    _c(3, 'Belanja', 'shopping_bag', AppColors.catShopping, true),
    _c(4, 'Tagihan', 'receipt_long', AppColors.catBills, false),
    _c(5, 'Hiburan', 'movie', AppColors.catEntertainment, false),
    _c(6, 'Kesehatan', 'health_and_safety', AppColors.catHealth, false),
    _c(7, 'Pendidikan', 'school', AppColors.catEducation, false),
  ];

  @override
  Future<Map<int, int>> transactionCounts() async => {
    1: 14,
    2: 9,
    3: 6,
    4: 3,
    5: 2,
    6: 1,
  };

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _DetailRepo implements TransactionRepository, TransactionPageRepository {
  static TransactionModel _t(
    int id,
    String title,
    int amount,
    int daysAgo,
    int hour,
    int minute,
    String source,
  ) {
    final now = DateTime.now();
    final at = DateTime(now.year, now.month, now.day - daysAgo, hour, minute);
    return TransactionModel(
      id: id,
      type: TransactionType.expense,
      title: title,
      amount: amount,
      transactionDate: at,
      categoryId: 1,
      merchantOrSource: source,
      createdAt: at,
      updatedAt: at,
    );
  }

  @override
  Future<List<TransactionModel>> getPage(TransactionPageRequest request) async =>
      [
        _t(1, 'Nasi goreng Pak Kumis', 28000, 0, 12, 40, 'GoPay'),
        _t(2, 'Kopi Kenangan', 22000, 1, 15, 10, 'OVO'),
        _t(3, 'Ayam geprek Bensu', 30000, 2, 19, 20, 'QRIS'),
        _t(4, 'Roti bakar Eddy', 24000, 4, 21, 45, 'Tunai'),
        _t(5, 'Soto Lamongan', 42000, 4, 12, 15, 'GoPay'),
      ];

  @override
  Future<CategoryTransactionSummary> getCategorySummary({
    required int categoryId,
    DateRange? range,
  }) async => const CategoryTransactionSummary(total: 726800, count: 14);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _RecStore implements RecurringStore {
  static RecurringRule _r(String name, int amount, DateTime start, int day) =>
      RecurringRule(
        id: day,
        name: name,
        type: RecurringType.expense,
        categoryId: 1,
        amount: amount,
        frequency: RecurringFrequency.monthly,
        dayOfMonth: start.day,
        startDate: start,
        mode: RecurringMode.auto,
        isActive: true,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );

  @override
  Future<List<RecurringRule>> getAll() async => [
    _r('Kos bulanan', 850000, DateTime(2026, 1, 1), 1),
    _r('Spotify Premium', 54990, DateTime(2026, 1, 22), 2),
    _r('Iuran himpunan', 20000, DateTime(2026, 1, 5), 3),
    _r('Paket data Telkomsel', 75000, DateTime(2026, 1, 25), 4),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _FormCategories implements CategoryRepository {
  static CategoryModel _c(int id, String name, String icon, Color color) =>
      CategoryModel(
        id: id,
        name: name,
        type: TransactionType.expense,
        iconKey: icon,
        colorValue: color.toARGB32(),
        isDefault: true,
        isFavorite: false,
        sortOrder: id,
        isArchived: false,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );

  @override
  Future<List<CategoryModel>> getAll({bool includeArchived = false}) async => [
    _c(4, 'Tagihan', 'receipt_long', AppColors.catBills),
    _c(5, 'Hiburan', 'movie', AppColors.catEntertainment),
    _c(3, 'Belanja', 'shopping_bag', AppColors.catShopping),
    _c(6, 'Kesehatan', 'health_and_safety', AppColors.catHealth),
    _c(7, 'Pendidikan', 'school', AppColors.catEducation),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _AutoService implements AutoDetectService {
  @override
  Future<bool> isAccessEnabled() async => true;

  @override
  Future<Map<String, int>> pendingBySource() async => {'GoPay': 12, 'OVO': 4, 'BCA mobile': 6};

  @override
  Future<Map<String, Object?>?> diagnostics() async => {
    'connectedAt': DateTime(2026, 12, 19, 13, 12).millisecondsSinceEpoch,
    'disconnectedAt': 0,
    'batteryExempt': true,
  };

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _BackupStub implements BackupService {
  @override
  Future<Map<String, int>> counts() async => {'transactions': 1284, 'budgets': 6, 'categories': 15};

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _TxStub implements TransactionRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _CatStub implements CategoryRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _BudStub implements BudgetRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _AuthStub extends GetxController implements AuthController {
  @override
  final biometricStatus = BiometricStatus.required.obs;
  @override
  final biometricFailureCount = 0.obs;
  @override
  final biometricLockedUntil = Rxn<DateTime>();
  @override
  bool get isLockedOut => biometricLockedUntil.value != null;
  @override
  Future<bool> hasPin() async => true;
  @override
  Future<bool> canUseBiometric() async => true;
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _PinStub implements PinService {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
