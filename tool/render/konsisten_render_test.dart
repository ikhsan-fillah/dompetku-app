// Render halaman yang ikut pola yang sama: geser baris, kolom cari, pemuatan.
// Jalankan: RENDER_OUT=/tmp/render-konsisten flutter test tool/render/konsisten_render_test.dart
import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/state/resource_state.dart';
import 'package:dompetku_app/core/theme/dune/dune_theme.dart';
import 'package:dompetku_app/core/utils/date_range.dart';
import 'package:dompetku_app/features/budget/controllers/budget_controller.dart';
import 'package:dompetku_app/features/budget/models/budget_model.dart';
import 'package:dompetku_app/features/budget/models/budget_view_model.dart';
import 'package:dompetku_app/features/budget/repositories/budget_repository.dart';
import 'package:dompetku_app/features/budget/views/dune_budget_page.dart';
import 'package:dompetku_app/features/category/controllers/category_controller.dart';
import 'package:dompetku_app/features/category/controllers/category_detail_controller.dart';
import 'package:dompetku_app/features/category/pages/category_detail_page.dart';
import 'package:dompetku_app/features/category/pages/category_manage_page.dart';
import 'package:dompetku_app/features/category/repositories/category_repository.dart';
import 'package:dompetku_app/features/category/services/category_detail_service.dart';
import 'package:dompetku_app/features/recurring/controllers/recurring_controller.dart';
import 'package:dompetku_app/features/recurring/models/recurring_rule.dart';
import 'package:dompetku_app/features/recurring/pages/recurring_page.dart';
import 'package:dompetku_app/features/shell/controllers/main_shell_controller.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'transaksi_harness.dart';

class _Manage implements CategoryRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => switch (invocation.memberName) {
    #getAll => Future.value(sampleCategories()),
    #transactionCounts => Future.value({1: 14, 2: 9, 3: 4}),
    _ => throw UnimplementedError('${invocation.memberName}'),
  };
}

class _Detail extends CategoryDetailController {
  _Detail() : super(FakeTransactions(), _Manage());

  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> load({DateRange? selectedRange, bool silent = false}) async {}
}

class _Store implements RecurringStore {
  @override
  Future<List<RecurringRule>> getAll() async => [
    _rule(1, 'Listrik', 26, 438000),
    _rule(2, 'Netflix', 30, 54000),
    _rule(3, 'Sewa kos', 1, 1200000),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

RecurringRule _rule(int id, String name, int day, int amount) => RecurringRule(
  id: id,
  name: name,
  type: RecurringType.expense,
  categoryId: 1,
  amount: amount,
  frequency: RecurringFrequency.monthly,
  dayOfMonth: day,
  startDate: DateTime(2026, 1, 1),
  mode: RecurringMode.ask,
  isActive: true,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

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

BudgetViewModel _budget(String name, int limit, int used, int category) =>
    BudgetViewModel(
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
    );

void main() {
  tearDown(Get.reset);

  Future<RenderKit> boot(WidgetTester tester, Appearance appearance) async {
    Get.reset();
    SharedPreferences.setMockInitialValues({});
    final kit = RenderKit(tester);
    await kit.loadFonts();
    await Get.put(AppearanceService(SharedPrefsService())).select(appearance);
    Get.put(MainShellController());
    return kit;
  }

  /// Geser baris berisi [text] sejauh [dx] dan tahan di sana.
  Future<TestGesture> swipe(WidgetTester tester, String text, double dx) async {
    final gesture = await tester.startGesture(tester.getCenter(find.text(text)));
    await gesture.moveBy(Offset(dx.sign * 20, 0));
    await gesture.moveBy(Offset(dx - dx.sign * 20, 0));
    await tester.pump(const Duration(milliseconds: 100));
    return gesture;
  }

  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    final m = RenderKit.suffix(appearance);

    testWidgets('Rincian kategori $m', (tester) async {
      final kit = await boot(tester, appearance);
      final controller = Get.put<CategoryDetailController>(_Detail());
      controller.categoryId = 1;
      controller.category.value = sampleCategories().first;
      final items = sampleTransactions()
          .where((t) => t.categoryId == 1)
          .toList();
      controller.summary.value = const CategoryTransactionSummary(
        total: 50000,
        count: 2,
      );
      controller.state.value = ResourceState.success(items);
      await kit.show(const CategoryDetailPage());
      await swipe(tester, 'Nasi goreng Pak Kumis', 76);
      await kit.shot('KD-$m');
    });

    testWidgets('Rincian kategori memuat $m', (tester) async {
      final kit = await boot(tester, appearance);
      final controller = Get.put<CategoryDetailController>(_Detail());
      controller.categoryId = 1;
      controller.state.value = const ResourceState.loading();
      await kit.show(const CategoryDetailPage());
      await kit.shot('KDm-$m');
    });

    testWidgets('Kelola kategori $m', (tester) async {
      final kit = await boot(tester, appearance);
      Get.put(CategoryController(_Manage()));
      await kit.show(const CategoryManagePage());
      await swipe(tester, 'Transportasi', -100);
      await kit.shot('KK-$m');
    });

    testWidgets('Kategori cari $m', (tester) async {
      final kit = await boot(tester, appearance);
      Get.put(CategoryController(_Manage()));
      await kit.show(const CategoryManagePage());
      await tester.tap(find.bySemanticsLabel('Cari'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.enterText(find.byType(TextField), 'ma');
      await kit.shot('KC-$m');
    });

    testWidgets('Anggaran $m', (tester) async {
      final kit = await boot(tester, appearance);
      final budgets = Get.put<BudgetController>(_Budgets());
      budgets.categoryNames
        ..[1] = 'Makanan'
        ..[2] = 'Transportasi';
      budgets.state.value = ResourceState.success([
        _budget('Anggaran Makanan', 500000, 350000, 1),
        _budget('Anggaran Transportasi', 300000, 100000, 2),
      ]);
      await kit.show(
        DuneScope(
          isDay: appearance == Appearance.duneDay,
          child: const DuneBudgetPage(),
        ),
      );
      await swipe(tester, 'Makanan', -100);
      await kit.shot('AG-$m');
    });

    testWidgets('Berulang $m', (tester) async {
      final kit = await boot(tester, appearance);
      Get.put(
        RecurringController(_Store(), clock: () => DateTime(2026, 12, 24, 9)),
      );
      await kit.show(const RecurringPage());
      await swipe(tester, 'Netflix', -100);
      await kit.shot('BR-$m');
    });
  }
}
