import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/features/budget/models/budget_model.dart';
import 'package:dompetku_app/features/budget/repositories/budget_repository.dart';
import 'package:dompetku_app/features/calendar/data/no_spend_repository.dart';
import 'package:dompetku_app/features/category/models/category_model.dart';
import 'package:dompetku_app/features/category/repositories/category_repository.dart';
import 'package:dompetku_app/features/dashboard/services/financial_calculation_service.dart';
import 'package:dompetku_app/features/recap/services/recap_calculation_service.dart';
import 'package:dompetku_app/features/transaction/models/transaction_model.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository.dart';
import 'package:get/get.dart';

/// Data contoh Rekap: 2026 dengan November dan jumlah bulanan seperti di
/// gambar acuan. Hanya untuk tes render, bukan data sungguhan.
class RekapFixture {
  RekapFixture() {
    _build();
  }

  final transactions = <TransactionModel>[];
  final budgets = <BudgetModel>[];
  final noSpend = <DateTime>{};

  static final _stamp = DateTime(2026, 1, 1);

  static final categories = [
    for (final (id, name, icon, color) in [
      (1, 'Makanan', 'restaurant', 0xFFE8862F),
      (2, 'Belanja', 'shopping_bag', 0xFFD9B26A),
      (3, 'Tagihan', 'receipt_long', 0xFFB98BD6),
      (4, 'Transportasi', 'directions_car', 0xFF5AB4E8),
      (5, 'Hiburan', 'movie', 0xFFE06C9F),
      (6, 'Gaji', 'payments', 0xFF7CC8F4),
    ])
      CategoryModel(
        id: id,
        name: name,
        type: id == 6 ? TransactionType.income : TransactionType.expense,
        iconKey: icon,
        colorValue: color,
        isDefault: false,
        isFavorite: false,
        sortOrder: id,
        isArchived: false,
        createdAt: _stamp,
        updatedAt: _stamp,
      ),
  ];

  int _id = 1;

  void _add(
    int month,
    int day,
    int category,
    int amount, {
    String? merchant,
    String? title,
    bool income = false,
  }) {
    transactions.add(
      TransactionModel(
        id: _id++,
        type: income ? TransactionType.income : TransactionType.expense,
        title: title ?? merchant ?? 'Catatan',
        amount: amount,
        transactionDate: DateTime(2026, month, day, 12),
        categoryId: category,
        merchantOrSource: merchant,
        createdAt: _stamp,
        updatedAt: _stamp,
      ),
    );
  }

