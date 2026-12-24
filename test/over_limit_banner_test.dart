import 'package:dompetku_app/core/state/resource_state.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/core/theme/dune/dune_theme.dart';
import 'package:dompetku_app/features/budget/controllers/budget_controller.dart';
import 'package:dompetku_app/features/budget/models/budget_model.dart';
import 'package:dompetku_app/features/budget/models/budget_view_model.dart';
import 'package:dompetku_app/features/budget/repositories/budget_repository.dart';
import 'package:dompetku_app/features/home/widgets/over_limit_banner.dart';
import 'package:dompetku_app/features/shell/controllers/main_shell_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

class _Repository implements BudgetRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) async => const [];
}

/// Pengendali yang tidak membaca database: isinya diatur tes.
class _Budgets extends BudgetController {
  _Budgets() : super(_Repository());

  @override
  Future<void> load({bool silent = false}) async {}
}

BudgetViewModel _item(String name, int limit, int used) => BudgetViewModel(
  budget: BudgetModel(
    id: name.hashCode,
    name: name,
    amountLimit: limit,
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

  Future<void> show(WidgetTester tester, {ThemeData? theme}) async {
    await tester.pumpWidget(
      GetMaterialApp(
        theme: theme ?? AppTheme.light,
        getPages: [
          GetPage(
            name: '/worm-alert',
            page: () => const Text('halaman-cacing'),
          ),
        ],
        home: const Scaffold(body: OverLimitBanner()),
      ),
    );
    await tester.pump();
  }

  testWidgets('tidak tampil bila belum ada anggaran yang terlampaui', (
    tester,
  ) async {
    budgets.state.value = ResourceState.success([
      _item('Makan', 500000, 499999),
      _item('Hiburan', 300000, 300000),
    ]);
    await show(tester);
    expect(find.textContaining('lewat batas'), findsNothing);
  });

  testWidgets('satu anggaran terlampaui: sebut nama dan selisihnya', (
    tester,
  ) async {
    budgets.state.value = ResourceState.success([
      _item('Makan', 500000, 560000),
      _item('Hiburan', 300000, 100000),
    ]);
    await show(tester);
    expect(find.text('Belanja lewat batas: Makan'), findsOneWidget);
    expect(find.text('Lewat Rp 60.000 dari batas'), findsOneWidget);
  });

  testWidgets('beberapa anggaran terlampaui: tampil jumlahnya', (tester) async {
    budgets.state.value = ResourceState.success([
      _item('Makan', 500000, 560000),
      _item('Hiburan', 300000, 350000),
    ]);
    await show(tester);
    expect(find.text('2 anggaran lewat batas'), findsOneWidget);
  });

  testWidgets(
    'satu anggaran terlampaui: diketuk membuka halaman Tanda cacing',
    (tester) async {
      budgets.state.value = ResourceState.success([
        _item('Makan', 500000, 560000),
      ]);
      await show(tester);
      await tester.tap(find.text('Belanja lewat batas: Makan'));
      await tester.pumpAndSettle();
      expect(find.text('halaman-cacing'), findsOneWidget);
      expect(Get.arguments, {'budgetId': 'Makan'.hashCode});
    },
  );

  testWidgets('beberapa anggaran terlampaui: diketuk membuka tab Anggaran', (
    tester,
  ) async {
    budgets.state.value = ResourceState.success([
      _item('Makan', 500000, 560000),
      _item('Hiburan', 300000, 350000),
    ]);
    await show(tester);
    await tester.tap(find.text('2 anggaran lewat batas'));
    await tester.pump();
    expect(Get.find<MainShellController>().tabIndex.value, 2);
    expect(find.text('halaman-cacing'), findsNothing);
  });

  testWidgets('tidak ada pengendali anggaran: tidak tampil dan tidak error', (
    tester,
  ) async {
    Get.reset();
    await show(tester);
    expect(find.byType(OverLimitBanner), findsOneWidget);
    expect(find.textContaining('lewat batas'), findsNothing);
  });

  for (final (name, theme) in [
    ('Dune Malam', DuneTheme.night),
    ('Dune Siang', DuneTheme.day),
  ]) {
    testWidgets('$name teks 130% tidak meluap di 320 dp', (tester) async {
      budgets.state.value = ResourceState.success([
        _item('Anggaran makan siang dan kopi bulanan', 500000, 560000),
      ]);
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        GetMaterialApp(
          theme: theme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          getPages: [
            GetPage(
              name: '/worm-alert',
              page: () => const Text('halaman-cacing'),
            ),
          ],
          home: const Scaffold(body: OverLimitBanner()),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.textContaining('lewat batas'), findsOneWidget);
    });
  }
}
