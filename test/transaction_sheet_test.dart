import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/theme/dune/dune_tokens.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/core/utils/date_range.dart';
import 'package:dompetku_app/features/budget/controllers/budget_form_controller.dart';
import 'package:dompetku_app/features/budget/models/budget_model.dart';
import 'package:dompetku_app/features/budget/repositories/budget_repository.dart';
import 'package:dompetku_app/features/category/models/category_model.dart';
import 'package:dompetku_app/features/category/repositories/category_repository.dart';
import 'package:dompetku_app/features/receipt/services/receipt_ocr_service.dart';
import 'package:dompetku_app/features/transaction/controllers/transaction_form_controller.dart';
import 'package:dompetku_app/features/transaction/models/transaction_model.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository.dart';
import 'package:dompetku_app/features/transaction/widgets/transaction_form_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _now = DateTime(2026, 9, 29, 12);

class _Transactions implements TransactionRepository {
  final inserted = <TransactionModel>[];

  @override
  Future<int> insert(TransactionModel transaction) async {
    inserted.add(transaction);
    return 1;
  }

  @override
  Future<List<TransactionModel>> getAll({DateRange? range}) async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Categories implements CategoryRepository {
  @override
  Future<List<CategoryModel>> getAll({bool includeArchived = false}) async => [
    _cat(1, 'Makanan', TransactionType.expense),
    _cat(2, 'Transportasi', TransactionType.expense),
    _cat(3, 'Gaji', TransactionType.income),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Budgets implements BudgetRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Berisi anggaran Makanan bulan lalu supaya tombol "Sama dengan bulan lalu"
/// muncul.
class _BudgetsWithLastMonth implements BudgetRepository {
  @override
  Future<List<BudgetModel>> getAll({bool includeArchived = false}) async {
    final now = DateTime.now();
    return [
      BudgetModel(
        id: 5,
        name: 'Makan',
        amountLimit: 750000,
        categoryId: 1,
        startDate: DateTime(now.year, now.month - 1, 1),
        endDate: DateTime(now.year, now.month, 0),
        isArchived: false,
        createdAt: _now,
        updatedAt: _now,
      ),
    ];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoopReceiptTextRecognizer implements ReceiptTextRecognizer {
  @override
  Future<String> recognize(String imagePath) async => '';

  @override
  Future<void> dispose() async {}
}

CategoryModel _cat(int id, String name, TransactionType type) {
  return CategoryModel(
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
}

Future<_Transactions> _openSheet(
  WidgetTester tester, {
  bool withBudget = false,
  BudgetRepository? budgets,
}) async {
  await tester.binding.setSurfaceSize(const Size(500, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final repository = _Transactions();
  if (withBudget) {
    Get.put(BudgetFormController(budgets ?? _Budgets(), _Categories()));
  }
  Get.put(
    TransactionFormController(
      repository,
      _Categories(),
      ocr: ReceiptOcrService(_NoopReceiptTextRecognizer()),
    ),
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => showTransactionSheet(context),
              child: const Text('Buka'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Buka'));
  await tester.pumpAndSettle();
  return repository;
}

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

void main() {
  tearDown(Get.reset);

  testWidgets('sheet baru menampilkan judul, nominal nol, dan kategori', (
    tester,
  ) async {
    await _openSheet(tester);
    expect(find.text('Catat Keuangan'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
    expect(find.text('Makanan'), findsOneWidget);
    expect(find.text('Transportasi'), findsOneWidget);
    expect(find.text('Gaji'), findsNothing);
  });

  testWidgets('keypad mengisi nominal lalu simpan menutup sheet', (
    tester,
  ) async {
    final repository = await _openSheet(tester);
    final save = find.text('Simpan transaksi');

    final amount = find.byType(TextField).first;
    await _reveal(tester, amount);
    await tester.enterText(amount, '5000');
    await tester.pump();
    expect(find.text('5.000'), findsOneWidget);

    await _reveal(tester, save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(repository.inserted.single.amount, 5000);
    expect(repository.inserted.single.title, 'Makanan');
    expect(find.text('Tambah transaksi'), findsNothing);
    expect(find.text('Pengeluaran tersimpan.'), findsNothing);
  });

  testWidgets(
    'simpan tanpa nominal menampilkan pesan dan sheet tetap terbuka',
    (tester) async {
      final repository = await _openSheet(tester);
      final save = find.text('Simpan transaksi');

      await _reveal(tester, save);
      await tester.tap(save);
      await tester.pumpAndSettle();

      expect(find.text('Nominal harus lebih dari nol.'), findsOneWidget);
      expect(find.text('Catat Keuangan'), findsOneWidget);
      expect(repository.inserted, isEmpty);
    },
  );

  testWidgets(
    'pindah ke tab Anggaran dari Pengeluaran tetap menampilkan kategori',
    (tester) async {
      await _openSheet(tester, withBudget: true);

      final tab = find.text('Anggaran').first;
      await tester.tap(tab);
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();

      expect(find.text('Makanan'), findsOneWidget);
      expect(find.text('Transportasi'), findsOneWidget);
      expect(find.text('Gaji'), findsNothing);
      expect(
        Get.find<BudgetFormController>().categoryId.value,
        1,
        reason: 'kategori pertama terpilih supaya anggaran bisa dibuat',
      );

      // Kembali ke Pengeluaran supaya mode terakhir tidak bocor ke tes lain.
      await tester.tap(find.text('Pengeluaran').first);
      await tester.pumpAndSettle();
    },
  );

  testWidgets('memilih Pemasukan mengganti daftar kategori', (tester) async {
    await _openSheet(tester);

    await tester.tap(find.text('Pemasukan'));
    await tester.pump();

    expect(find.text('Gaji'), findsOneWidget);
    expect(find.text('Makanan'), findsNothing);
  });

  testWidgets('e-wallet menampilkan pilihan logo dan menyimpan penyedianya', (
    tester,
  ) async {
    final repository = await _openSheet(tester);
    expect(find.text('GoPay'), findsNothing);

    final ewallet = find.text('E-wallet');
    await _reveal(tester, ewallet);
    await tester.tap(ewallet);
    await tester.pumpAndSettle();
    expect(find.text('GoPay'), findsOneWidget);
    expect(find.text('Lainnya'), findsOneWidget);

    await tester.tap(find.text('GoPay'));
    await tester.pumpAndSettle();

    final amount = find.byType(TextField).first;
    await _reveal(tester, amount);
    await tester.enterText(amount, '12000');
    await tester.pump();
    final save = find.text('Simpan transaksi');
    await _reveal(tester, save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(repository.inserted.single.paymentMethod, PaymentMethod.eWallet);
    expect(repository.inserted.single.paymentProvider, 'gopay');
  });

  testWidgets('pindah ke Tunai melepas penyedia yang dipilih', (tester) async {
    await _openSheet(tester);
    final c = Get.find<TransactionFormController>();
    await _reveal(tester, find.text('E-wallet'));
    await tester.tap(find.text('E-wallet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('DANA'));
    await tester.pumpAndSettle();
    expect(c.paymentProvider.value, 'dana');

    await tester.tap(find.text('Tunai'));
    await tester.pumpAndSettle();
    expect(c.paymentProvider.value, isNull);
    expect(find.text('DANA'), findsNothing);
  });

  testWidgets('simpan dan tambah lagi mengosongkan nominal dan sheet tetap', (
    tester,
  ) async {
    final repository = await _openSheet(tester);
    final amount = find.byType(TextField).first;
    await _reveal(tester, amount);
    await tester.enterText(amount, '7000');
    await tester.pump();

    final branch = find.byKey(const Key('save-branch'));
    await _reveal(tester, branch);
    await tester.tap(branch);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan dan tambah lagi'));
    await tester.pumpAndSettle();

    expect(repository.inserted.single.amount, 7000);
    expect(find.text('Catat Keuangan'), findsOneWidget);
    expect(find.text('7.000'), findsNothing);
    expect(find.text('0'), findsOneWidget);
  });

  testWidgets('teks 130% tidak overflow dengan pilihan penyedia terbuka', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Get.put(
      TransactionFormController(
        _Transactions(),
        _Categories(),
        ocr: ReceiptOcrService(_NoopReceiptTextRecognizer()),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => showTransactionSheet(context),
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();
    await _reveal(tester, find.text('Transfer'));
    await tester.tap(find.text('Transfer'));
    await tester.pumpAndSettle();
    expect(find.text('BCA'), findsOneWidget);
    final ex = tester.takeException();
    expect(ex, isNull);
  });

  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets(
        'sheet bergaya Dune tidak meluap (${appearance.label}, teks ${(scale * 100).round()}%)',
        (tester) async {
          SharedPreferences.setMockInitialValues({});
          final service = Get.put(AppearanceService(SharedPrefsService()));
          await service.select(appearance);
          await tester.binding.setSurfaceSize(const Size(360, 780));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          final repository = _Transactions();
          Get.put(
            TransactionFormController(
              repository,
              _Categories(),
              ocr: ReceiptOcrService(_NoopReceiptTextRecognizer()),
            ),
          );
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () => showTransactionSheet(context),
                      child: const Text('Buka'),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.tap(find.text('Buka'));
          await tester.pumpAndSettle();

          // Isi sheet memakai tema Dune, bukan klasik.
          final sheetContext = tester.element(find.text('Catat keuangan'));
          expect(DuneTokens.maybeOf(sheetContext), isNotNull);

          await _reveal(tester, find.text('E-wallet'));
          await tester.tap(find.text('E-wallet'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('GoPay'));
          await tester.pumpAndSettle();
          final amount = find.byType(TextField).first;
          await _reveal(tester, amount);
          await tester.enterText(amount, '9000');
          await tester.pump();
          final save = find.text('Simpan transaksi');
          await _reveal(tester, save);
          await tester.tap(save);
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(repository.inserted.single.paymentProvider, 'gopay');
        },
      );
    }
  }

  testWidgets('metode awal dari menu tombol tambah langsung terpilih', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(500, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = _Transactions();
    Get.put(
      TransactionFormController(
        repository,
        _Categories(),
        ocr: ReceiptOcrService(_NoopReceiptTextRecognizer()),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => showTransactionSheet(
                  context,
                  paymentMethod: PaymentMethod.bankTransfer,
                ),
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    expect(
      Get.find<TransactionFormController>().paymentMethod.value,
      PaymentMethod.bankTransfer,
    );
    await _reveal(tester, find.text('BCA'));
    expect(find.text('BCA'), findsOneWidget);
  });

  testWidgets('anggaran: penggeser mengisi batas dan tombol bulan lalu', (
    tester,
  ) async {
    await _openSheet(
      tester,
      withBudget: true,
      budgets: _BudgetsWithLastMonth(),
    );
    await tester.tap(find.text('Anggaran').first);
    await tester.runAsync(
      () => Future.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pumpAndSettle();

    final budget = Get.find<BudgetFormController>();
    expect(find.byType(Slider), findsOneWidget);
    await tester.runAsync(budget.refreshPreviousLimit);
    await tester.pumpAndSettle();
    expect(find.textContaining('Sama dengan bulan lalu'), findsOneWidget);

    await _reveal(tester, find.textContaining('Sama dengan bulan lalu'));
    await tester.tap(find.textContaining('Sama dengan bulan lalu'));
    await tester.pumpAndSettle();
    expect(budget.amountDigits.value, '750000');
    expect(find.text('750.000'), findsOneWidget);

    await tester.drag(find.byType(Slider), const Offset(60, 0));
    await tester.pumpAndSettle();
    expect(int.parse(budget.amountDigits.value) % 50000, 0);
    expect(budget.amountDigits.value, isNot('750000'));

    await tester.tap(find.text('Pengeluaran').first);
    await tester.pumpAndSettle();
  });
}
