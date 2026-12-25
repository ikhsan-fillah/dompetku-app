import 'package:dompetku_app/core/constant/app_constant.dart';
import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/database/app_database.dart';
import 'package:dompetku_app/core/database/migrations.dart';
import 'package:dompetku_app/core/utils/date_range.dart';
import 'package:dompetku_app/features/category/data/category_local_data_source.dart';
import 'package:dompetku_app/features/category/repositories/category_repository_impl.dart';
import 'package:dompetku_app/features/transaction/models/transaction_model.dart';
import 'package:dompetku_app/features/transaction/services/transaction_list_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final _stamp = DateTime(2026, 12, 1);

TransactionModel _t(
  int id,
  int amount, {
  int categoryId = 1,
  PaymentMethod? method,
  String? provider,
  DateTime? at,
}) => TransactionModel(
  id: id,
  type: TransactionType.expense,
  title: 't$id',
  amount: amount,
  transactionDate: at ?? DateTime(2026, 12, 10, 12),
  categoryId: categoryId,
  paymentMethod: method,
  paymentProvider: provider,
  createdAt: _stamp,
  updatedAt: _stamp,
);

class _Db extends AppDatabase {
  Database? _db;

  @override
  Future<Database> get database async =>
      _db ??= await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: AppConstants.databaseVersion,
          onCreate: Migrations.onCreate,
          singleInstance: false,
        ),
      );

  @override
  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  const service = TransactionListService();

  List<int> ids(TransactionFilter f, List<TransactionModel> input) => [
    for (final item
        in service
            .build(
              transactions: input,
              categories: const [],
              advanced: f,
              sort: TransactionSort.nominalTerkecil,
            )
            .items)
      item.id,
  ];

  final data = [
    _t(1, 10000, method: PaymentMethod.cash),
    _t(2, 20000, method: PaymentMethod.eWallet, provider: 'gopay'),
    _t(
      3,
      30000,
      method: PaymentMethod.eWallet,
      provider: 'dana',
      categoryId: 2,
    ),
    _t(4, 40000, method: PaymentMethod.qris, categoryId: 2),
    _t(5, 50000, at: DateTime(2026, 11, 30, 23, 59)),
  ];

  test('tanpa saringan semuanya lolos', () {
    expect(TransactionFilter.none.isEmpty, isTrue);
    expect(ids(TransactionFilter.none, data), [1, 2, 3, 4, 5]);
  });

  test('atau di dalam satu jenis: metode dan penyedia', () {
    expect(
      ids(
        const TransactionFilter(
          methods: {PaymentMethod.cash, PaymentMethod.qris},
        ),
        data,
      ),
      [1, 4],
    );
    expect(ids(const TransactionFilter(providers: {'gopay'}), data), [2]);
    expect(
      ids(
        const TransactionFilter(
          methods: {PaymentMethod.cash},
          providers: {'dana'},
        ),
        data,
      ),
      [1, 3],
    );
    expect(ids(const TransactionFilter(categoryIds: {1, 2}), data), [
      1,
      2,
      3,
      4,
      5,
    ]);
  });

  test('dan antar jenis', () {
    expect(
      ids(
        const TransactionFilter(
          methods: {PaymentMethod.eWallet},
          categoryIds: {2},
        ),
        data,
      ),
      [3],
    );
    expect(
      ids(
        TransactionFilter(
          methods: const {PaymentMethod.eWallet, PaymentMethod.qris},
          minAmount: 30000,
          range: DateRange(
            start: DateTime(2026, 12, 1),
            end: DateTime(2026, 12, 31),
          ),
        ),
        data,
      ),
      [3, 4],
    );
  });

  test('nominal minimal sama dengan maksimal tetap menemukan transaksinya', () {
    expect(
      ids(const TransactionFilter(minAmount: 20000, maxAmount: 20000), data),
      [2],
    );
    expect(ids(const TransactionFilter(minAmount: 45000), data), [5]);
    expect(ids(const TransactionFilter(maxAmount: 15000), data), [1]);
  });

  test('rentang satu hari mencakup kedua ujung, dan hari lain tidak', () {
    final day = DateTime(2026, 11, 30);
    expect(
      ids(
        TransactionFilter(
          range: DateRange(start: day, end: day),
        ),
        data,
      ),
      [5],
    );
  });

  test('transactionCounts menghitung per kategori', () async {
    final db = _Db();
    final database = await db.database;
    await database.insert('categories', {
      'name': 'Uji',
      'type': 'expense',
      'icon_key': 'x',
      'color_value': 0,
      'is_default': 0,
      'is_favorite': 0,
      'sort_order': 99,
      'is_archived': 0,
      'created_at': '2026',
      'updated_at': '2026',
    });
    final cats = await database.query('categories');
    final id = cats.last['id'] as int;
    for (var i = 0; i < 3; i++) {
      await database.insert(
        'transactions',
        _t(0, 1000 + i, categoryId: id).toMap()..remove('id'),
      );
    }
    final repo = CategoryRepositoryImpl(CategoryLocalDataSource(db));
    final counts = await repo.transactionCounts();
    expect(counts[id], 3);
    expect(counts.containsKey(-1), isFalse);
    await db.close();
  });
}
