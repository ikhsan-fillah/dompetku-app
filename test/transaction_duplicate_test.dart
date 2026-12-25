import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/database/app_database.dart';
import 'package:dompetku_app/core/database/migrations.dart';
import 'package:dompetku_app/core/services/data_refresh_service.dart';
import 'package:dompetku_app/core/utils/date_range.dart';
import 'package:dompetku_app/features/category/models/category_model.dart';
import 'package:dompetku_app/features/category/repositories/category_repository.dart';
import 'package:dompetku_app/features/dashboard/controllers/dashboard_controller.dart';
import 'package:dompetku_app/features/dashboard/services/financial_calculation_service.dart';
import 'package:dompetku_app/features/transaction/controllers/transaction_controller.dart';
import 'package:dompetku_app/features/transaction/data/transaction_local_data_source.dart';
import 'package:dompetku_app/features/transaction/models/transaction_model.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository_impl.dart';
import 'package:dompetku_app/features/transaction/services/transaction_list_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Duplikat dan catatan baru tetap tampil bila app hidup melewati tengah
/// malam: rentang preset ikut maju, rentang kustom tidak digeser.
class _Db extends AppDatabase {
  Database? _db;

  @override
  Future<Database> get database async =>
      _db ??= await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 3,
          singleInstance: false,
          onCreate: Migrations.onCreate,
        ),
      );
}

class _Categories implements CategoryRepository {
  @override
  Future<List<CategoryModel>> getAll({bool includeArchived = false}) async =>
      [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _beforeMidnight = DateTime(2025, 12, 10, 23, 50);
final _afterMidnight = DateTime(2025, 12, 11, 0, 18);

void main() {
  sqfliteFfiInit();
  tearDown(Get.reset);

  var now = _beforeMidnight;

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 200));

  Future<(TransactionController, TransactionRepositoryImpl)> open({
    DateRange? custom,
  }) async {
    now = _beforeMidnight;
    final repository = TransactionRepositoryImpl(
      TransactionLocalDataSource(_Db()),
    );
    Get.put(DataRefreshService());
    await repository.insert(
      TransactionModel(
        type: TransactionType.expense,
        title: 'Kopi',
        amount: 1000,
        transactionDate: DateTime(2025, 12, 10, 8),
        categoryId: 1,
        createdAt: now,
        updatedAt: now,
      ),
    );
    final controller = Get.put(
      TransactionController(
        repository,
        clock: () => now,
        initialRange: custom,
        initialPreset: custom == null ? DateRangePreset.currentMonth : null,
      ),
    );
    await settle();
    return (controller, repository);
  }

  test('rentang dibuat kemarin: duplikat tampil, jadi dua baris', () async {
    final (c, repository) = await open();
    expect(c.range.value!.end, DateTime(2025, 12, 10));
    now = _afterMidnight;
    final copy = await c.duplicate(c.state.value.data!.first);
    await settle();
    expect(copy?.id, isNotNull);
    expect(c.range.value!.end, DateTime(2025, 12, 11));
    expect(c.isShown(copy!), isTrue);
    expect(c.state.value.data, hasLength(2));
    expect(c.state.value.data!.first.id, copy.id);
    expect(await repository.getAll(), hasLength(2));
  });

  test('rentang kustom tidak digeser; salinannya dinyatakan di luar', () async {
    final custom = DateRange(
      start: DateTime(2025, 12, 1),
      end: DateTime(2025, 12, 10),
    );
    final (c, repository) = await open(custom: custom);
    now = _afterMidnight;
    final copy = await c.duplicate(c.state.value.data!.first);
    await settle();
    expect(c.range.value!.end, DateTime(2025, 12, 10));
    expect(c.isShown(copy!), isFalse);
    expect(c.state.value.data, hasLength(1));
    // "Lihat": saringan dilepas dan Bulan ini dibuka.
    c.resetCriteria();
    await c.setPreset(DateRangePreset.currentMonth);
    await settle();
    expect(c.state.value.data, hasLength(2));
    // Urungkan menghapus salinannya saja.
    await c.delete(copy.id!);
    final rest = await repository.getAll();
    expect(rest, hasLength(1));
    expect(rest.single.id, isNot(copy.id));
  });

  test('ketuk dua kali cepat hanya membuat satu salinan', () async {
    final (c, repository) = await open();
    final item = c.state.value.data!.first;
    final both = await Future.wait([c.duplicate(item), c.duplicate(item)]);
    expect(both.whereType<TransactionModel>(), hasLength(1));
    expect(await repository.getAll(), hasLength(2));
  });

  test('data berubah atau app aktif lagi memajukan periode preset', () async {
    final (c, _) = await open();
    now = _afterMidnight;
    Get.find<DataRefreshService>().bump();
    await settle();
    expect(c.range.value!.end, DateTime(2025, 12, 11));
  });

  test('saringan lain ikut menentukan salinan tampil atau tidak', () async {
    final (c, _) = await open();
    final item = c.state.value.data!.first;
    expect(c.isShown(item), isTrue);
    c.setFilter(TransactionTypeFilter.income);
    expect(c.isShown(item), isFalse);
    c.setFilter(TransactionTypeFilter.all);
    c.query.value = 'teh';
    expect(c.isShown(item), isFalse);
    c.query.value = 'kop';
    expect(c.isShown(item), isTrue);
    c.minAmount.value = 2000;
    expect(c.isShown(item), isFalse);
    await settle();
  });

  test('Beranda: periode preset maju, rentang kustom tetap', () async {
    now = _beforeMidnight;
    final controller = Get.put(
      DashboardController(
        TransactionRepositoryImpl(TransactionLocalDataSource(_Db())),
        const FinancialCalculationService(),
        _Categories(),
        clock: () => now,
      ),
    );
    await settle();
    expect(controller.range.value.end, DateTime(2025, 12, 10));
    now = _afterMidnight;
    await controller.refreshDashboard(silent: true);
    expect(controller.range.value.end, DateTime(2025, 12, 11));
    await controller.setRange(
      DateRange(start: DateTime(2025, 12, 1), end: DateTime(2025, 12, 5)),
    );
    await controller.refreshDashboard(silent: true);
    expect(controller.range.value.end, DateTime(2025, 12, 5));
  });
}
