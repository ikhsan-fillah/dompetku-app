import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/i18n/app_translations.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/core/theme/dune/dune_theme.dart';
import 'package:dompetku_app/core/utils/date_range.dart';
import 'package:dompetku_app/core/widgets/dune/dune_ring_chip.dart';
import 'package:dompetku_app/features/budget/models/budget_model.dart';
import 'package:dompetku_app/features/budget/repositories/budget_repository.dart';
import 'package:dompetku_app/features/category/models/category_model.dart';
import 'package:dompetku_app/features/category/repositories/category_repository.dart';
import 'package:dompetku_app/features/transaction/controllers/transaction_controller.dart';
import 'package:dompetku_app/features/transaction/models/transaction_model.dart';
import 'package:dompetku_app/features/transaction/pages/dune_transaction_list_page.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository.dart';
import 'package:dompetku_app/features/transaction/services/transaction_list_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'support/dune_asset.dart';

final _now = DateTime.now();
final _noon = DateTime(_now.year, _now.month, _now.day, 12);

class _Transactions implements TransactionRepository {
  _Transactions(this.items);

  final List<TransactionModel> items;
  final deleted = <int>[];

  @override
  Future<List<TransactionModel>> getAll({DateRange? range}) async =>
      List.of(items);

  @override
  Future<void> delete(int id) async {
    deleted.add(id);
    items.removeWhere((item) => item.id == id);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Categories implements CategoryRepository {
  @override
  Future<List<CategoryModel>> getAll({bool includeArchived = false}) async => [
    _cat(1, 'Makanan', TransactionType.expense),
    _cat(3, 'Gaji', TransactionType.income),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Budgets implements BudgetRepository {
  _Budgets(this.items);

  final List<BudgetModel> items;

  @override
  Future<List<BudgetModel>> getAll({bool includeArchived = false}) async =>
      items;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

CategoryModel _cat(int id, String name, TransactionType type) => CategoryModel(
  id: id,
  name: name,
  type: type,
  iconKey: 'restaurant',
  colorValue: 0xFFE57373,
  isDefault: false,
  isFavorite: false,
  sortOrder: id,
  isArchived: false,
  createdAt: _now,
  updatedAt: _now,
);

TransactionModel _tx(
  int id,
  TransactionType type,
  String title,
  int amount,
  int categoryId,
  DateTime date,
) => TransactionModel(
  id: id,
  type: type,
  title: title,
  amount: amount,
  transactionDate: date,
  categoryId: categoryId,
  createdAt: date,
  updatedAt: date,
);

List<TransactionModel> _sample() => [
  _tx(1, TransactionType.expense, 'Kopi', 25000, 1, _noon),
  _tx(2, TransactionType.expense, 'Bensin', 50000, 1, _noon),
  _tx(
    3,
    TransactionType.income,
    'Gaji',
    5000000,
    3,
    _noon.subtract(const Duration(days: 1)),
  ),
];

Future<_Transactions> _open(
  WidgetTester tester, {
  required bool day,
  double scale = 1,
  List<TransactionModel>? items,
  List<BudgetModel> budgets = const [],
}) async {
  tester.view.physicalSize = const Size(360 * 3, 780 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final repository = _Transactions(items ?? _sample());
  Get.put(
    TransactionController(
      repository,
      categories: _Categories(),
      budgets: _Budgets(budgets),
    ),
  );
  await tester.pumpWidget(
    GetMaterialApp(
      translations: AppTranslations(),
      locale: const Locale('id', 'ID'),
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: DuneScope(isDay: day, child: const DuneTransactionListPage()),
    ),
  );
  await tester.pumpAndSettle();
  return repository;
}

void main() {
  tearDown(Get.reset);

  for (final day in [false, true]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets(
        'daftar tampil tanpa meluap (${day ? 'Siang' : 'Malam'}, teks ${(scale * 100).round()}%)',
        (tester) async {
          await _open(tester, day: day, scale: scale);
          expect(
            findDuneAsset(day ? 'gurun-siang' : 'gurun-senja'),
            findsOneWidget,
          );
          expect(find.text('Kopi'), findsOneWidget);
          expect(find.text('Bensin'), findsOneWidget);
          expect(find.text('Gaji'), findsWidgets);
          // Judul hari memuat pengeluaran hari itu (Kopi + Bensin).
          expect(find.textContaining('Keluar 75.000'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('jatah hari ini tampil bila ada anggaran aktif', (tester) async {
    final budget = BudgetModel(
      id: 1,
      name: 'Bulan ini',
      amountLimit: 3000000,
      startDate: DateTime(_now.year, _now.month, 1),
      endDate: DateTime(_now.year, _now.month + 1, 0),
      isArchived: false,
      createdAt: _now,
      updatedAt: _now,
    );
    await _open(tester, day: false, budgets: [budget]);
    expect(find.text('Jatah hari ini masih'), findsOneWidget);
    expect(find.textContaining('Rp'), findsWidgets);
  });

  testWidgets('tanpa anggaran tidak ada kartu jatah', (tester) async {
    await _open(tester, day: false);
    expect(find.text('Jatah hari ini masih'), findsNothing);
  });

  testWidgets('chip jenis menyaring daftar', (tester) async {
    await _open(tester, day: false);
    final chip = find.widgetWithText(DuneRingChip, 'Pemasukan');
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(
      Get.find<TransactionController>().filter.value,
      TransactionTypeFilter.income,
    );
    expect(find.text('Gaji'), findsWidgets);
    expect(find.text('Kopi'), findsNothing);
  });

  testWidgets('keadaan kosong menawarkan tambah transaksi', (tester) async {
    await _open(tester, day: true, items: []);
    expect(find.text('Belum ada transaksi'), findsOneWidget);
    expect(find.text('Tambah transaksi'), findsOneWidget);
  });
}
