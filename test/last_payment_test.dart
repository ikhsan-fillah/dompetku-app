import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/utils/date_range.dart';
import 'package:dompetku_app/features/category/models/category_model.dart';
import 'package:dompetku_app/features/category/repositories/category_repository.dart';
import 'package:dompetku_app/features/receipt/services/receipt_ocr_service.dart';
import 'package:dompetku_app/features/transaction/controllers/transaction_form_controller.dart';
import 'package:dompetku_app/features/transaction/models/transaction_model.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dompetku_app/core/services/shared_prefs_service.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _now = DateTime(2026, 9, 29, 12);

class _Transactions implements TransactionRepository {
  final inserted = <TransactionModel>[];
  final updated = <TransactionModel>[];

  @override
  Future<int> insert(TransactionModel transaction) async {
    inserted.add(transaction);
    return 1;
  }

  @override
  Future<void> update(TransactionModel transaction) async {
    updated.add(transaction);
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

void main() {
  late _Transactions repository;

  TransactionFormController build() => TransactionFormController(
    repository,
    _Categories(),
    ocr: ReceiptOcrService(_NoopReceiptTextRecognizer()),
    preferences: SharedPrefsService(),
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repository = _Transactions();
  });
  tearDown(Get.reset);

  test('tanpa catatan sebelumnya metode awal adalah Tunai', () async {
    final controller = build();
    await controller.startNew();
    expect(controller.paymentMethod.value, PaymentMethod.cash);
    expect(controller.paymentProvider.value, isNull);
  });

  test(
    'metode dan penyedia terakhir diingat untuk catatan berikutnya',
    () async {
      final first = build();
      await first.startNew();
      first.amountDigits.value = '5000';
      first.choosePayment(PaymentMethod.eWallet, 'gopay');
      expect(await first.save(), isTrue);

      final second = build();
      await second.startNew();
      expect(second.paymentMethod.value, PaymentMethod.eWallet);
      expect(second.paymentProvider.value, 'gopay');
    },
  );

  test('metode Tunai terakhir menghapus ingatan penyedia', () async {
    final first = build();
    await first.startNew();
    first.amountDigits.value = '5000';
    first.choosePayment(PaymentMethod.eWallet, 'dana');
    await first.save();
    await first.startNew();
    first.amountDigits.value = '7000';
    first.choosePayment(PaymentMethod.cash);
    await first.save();

    final next = build();
    await next.startNew();
    expect(next.paymentMethod.value, PaymentMethod.cash);
    expect(next.paymentProvider.value, isNull);
  });

  test('menyunting catatan lama tidak mengganti ingatan', () async {
    final first = build();
    await first.startNew();
    first.amountDigits.value = '5000';
    first.choosePayment(PaymentMethod.qris);
    await first.save();

    final edit = build();
    await edit.startEdit(
      TransactionModel(
        id: 7,
        type: TransactionType.expense,
        title: 'Lama',
        amount: 20000,
        transactionDate: _now,
        categoryId: 1,
        paymentMethod: PaymentMethod.bankTransfer,
        paymentProvider: 'bca',
        createdAt: _now,
        updatedAt: _now,
      ),
    );
    edit.amountDigits.value = '6000';
    await edit.save();

    final next = build();
    await next.startNew();
    expect(next.paymentMethod.value, PaymentMethod.qris);
  });

  test('nilai tersimpan yang rusak diabaikan', () async {
    SharedPreferences.setMockInitialValues({
      'metodeTerakhir': 'bukan-metode|x',
    });
    final controller = build();
    await controller.startNew();
    expect(controller.paymentMethod.value, PaymentMethod.cash);
  });
}
