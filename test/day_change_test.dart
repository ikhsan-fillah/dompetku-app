import 'package:dompetku_app/core/services/data_refresh_service.dart';
import 'package:dompetku_app/core/services/day_change_watcher.dart';
import 'package:dompetku_app/core/utils/date_range.dart';
import 'package:dompetku_app/features/category/controllers/category_detail_controller.dart';
import 'package:dompetku_app/features/category/models/category_model.dart';
import 'package:dompetku_app/features/category/repositories/category_repository.dart';
import 'package:dompetku_app/features/dashboard/services/financial_calculation_service.dart';
import 'package:dompetku_app/features/report/controllers/report_controller.dart';
import 'package:dompetku_app/features/transaction/models/transaction_model.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

class _Transactions implements TransactionRepository, TransactionPageRepository {
  DateRange? pageRange;

  @override
  Future<List<TransactionModel>> getAll({DateRange? range}) async => const [];

  @override
  Future<List<TransactionModel>> getPage(TransactionPageRequest request) async {
    pageRange = request.range;
    return const [];
  }

  @override
  Future<CategoryTransactionSummary> getCategorySummary({
    required int categoryId,
    DateRange? range,
  }) async => const CategoryTransactionSummary(total: 0, count: 0);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Categories implements CategoryRepository {
  @override
  Future<List<CategoryModel>> getAll({bool includeArchived = false}) async =>
      const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late DataRefreshService refresh;
  late _Transactions transactions;
  var now = DateTime(2026, 11, 30, 23, 50);

  setUp(() {
    Get.testMode = true;
    now = DateTime(2026, 11, 30, 23, 50);
    refresh = Get.put(DataRefreshService());
    transactions = _Transactions();
  });
  tearDown(Get.reset);

  /// Hari (dan bulan) berganti, lalu sinyal muat ulang dikirim.
  Future<void> nextDay() async {
    now = DateTime(2026, 12, 1, 0, 1);
    refresh.bump();
    await pumpEventQueue();
  }

  ReportController report() => Get.put(
    ReportController(
      transactions,
      _Categories(),
      const FinancialCalculationService(),
      clock: () => now,
    ),
  );

  test('Laporan bulan berjalan ikut pindah saat hari berganti', () async {
    final controller = report();
    await controller.loadMonth(now);
    expect(controller.range.value.end, DateTime(2026, 11, 30));

    await nextDay();

    expect(controller.month.value, DateTime(2026, 12));
    expect(controller.range.value.start, DateTime(2026, 12, 1));
    expect(controller.range.value.end, DateTime(2026, 12, 1));
  });

  test('Laporan bulan pilihan sendiri tidak berubah', () async {
    final controller = report();
    await controller.loadMonth(DateTime(2026, 9));

    await nextDay();

    expect(controller.month.value, DateTime(2026, 9));
    expect(controller.range.value.end, DateTime(2026, 9, 30));
  });

  test('Rincian kategori memakai bulan yang baru', () async {
    Get.routing.args = <String, Object?>{'categoryId': 1};
    final controller = Get.put(
      CategoryDetailController(
        transactions,
        _Categories(),
        clock: () => now,
      ),
    );
    await pumpEventQueue();
    expect(transactions.pageRange!.end, DateTime(2026, 11, 30));

    await nextDay();

    expect(controller.range.value.start, DateTime(2026, 12, 1));
    expect(transactions.pageRange!.end, DateTime(2026, 12, 1));
  });

  testWidgets('pengawas hari memberi tahu sekali tiap tengah malam', (
    tester,
  ) async {
    var clock = DateTime(2026, 12, 24, 23, 59);
    var calls = 0;
    final watcher = DayChangeWatcher(
      onNewDay: () => calls++,
      clock: () => clock,
    )..start();

    clock = DateTime(2026, 12, 25, 0, 0, 2);
    await tester.pump(const Duration(minutes: 2));
    expect(calls, 1);

    clock = DateTime(2026, 12, 26, 0, 0, 2);
    await tester.pump(const Duration(days: 1, minutes: 1));
    expect(calls, 2);
    watcher.dispose();
  });
}
