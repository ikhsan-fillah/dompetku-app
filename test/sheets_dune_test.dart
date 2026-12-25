import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/core/theme/dune/dune_theme.dart';
import 'package:dompetku_app/core/theme/dune/dune_tokens.dart';
import 'package:dompetku_app/core/utils/date_range.dart';
import 'package:dompetku_app/features/category/controllers/category_controller.dart';
import 'package:dompetku_app/features/category/models/category_model.dart';
import 'package:dompetku_app/features/category/repositories/category_repository.dart';
import 'package:dompetku_app/features/category/widgets/category_form_sheet.dart';
import 'package:dompetku_app/features/dashboard/controllers/dashboard_controller.dart';
import 'package:dompetku_app/features/dashboard/services/financial_calculation_service.dart';
import 'package:dompetku_app/features/home/widgets/period_picker_sheet.dart';
import 'package:dompetku_app/features/recurring/controllers/recurring_controller.dart';
import 'package:dompetku_app/features/recurring/controllers/recurring_form_controller.dart';
import 'package:dompetku_app/features/recurring/models/recurring_rule.dart';
import 'package:dompetku_app/features/recurring/pages/recurring_add_sheet.dart';
import 'package:dompetku_app/features/transaction/models/transaction_model.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

CategoryModel _category(int id, String name) => CategoryModel(
  id: id,
  name: name,
  type: TransactionType.expense,
  iconKey: 'utensils',
  colorValue: 0xFF886644,
  isDefault: false,
  isFavorite: false,
  sortOrder: id,
  isArchived: false,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

class _Categories implements CategoryRepository {
  @override
  Future<List<CategoryModel>> getAll({bool includeArchived = false}) async => [
    _category(1, 'Tagihan'),
    _category(2, 'Hiburan'),
  ];

  @override
  Future<Map<int, int>> transactionCounts() async => const {};

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Transactions implements TransactionRepository {
  @override
  Future<List<TransactionModel>> getAll({DateRange? range}) async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Store implements RecurringStore {
  @override
  Future<List<RecurringRule>> getAll() async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

enum _Look { classic, night, day }

void main() {
  tearDown(Get.reset);

  /// Membuka lembar dari tombol di halaman yang bertema [look], seperti di app.
  Future<void> open(
    WidgetTester tester,
    _Look look,
    double scale,
    void Function(BuildContext) show,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Widget page() => Builder(
      builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () => show(context),
          child: const Text('buka'),
        ),
      ),
    );
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: true,
            textScaler: TextScaler.linear(scale),
          ),
          child: child!,
        ),
        home: switch (look) {
          _Look.classic => page(),
          _Look.night => DuneScope(isDay: false, child: page()),
          _Look.day => DuneScope(isDay: true, child: page()),
        },
      ),
    );
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
  }

  /// Warna teks [text] harus warna tema: tinta klasik, atau teks Dune.
  void expectThemed(WidgetTester tester, String text, _Look look) {
    final style = tester.widget<Text>(find.text(text).first).style;
    final color = style?.color;
    switch (look) {
      case _Look.classic:
        expect(color, isNot(DuneTokens.night.text));
        expect(color, isNot(DuneTokens.day.text));
      case _Look.night:
        expect(color, DuneTokens.night.text);
      case _Look.day:
        expect(color, DuneTokens.day.text);
    }
  }

  for (final look in _Look.values) {
    for (final scale in [1.0, 1.3]) {
      final tag = '$look @ $scale';

      testWidgets('Lembar kategori $tag mengikuti tema', (tester) async {
        final controller = Get.put(CategoryController(_Categories()));
        await controller.load();
        await open(
          tester,
          look,
          scale,
          (context) => showCategorySheet(context),
        );
        expect(find.text('Tambah kategori'), findsOneWidget);
        expectThemed(tester, 'Tambah kategori', look);
        expect(tester.takeException(), isNull);
      });

      testWidgets('Lembar Tambah berulang $tag mengikuti tema', (tester) async {
        final store = _Store();
        Get.put(RecurringController(store));
        Get.put(RecurringFormController(store));
        await open(
          tester,
          look,
          scale,
          (context) =>
              showRecurringAddSheet(context, categories: _Categories()),
        );
        expect(find.text('Simpan transaksi berulang'), findsOneWidget);
        expectThemed(tester, 'Transaksi berulang baru', look);
        expect(tester.takeException(), isNull);
      });

      testWidgets('Lembar Pilih periode $tag mengikuti tema', (tester) async {
        final controller = Get.put(
          DashboardController(
            _Transactions(),
            const FinancialCalculationService(),
            _Categories(),
          ),
        );
        await open(
          tester,
          look,
          scale,
          (context) => PeriodPickerSheet.show(context, controller),
        );
        expect(find.text('Terapkan'), findsOneWidget);
        expect(find.text('Hari ini'), findsOneWidget);
        expectThemed(tester, 'Hari ini', look);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
