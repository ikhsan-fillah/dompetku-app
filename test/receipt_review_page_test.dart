import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/features/category/models/category_model.dart';
import 'package:dompetku_app/features/category/repositories/category_repository.dart';
import 'package:dompetku_app/features/receipt/services/receipt_ocr_service.dart';
import 'package:dompetku_app/features/receipt/services/receipt_parser.dart';
import 'package:dompetku_app/features/receipt/views/receipt_review_page.dart';
import 'package:dompetku_app/features/transaction/models/transaction_model.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _raw = '''
INDOMARET
Kukusan, Depok
18/12/2026 19:42
Indomie goreng x4 12.400
Susu UHT 1L 19.900
Roti tawar 15.500
Sabun cuci piring 16.400
TOTAL 64.200
TUNAI 100.000
''';

const _mismatch = '''
INDOMARET
18/12/2026 19:42
Indomie goreng x4 12.400
Susu UHT 1L 19.900
TOTAL 64.200
''';

class _Categories implements CategoryRepository {
  @override
  Future<List<CategoryModel>> getAll({bool includeArchived = false}) async => [
    CategoryModel(
      id: 7,
      name: 'Belanja',
      type: TransactionType.expense,
      iconKey: 'shopping-bag',
      colorValue: 0xFF886644,
      isDefault: true,
      isFavorite: false,
      sortOrder: 1,
      isArchived: false,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    ),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Transactions implements TransactionRepository {
  final saved = <TransactionModel>[];

  @override
  Future<int> insert(TransactionModel transaction) async {
    saved.add(transaction);
    return saved.length;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  tearDown(Get.reset);

  late _Transactions transactions;

  Future<void> open(
    WidgetTester tester, {
    String raw = _raw,
    Appearance appearance = Appearance.classic,
    double scale = 1,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final service = AppearanceService(SharedPrefsService());
    await service.select(appearance);
    Get.put(service);
    Get.put<CategoryRepository>(_Categories());
    transactions = _Transactions();
    Get.put<TransactionRepository>(transactions);
    final parsed = const ReceiptParser().parse(raw);
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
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
        home: ReceiptReviewPage(
          scanResult: ReceiptScanResult.success(raw, parsed),
          initialMerchant: parsed.merchant,
          initialDate: parsed.date,
          initialTotal: parsed.total,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final appearance in Appearance.values) {
    for (final scale in [1.0, 1.3]) {
      testWidgets(
        '$appearance @ $scale: barang tampil dan cocok dengan total',
        (tester) async {
          await open(tester, appearance: appearance, scale: scale);
          expect(find.text('Indomie goreng x4'), findsOneWidget);
          // Pada teks besar barang terakhir ada di bawah layar.
          await tester.scrollUntilVisible(
            find.text('Sabun cuci piring'),
            100,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text('Sabun cuci piring'), findsOneWidget);
          expect(find.byKey(const Key('receipt-items-match')), findsOneWidget);
          expect(
            find.text(
              appearance == Appearance.classic
                  ? 'Cocok dengan jumlah barang'
                  : 'Cocok dengan jumlah 4 barang',
            ),
            findsOneWidget,
          );
          // Alamat tiruan tidak lagi dicetak di kertas struk.
          expect(find.textContaining('Kaliurang'), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('jumlah barang tidak cocok: daftar dan tanda disembunyikan', (
    tester,
  ) async {
    await open(tester, raw: _mismatch);
    expect(find.text('Indomie goreng x4'), findsNothing);
    expect(find.byKey(const Key('receipt-items-match')), findsNothing);
    expect(find.text('TOTAL'), findsOneWidget);
  });

  testWidgets('mengubah total sendiri menghilangkan tanda cocok', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('Rp 64.200'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '70000');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('receipt-items-match')), findsNothing);
    expect(find.text('Indomie goreng x4'), findsNothing);
    expect(find.text('Rp 70.000'), findsWidgets);
  });

  testWidgets('Konfirmasi menyimpan pengeluaran sebesar total', (tester) async {
    await open(tester, appearance: Appearance.duneNight);
    await tester.ensureVisible(find.byKey(const Key('receipt-confirm')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('receipt-confirm')));
    await tester.pumpAndSettle();
    expect(transactions.saved, hasLength(1));
    expect(transactions.saved.single.amount, 64200);
    expect(transactions.saved.single.type, TransactionType.expense);
  });
}
