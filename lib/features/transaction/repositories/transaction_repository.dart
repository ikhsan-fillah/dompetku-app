import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/utils/date_range.dart';

import '../models/transaction_model.dart';
import '../services/transaction_list_service.dart';

class TransactionPageRequest {
  const TransactionPageRequest({
    this.range,
    this.filter = TransactionTypeFilter.all,
    this.query = '',
    this.sort = TransactionSort.terbaru,
    this.limit = 25,
    this.offset = 0,
    this.categoryId,
    this.dateSort = TransactionDateSort.newest,
    this.categoryIds = const {},
    this.minAmount,
    this.maxAmount,
    this.paymentMethod,
    this.paymentProvider,
  });

  final DateRange? range;
  final TransactionTypeFilter filter;
  final String query;
  final TransactionSort sort;
  final int limit;
  final int offset;
  final int? categoryId;
  final TransactionDateSort dateSort;

  /// Saringan dari lembar "Urutkan & saring".
  final Set<int> categoryIds;
  final int? minAmount;
  final int? maxAmount;

  /// Saringan metode (nama `PaymentMethod`) atau penyedia (kunci `PaymentProvider`
  /// atau nama ketikan sendiri) dari chip metode di Transaksi. Salah satunya
  /// terisi; keduanya kosong berarti semua metode.
  final String? paymentMethod;
  final String? paymentProvider;
}

enum TransactionDateSort { newest, oldest }

class CategoryTransactionSummary {
  const CategoryTransactionSummary({required this.total, required this.count});

  final int total;
  final int count;
}

class TransactionSummary {
  const TransactionSummary({required this.income, required this.expense});

  final int income;
  final int expense;
}

abstract interface class TransactionPageRepository {
  Future<List<TransactionModel>> getPage(TransactionPageRequest request);

  /// Jumlah transaksi yang cocok dengan saringan [request].
  Future<int> countPage(TransactionPageRequest request);

  Future<TransactionSummary> getSummary({
    DateRange? range,
    TransactionTypeFilter filter = TransactionTypeFilter.all,
    String query = '',
  });

  Future<CategoryTransactionSummary> getCategorySummary({
    required int categoryId,
    DateRange? range,
  });
}

abstract interface class TransactionRepository {
  Future<List<TransactionModel>> getAll({DateRange? range});
  Future<TransactionModel?> getById(int id);
  Future<int> insert(TransactionModel transaction);
  Future<void> update(TransactionModel transaction);
  Future<void> delete(int id);
  Future<List<TransactionModel>> getByCategory(int categoryId);
  Future<int> getTotal({required TransactionType type, DateRange? range});

  /// Jumlah transaksi, opsional pada [range] (hari kalender lokal).
  Future<int> count({DateRange? range});

  /// Waktu transaksi paling awal, atau null bila belum ada.
  Future<DateTime?> firstTransactionDate();
}
