import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/core/utils/date_range.dart';
import 'package:dompetku_app/core/widgets/dune/dune_page.dart';
import 'package:dompetku_app/features/category/models/category_model.dart';
import 'package:dompetku_app/features/category/repositories/category_repository.dart';
import 'package:dompetku_app/features/dashboard/services/financial_calculation_service.dart';
import 'package:dompetku_app/features/report/controllers/report_controller.dart';
import 'package:dompetku_app/features/report/views/report_page.dart';
import 'package:dompetku_app/features/transaction/models/transaction_model.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository.dart';
import 'package:dompetku_app/features/trend/services/trend_style_preference.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Transactions implements TransactionRepository {
  _Transactions(this.items);
  final List<TransactionModel> items;

  @override
  Future<List<TransactionModel>> getAll({DateRange? range}) async =>
      List.of(items);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Categories implements CategoryRepository {
  @override
  Future<List<CategoryModel>> getAll({bool includeArchived = false}) async => [
    CategoryModel(
      id: 1,
      name: 'Makanan',
      type: TransactionType.expense,
      iconKey: 'restaurant',
      colorValue: 0xFFE57373,
      isDefault: false,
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

TransactionModel _tx(
  TransactionType type,
  int amount,
  DateTime date, {
  PaymentMethod? method,
  String? provider,
}) => TransactionModel(
  id: amount,
  type: type,
  title: 'Kopi',
  amount: amount,
  transactionDate: date,
  categoryId: 1,
  paymentMethod: method,
  paymentProvider: provider,
  createdAt: date,
  updatedAt: date,
);

void main() {
  final now = DateTime.now();
  final first = DateTime(now.year, now.month, 1);

  tearDown(Get.reset);

  Future<void> open(
    WidgetTester tester, {
    Appearance appearance = Appearance.classic,
    double scale = 1,
    bool withPayments = true,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final service = AppearanceService(SharedPrefsService());
    await service.select(appearance);
    Get.put(service);
    Get.put(
      ReportController(
        _Transactions([
          _tx(
            TransactionType.expense,
            75000,
            first,
            method: withPayments ? PaymentMethod.eWallet : null,
            provider: withPayments ? 'gopay' : null,
          ),
          _tx(
            TransactionType.expense,
            25000,
            first,
            method: withPayments ? PaymentMethod.cash : null,
          ),
          _tx(TransactionType.income, 500000, first),
        ]),
        _Categories(),
        const FinancialCalculationService(),
      ),
    );
    tester.view.physicalSize = const Size(360, 3200);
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
        home: const ReportPage(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('klasik: metode pembayaran tampil dengan aplikasi terbesar', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Metode pembayaran'), findsOneWidget);
    expect(find.text('E-wallet'), findsOneWidget);
    expect(find.text('Tunai'), findsOneWidget);
    expect(find.text('1 transaksi · 75%'), findsOneWidget);
    expect(find.text('GoPay Rp75.000'), findsOneWidget);
  });

  testWidgets('tanpa metode terisi, kartu metode pembayaran disembunyikan', (
    tester,
  ) async {
    await open(tester, withPayments: false);
    expect(find.text('Metode pembayaran'), findsNothing);
  });

  testWidgets(
    'garis atau batang: pilihan tersimpan dan hari tetap bisa dipilih',
    (tester) async {
      await open(tester);
      expect(find.text('Ketuk batang'), findsWidgets);
      final line = find.byKey(const Key('trend-style-line')).first;
      await tester.ensureVisible(line);
      await tester.tap(line);
      await tester.pumpAndSettle();
      expect(find.text('Ketuk titik'), findsWidgets);
      expect(await TrendStylePreference.loadAsLine(), isTrue);

      // Menyentuh hari di mode garis memunculkan gelembung yang sama.
      final slot = find.byKey(const ValueKey('trend-bar-0')).first;
      await tester.ensureVisible(slot);
      await tester.tap(slot);
      await tester.pumpAndSettle();
      expect(find.textContaining('Rp100.000'), findsWidgets);
      expect(tester.takeException(), isNull);

      final bars = find.byKey(const Key('trend-style-bar')).first;
      await tester.tap(bars);
      await tester.pumpAndSettle();
      expect(await TrendStylePreference.loadAsLine(), isFalse);
    },
  );

  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets(
        '${appearance.name} teks ${(scale * 100).round()}%: laporan, metode pembayaran, garis',
        (tester) async {
          await open(tester, appearance: appearance, scale: scale);
          expect(find.byType(DuneBackdrop), findsOneWidget);
          expect(find.text('Laporan'), findsOneWidget);
          expect(find.text('Per hari'), findsOneWidget);
          expect(find.text('Metode pembayaran'), findsOneWidget);
          // Grup E-wallet terbuka bawaan dan menampilkan aplikasi terbesar.
          expect(find.text('GoPay'), findsOneWidget);
          expect(find.text('Rp 75.000'), findsWidgets);
          expect(tester.takeException(), isNull);

          final line = find.text('Garis').first;
          await tester.ensureVisible(line);
          await tester.tap(line);
          await tester.pumpAndSettle();
          expect(await TrendStylePreference.loadAsLine(), isTrue);
          expect(tester.takeException(), isNull);

          await tester.tap(find.text('Batang').first);
          await tester.pumpAndSettle();
          expect(await TrendStylePreference.loadAsLine(), isFalse);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
