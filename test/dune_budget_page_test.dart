import 'package:dompetku_app/core/state/resource_state.dart';
import 'package:dompetku_app/core/theme/dune/dune_theme.dart';
import 'package:dompetku_app/features/budget/controllers/budget_controller.dart';
import 'package:dompetku_app/features/budget/models/budget_model.dart';
import 'package:dompetku_app/features/budget/models/budget_view_model.dart';
import 'package:dompetku_app/features/budget/repositories/budget_repository.dart';
import 'package:dompetku_app/features/budget/services/daily_allowance_service.dart';
import 'package:dompetku_app/features/budget/views/dune_budget_page.dart';
import 'package:dompetku_app/features/shell/controllers/main_shell_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'support/dune_asset.dart';

class _Repository implements BudgetRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) async => const [];
}

class _Budgets extends BudgetController {
  _Budgets() : super(_Repository());

  int loads = 0;

  @override
  Future<void> load({bool silent = false}) async => loads++;
}

BudgetViewModel _item(
  String name,
  int limit,
  int used, {
  int? categoryId,
  String? note,
}) => BudgetViewModel(
  budget: BudgetModel(
    id: name.hashCode,
    name: name,
    amountLimit: limit,
    categoryId: categoryId,
    note: note,
    startDate: DateTime(2026, 12, 1),
    endDate: DateTime(2026, 12, 31),
    isArchived: false,
    createdAt: DateTime(2026, 12, 1),
    updatedAt: DateTime(2026, 12, 1),
  ),
  used: used,
);

void main() {
  late _Budgets budgets;

  setUp(() {
    budgets = Get.put<BudgetController>(_Budgets()) as _Budgets;
    Get.put(MainShellController());
  });
  tearDown(Get.reset);

  Future<void> show(
    WidgetTester tester, {
    ThemeData? theme,
    double textScale = 1,
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(
        theme: theme ?? DuneTheme.night,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: true,
            textScaler: TextScaler.linear(textScale),
          ),
          child: child!,
        ),
        getPages: [
          GetPage(
            name: '/worm-alert',
            page: () => const Text('halaman-cacing'),
          ),
        ],
        home: const DuneBudgetPage(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
  }

  void fill() {
    budgets.categoryNames[2] = 'Makanan';
    budgets.state.value = ResourceState.success([
      _item('Anggaran Makanan', 500000, 350000, categoryId: 2),
      _item('Hiburan', 300000, 100000, categoryId: 3, note: 'Bioskop'),
    ]);
    budgets.allowance.value = const DailyAllowance(
      perDay: 45000,
      leftToday: 20000,
    );
  }

  testWidgets('menampilkan sisa batas, jatah sehari, dan daftar', (
    tester,
  ) async {
    fill();
    await show(tester);
    expect(findDuneAsset('gurun-senja-buram'), findsOneWidget);
    // Batas total 800.000, terpakai 450.000, sisa 350.000.
    expect(find.text('Rp 350.000'), findsOneWidget);
    expect(find.text('Sisa batas'), findsOneWidget);
    expect(find.text('Jatah sehari'), findsOneWidget);
    expect(find.text('Rp 45.000'), findsOneWidget);
    expect(find.text('Makanan'), findsOneWidget);
    expect(find.text('70%'), findsOneWidget);
    expect(find.text('Batas terlewati'), findsNothing);
  });

  testWidgets('jam pasir punya label untuk pembaca layar', (tester) async {
    final semantics = tester.ensureSemantics();
    fill();
    await show(tester);
    expect(
      find.bySemanticsLabel(RegExp('Sisa anggaran 44 persen')),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('tanpa anggaran berjalan jatah sehari tidak tampil', (
    tester,
  ) async {
    fill();
    budgets.allowance.value = null;
    await show(tester);
    expect(find.text('Jatah sehari'), findsNothing);
  });

  testWidgets('lewat batas: merah, Atur ulang dan Lihat transaksi', (
    tester,
  ) async {
    budgets.state.value = ResourceState.success([
      _item('Hiburan', 300000, 380000, categoryId: 3),
    ]);
    await show(tester);
    expect(find.text('Melebihi batas'), findsOneWidget);
    expect(find.text('Batas terlewati'), findsOneWidget);
    expect(find.text('Atur ulang anggaran'), findsOneWidget);

    await tester.tap(find.text('Lihat transaksi'));
    await tester.pump();
    expect(Get.find<MainShellController>().tabIndex.value, 1);
  });

  testWidgets('ketuk baris yang lewat batas membuka Tanda cacing', (
    tester,
  ) async {
    budgets.state.value = ResourceState.success([
      _item('Hiburan', 300000, 380000, categoryId: 3),
    ]);
    await show(tester);
    await tester.tap(find.byKey(ValueKey('budget-${'Hiburan'.hashCode}')));
    await tester.pumpAndSettle();
    expect(find.text('halaman-cacing'), findsOneWidget);
  });

  testWidgets('belum ada anggaran: ajakan membuat', (tester) async {
    budgets.state.value = const ResourceState.empty();
    await show(tester);
    expect(find.text('Belum ada anggaran'), findsOneWidget);
    expect(find.text('Buat anggaran'), findsOneWidget);
  });

  testWidgets('gagal memuat: Coba lagi memanggil muat ulang', (tester) async {
    budgets.state.value = const ResourceState.error('Gagal memuat anggaran.');
    await show(tester);
    final before = budgets.loads;
    await tester.tap(find.text('Coba lagi'));
    expect(budgets.loads, before + 1);
  });

  for (final (name, theme) in [
    ('Dune Malam', DuneTheme.night),
    ('Dune Siang', DuneTheme.day),
  ]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('$name teks ${(scale * 100).round()}% tidak meluap', (
        tester,
      ) async {
        budgets.categoryNames[2] = 'Makanan dan minuman sehari-hari';
        budgets.state.value = ResourceState.success([
          _item('Anggaran bulanan keseluruhan', 3000000, 3300000),
          _item(
            'Anggaran Makanan',
            500000,
            350000,
            categoryId: 2,
            note: 'Catatan',
          ),
        ]);
        budgets.allowance.value = const DailyAllowance(
          perDay: 45000,
          leftToday: -1000,
        );
        await show(
          tester,
          theme: theme,
          textScale: scale,
          size: const Size(360, 740),
        );
        for (var i = 0; i < 4; i++) {
          await tester.drag(find.byType(ListView).first, const Offset(0, -300));
          await tester.pump(const Duration(milliseconds: 300));
          expect(tester.takeException(), isNull);
        }
      });
    }
  }
}
