import 'package:dompetku_app/core/state/resource_state.dart';
import 'package:dompetku_app/core/theme/dune/dune_theme.dart';
import 'package:dompetku_app/features/budget/controllers/budget_controller.dart';
import 'package:dompetku_app/features/budget/models/budget_model.dart';
import 'package:dompetku_app/features/budget/models/budget_view_model.dart';
import 'package:dompetku_app/features/budget/repositories/budget_repository.dart';
import 'package:dompetku_app/features/budget/services/budget_pace_service.dart';
import 'package:dompetku_app/features/budget/services/daily_allowance_service.dart';
import 'package:dompetku_app/core/widgets/dune/dune_hourglass.dart';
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
  BudgetPace? pace,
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
  pace: pace,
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
    expect(find.text('Rp 350 rb'), findsOneWidget);
    expect(find.text('Sisa sampai 31 Des'), findsOneWidget);
    expect(find.text('44% dari Rp 800.000 sudah terpakai'), findsNothing);
    expect(find.text('56% dari Rp 800.000 sudah terpakai'), findsOneWidget);
    expect(find.text('Jatah Rp 45 rb sehari'), findsOneWidget);
    expect(find.text('Per kategori'), findsOneWidget);
    expect(find.text('Makanan'), findsOneWidget);
    expect(find.text('Sisa Rp 150.000'), findsOneWidget);
    expect(find.text('70% dari Rp 500.000'), findsOneWidget);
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
    expect(find.textContaining('Jatah'), findsNothing);
  });

  testWidgets('jam pasir 196 x 334 menempel di kanan, 62 dari atas', (
    tester,
  ) async {
    fill();
    await show(tester);
    final rect = tester.getRect(find.byType(DuneHourglass));
    expect(rect.right, 390);
    expect(rect.top, 62);
    expect(rect.size, const Size(196, 196 * 818 / 480));
  });

  testWidgets('menggeser jam pasir memiringkannya, lepas kembali tegak', (
    tester,
  ) async {
    fill();
    await show(tester);
    final target = find.byKey(const ValueKey('hourglass-frames'));
    double angle() => tester
        .widget<Transform>(
          find.ancestor(of: target, matching: find.byType(Transform)).first,
        )
        .transform
        .entry(0, 1);
    expect(angle(), 0);
    final gesture = await tester.startGesture(tester.getCenter(target));
    await gesture.moveBy(const Offset(60, 0));
    await tester.pump();
    expect(angle().abs(), greaterThan(0));
    // Tidak pernah melewati ±44° sekalipun jari jauh bergeser (+ sedikit karet).
    await gesture.moveBy(const Offset(900, 0));
    await tester.pump();
    expect(angle().abs(), lessThan(0.9));
    await gesture.up();
    await tester.pump(const Duration(seconds: 2));
    expect(angle().abs(), lessThan(0.001));
  });

  testWidgets('ketuk baris membuka hari ini, minggu ini, rata-rata sehari', (
    tester,
  ) async {
    budgets.categoryNames[2] = 'Makanan';
    budgets.state.value = ResourceState.success([
      _item(
        'Anggaran Makanan',
        500000,
        350000,
        categoryId: 2,
        note: 'Bioskop',
        pace: const BudgetPace(today: 9600, week: 49600, perDay: 8400),
      ),
    ]);
    await show(tester);
    expect(find.text('Hari ini'), findsNothing);
    await tester.tap(
      find.byKey(ValueKey('budget-${'Anggaran Makanan'.hashCode}')),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Hari ini'), findsOneWidget);
    expect(find.text('Rp 9.600'), findsOneWidget);
    expect(find.text('Minggu ini'), findsOneWidget);
    expect(find.text('Rp 49.600'), findsOneWidget);
    expect(find.text('Rata-rata sehari'), findsOneWidget);
    expect(find.text('Rp 8.400'), findsOneWidget);
    expect(find.text('Bioskop'), findsOneWidget);
    await tester.tap(
      find.byKey(ValueKey('budget-${'Anggaran Makanan'.hashCode}')),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Hari ini'), findsNothing);
  });

  testWidgets('layar pendek: seluruh halaman bergulir, tanpa meluap', (
    tester,
  ) async {
    fill();
    await show(tester, size: const Size(360, 600));
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(ListView).first, const Offset(0, -300));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tambah membuka formulir anggaran', (tester) async {
    fill();
    await show(tester);
    expect(find.byKey(const ValueKey('budget-add')), findsOneWidget);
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
