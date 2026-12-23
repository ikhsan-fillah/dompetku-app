import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/theme/app_theme.dart';
import 'package:dompetku_app/core/utils/date_range.dart';
import 'package:dompetku_app/features/budget/models/budget_model.dart';
import 'package:dompetku_app/features/budget/repositories/budget_repository.dart';
import 'package:dompetku_app/features/category/models/category_model.dart';
import 'package:dompetku_app/features/calendar/data/no_spend_repository.dart';
import 'package:dompetku_app/features/calendar/services/spending_calendar_service.dart';
import 'package:dompetku_app/features/category/repositories/category_repository.dart';
import 'package:dompetku_app/features/dashboard/services/financial_calculation_service.dart';
import 'package:dompetku_app/features/recap/pages/monthly_recap_page.dart';
import 'package:dompetku_app/features/recap/services/recap_calculation_service.dart';
import 'package:dompetku_app/features/transaction/models/transaction_model.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

class _Tx implements TransactionRepository {
  _Tx(this.items);
  final List<TransactionModel> items;

  @override
  Future<List<TransactionModel>> getAll({DateRange? range}) async => items;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Budgets implements BudgetRepository {
  @override
  Future<List<BudgetModel>> getAll({bool includeArchived = false}) async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Categories implements CategoryRepository {
  @override
  Future<List<CategoryModel>> getAll({bool includeArchived = false}) async =>
      [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoSpend implements NoSpendRepository {
  _NoSpend(this.days);
  final Set<DateTime> days;

  @override
  Future<Set<DateTime>> getAll() async => days;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

TransactionModel _expense(DateTime date) => TransactionModel(
  type: TransactionType.expense,
  title: 'Kopi',
  amount: 10000,
  transactionDate: date,
  categoryId: 1,
  createdAt: date,
  updatedAt: date,
);

void main() {
  group('completeMonthDays', () {
    final now = DateTime(2026, 12, 23);
    final november = {for (var d = 1; d <= 30; d++) DateTime(2026, 11, d)};

    test('bulan lewat yang semua harinya tercatat memberi jumlah harinya', () {
      expect(
        SpendingCalendarService.completeMonthDays(
          month: DateTime(2026, 11),
          recorded: november,
          now: now,
        ),
        30,
      );
    });

    test('satu hari bolong membatalkan kartu', () {
      expect(
        SpendingCalendarService.completeMonthDays(
          month: DateTime(2026, 11),
          recorded: {...november}..remove(DateTime(2026, 11, 14)),
          now: now,
        ),
        isNull,
      );
    });

    test(
      'bulan berjalan belum dihitung walau semua hari sampai kini tercatat',
      () {
        expect(
          SpendingCalendarService.completeMonthDays(
            month: DateTime(2026, 12),
            recorded: {for (var d = 1; d <= 23; d++) DateTime(2026, 12, d)},
            now: now,
          ),
          isNull,
        );
      },
    );

    test('Februari kabisat punya 29 hari', () {
      expect(
        SpendingCalendarService.completeMonthDays(
          month: DateTime(2028, 2),
          recorded: {for (var d = 1; d <= 29; d++) DateTime(2028, 2, d)},
          now: DateTime(2028, 3, 2),
        ),
        29,
      );
    });
  });

  Future<void> openNovember(
    WidgetTester tester, {
    required Set<int> skipped,
    Set<DateTime> patched = const {},
  }) async {
    Get.put<TransactionRepository>(
      _Tx([
        for (var d = 1; d <= 30; d++)
          if (!skipped.contains(d)) _expense(DateTime(2026, 11, d)),
      ]),
    );
    Get.put<BudgetRepository>(_Budgets());
    Get.put<CategoryRepository>(_Categories());
    Get.put<NoSpendRepository>(_NoSpend(patched));
    Get.put(const RecapCalculationService(FinancialCalculationService()));
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.light,
        home: const MonthlyRecapPage(year: 2026, month: 11),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<bool> reachesStreak(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      if (find.text('Tanpa putus').evaluate().isNotEmpty) return true;
      await tester.tapAt(const Offset(340, 400));
      await tester.pump(const Duration(milliseconds: 700));
    }
    return find.text('Tanpa putus').evaluate().isNotEmpty;
  }

  tearDown(Get.reset);

  testWidgets('bulan penuh tercatat: kartu hari tanpa putus ada', (
    tester,
  ) async {
    await openNovember(tester, skipped: {});
    expect(await reachesStreak(tester), isTrue);
    expect(find.text('30 hari'), findsOneWidget);
  });

  testWidgets('hari bolong yang ditambal tetap menyambung', (tester) async {
    await openNovember(
      tester,
      skipped: {14},
      patched: {DateTime(2026, 11, 14)},
    );
    expect(await reachesStreak(tester), isTrue);
  });

  testWidgets('hari bolong tanpa tambalan: tidak ada kartunya', (tester) async {
    await openNovember(tester, skipped: {14});
    expect(await reachesStreak(tester), isFalse);
  });
}
