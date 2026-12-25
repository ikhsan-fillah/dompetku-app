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
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Transactions implements TransactionRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      switch (invocation.memberName) {
        #count => Future<int>.value(128),
        #firstTransactionDate => Future<DateTime?>.value(DateTime(2026, 5, 14)),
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

void main() {
  late _Dashboard dashboard;
  late ProfileCoverService covers;

  Future<void> setUpApp(Appearance appearance) async {
    SharedPreferences.setMockInitialValues({'displayName': 'Ikzy'});
    final prefs = SharedPrefsService();
    await Get.put(AppearanceService(prefs)).select(appearance);
    covers = Get.put(ProfileCoverService(prefs));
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
  }

  Future<void> show(
    WidgetTester tester,
    Widget page, {
    double textScale = 1,
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: true,
            textScaler: TextScaler.linear(textScale),
          ),
          child: child!,
        ),
        home: page,
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> loadFonts() async {
    for (final f in {
      'DuneManrope': [
        'assets/fonts/dune_manrope_500.ttf',
        'assets/fonts/dune_manrope_600.ttf',
        'assets/fonts/dune_manrope_700.ttf',
        'assets/fonts/dune_manrope_800.ttf',
      ],
      'DuneDisplay': ['assets/fonts/dune_display.ttf'],
      'DuneIkon': ['assets/fonts/DuneIkon.ttf'],
      'DuneSerif': ['assets/fonts/dune_serif_italic.ttf'],
    }.entries) {
      final loader = FontLoader(f.key);
      for (final path in f.value) {
        loader.addFont(rootBundle.load(path));
      }
      await loader.load();
    }
  }

  Future<void> shot(WidgetTester tester, String name) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 2)),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 1)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('shot')),
    );
    final bytes = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    });
    final dir = Directory(Platform.environment['RENDER_OUT'] ?? '/tmp/render')
      ..createSync(recursive: true);
    File('${dir.path}/$name.png').writeAsBytesSync(bytes!);
  }

  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    testWidgets('render Anggaran ${appearance.name}', (tester) async {
      await loadFonts();
      await setUpApp(appearance);
      final budgets = Get.put<BudgetController>(_Budgets());
      budgets.categoryNames.addAll({
        1: 'Belanja',
        2: 'Makanan',
        3: 'Transportasi',
        4: 'Tagihan',
      });
      budgets.categoryStyles.addAll({
        1: (
          iconKey: 'shopping_bag',
          colorValue: AppColors.catShopping.toARGB32(),
        ),
        2: (iconKey: 'restaurant', colorValue: AppColors.catFood.toARGB32()),
        3: (
          iconKey: 'directions_car',
          colorValue: AppColors.catTransport.toARGB32(),
        ),
        4: (iconKey: 'receipt_long', colorValue: AppColors.catBills.toARGB32()),
      });
      const pace = BudgetPace(today: 43700, week: 225700, perDay: 38300);
      budgets.state.value = ResourceState.success([
        _budget('Anggaran Belanja', 250000, 268600, 1, pace),
        _budget('Anggaran Makanan', 800000, 726800, 2, pace),
        _budget('Anggaran Transportasi', 600000, 426600, 3, pace),
        _budget('Anggaran Tagihan', 400000, 158000, 4, pace),
      ]);
      budgets.allowance.value = const DailyAllowance(
        perDay: 39000,
        leftToday: 5000,
      );
      Get.find<MainShellController>().select(2);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: RepaintBoundary(key: const ValueKey('shot'), child: child!),
          ),
          home: const MainShellPage(),
        ),
      );
      await shot(
        tester,
        'L15-${appearance == Appearance.duneDay ? 'siang' : 'malam'}',
      );
    });
  }

  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    testWidgets('render Kosong ${appearance.name}', (tester) async {
      await loadFonts();
      await setUpApp(appearance);
      final budgets = Get.put<BudgetController>(_Budgets());
      budgets.categoryNames.addAll({
        1: 'Belanja',
        2: 'Makanan',
        3: 'Transportasi',
        4: 'Tagihan',
      });
      budgets.categoryStyles.addAll({
        1: (
          iconKey: 'shopping_bag',
          colorValue: AppColors.catShopping.toARGB32(),
        ),
        2: (iconKey: 'restaurant', colorValue: AppColors.catFood.toARGB32()),
        3: (
          iconKey: 'directions_car',
          colorValue: AppColors.catTransport.toARGB32(),
        ),
        4: (iconKey: 'receipt_long', colorValue: AppColors.catBills.toARGB32()),
      });
      budgets.state.value = const ResourceState.empty();
      Get.find<MainShellController>().select(2);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: RepaintBoundary(key: const ValueKey('shot'), child: child!),
          ),
          home: const MainShellPage(),
        ),
      );
      await shot(
        tester,
        'L62-${appearance == Appearance.duneDay ? 'siang' : 'malam'}',
      );
    });
  }
}