  void _build() {
    const monthly = [
      1900000,
      1600000,
      1620000,
      1400000,
      1700000,
      2000000,
      1500000,
      1800000,
      2200000,
      1550000,
      1620000,
      1580000,
    ];
    const share = [(1, .36), (3, .22), (2, .20), (4, .14), (5, .08)];
    for (var m = 1; m <= 12; m++) {
      if (m == 11) continue;
      final total = monthly[m - 1];
      var left = total;
      for (var c = 0; c < share.length; c++) {
        final (cat, f) = share[c];
        final amount = c == share.length - 1 ? left : (total * f).round();
        left -= amount;
        final visits = cat == 1 ? 6 : 3;
        for (var v = 0; v < visits; v++) {
          _add(
            m,
            2 + v * 4 + c,
            cat,
            amount ~/ visits + (v == 0 ? amount % visits : 0),
            merchant: cat == 1 && v < (m == 12 ? 9 : 4)
                ? 'Warung Bu Sri'
                : null,
            title: '${categories[cat - 1].name} $m',
          );
        }
      }
      _add(m, 1, 6, m == 11 ? 4500000 : (m == 12 ? 2300000 : 2200000),
          title: 'Gaji', income: true);
    }
    // Desember 2025: hanya agar pil 2025 aktif.
    transactions.add(
      TransactionModel(
        id: _id++,
        type: TransactionType.income,
        title: 'Catatan lama',
        amount: 90000,
        transactionDate: DateTime(2025, 12, 20, 12),
        categoryId: 1,
        createdAt: _stamp,
        updatedAt: _stamp,
      ),
    );
    // Maret memuat pengeluaran tunggal terbesar.
    _add(3, 12, 3, 780000, title: 'Servis laptop');

    // November persis seperti acuan: 48 catatan, 22 hari berbelanja.
    final quiet = {3, 6, 9, 12, 16, 21, 25, 28};
    noSpend.addAll([for (final d in quiet) DateTime(2026, 11, d)]);
    final days = [
      for (var d = 1; d <= 30; d++)
        if (!quiet.contains(d)) d,
    ];
    // Hari termahal (14 Nov) hanya memuat satu belanjaan: Rp 245.000.
    final others = [for (final d in days) if (d != 14) d];
    // Makanan: 22 pembelian, Rp 584.000.
    for (var i = 0; i < 22; i++) {
      _add(
        11,
        i < 13 ? others[i % others.length] : others[(i - 13) ~/ 2],
        1,
        i < 9
            ? 18000
            : i < 13
            ? 23000
            : (i == 21 ? 38000 : 36500),
        merchant: i < 9
            ? 'Warung Bu Sri'
            : i < 13
            ? 'Kopi Tuku Margonda'
            : 'Makan siang $i',
      );
    }
    _add(11, 14, 2, 245000, merchant: 'Toko Laptop');
    for (var i = 0; i < 5; i++) {
      _add(11, others[(i * 4 + 3) % others.length], 2, 22200,
          merchant: 'Indomaret Point Kukusan');
    }
    for (var i = 0; i < 3; i++) {
      _add(11, others[(i * 7 + 1) % others.length], 3,
          i == 0 ? 140000 : 100000,
          title: 'Tagihan $i');
    }
    for (var i = 0; i < 14; i++) {
      _add(11, others[(i * 2) % others.length], 4, 15000, title: 'Ojek $i');
    }
    _add(11, others[4], 5, 37000, merchant: 'Indomaret Point Kukusan');
    _add(11, others[10], 5, 46500, title: 'Film');
    _add(11, others[15], 5, 46500, title: 'Musik');
    _add(11, 1, 6, 4500000, title: 'Gaji', income: true);

    // Anggaran: batas bulanan keseluruhan dan empat batas kategori di November.
    for (var m = 1; m <= 12; m++) {
      budgets.add(
        BudgetModel(
          id: 100 + m,
          name: 'Bulanan',
          amountLimit: m == 11 ? 1800000 : 1950000,
          startDate: DateTime(2026, m, 1),
          endDate: DateTime(2026, m + 1, 0),
          isArchived: false,
          createdAt: _stamp,
          updatedAt: _stamp,
        ),
      );
    }
    for (final (cat, name, limit) in [
      (4, 'Transportasi', 300000),
      (1, 'Makanan', 700000),
      (2, 'Belanja', 400000),
      (5, 'Hiburan', 120000),
    ]) {
      budgets.add(
        BudgetModel(
          id: 200 + cat,
          name: name,
          amountLimit: limit,
          categoryId: cat,
          startDate: DateTime(2026, 11, 1),
          endDate: DateTime(2026, 11, 30),
          isArchived: false,
          createdAt: _stamp,
          updatedAt: _stamp,
        ),
      );
    }
  }

  /// Memasang semua repository palsu dan layanan hitung ke GetX.
  void install() {
    Get.put<TransactionRepository>(_Transactions(this));
    Get.put<CategoryRepository>(_Categories());
    Get.put<BudgetRepository>(_Budgets(this));
    Get.put<NoSpendRepository>(_NoSpend(this));
    Get.put(const RecapCalculationService(FinancialCalculationService()));
  }
}

class _Transactions implements TransactionRepository {
  _Transactions(this.f);
  final RekapFixture f;
  @override
  Future<List<TransactionModel>> getAll({dynamic range}) async =>
      f.transactions;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Categories implements CategoryRepository {
  @override
  Future<List<CategoryModel>> getAll({bool includeArchived = false}) async =>
      RekapFixture.categories;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Budgets implements BudgetRepository {
  _Budgets(this.f);
  final RekapFixture f;
  @override
  Future<List<BudgetModel>> getAll({bool includeArchived = false}) async =>
      f.budgets;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoSpend implements NoSpendRepository {
  _NoSpend(this.f);
  final RekapFixture f;
  @override
  Future<Set<DateTime>> getAll() async => f.noSpend;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
