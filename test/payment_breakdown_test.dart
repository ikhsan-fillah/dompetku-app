import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/features/report/services/payment_breakdown_service.dart';
import 'package:dompetku_app/features/transaction/models/transaction_model.dart';
import 'package:flutter_test/flutter_test.dart';

final _at = DateTime(2026, 12, 10);

TransactionModel _t(int amount, PaymentMethod? method, [String? provider]) =>
    TransactionModel(
      type: TransactionType.expense,
      title: 't',
      amount: amount,
      transactionDate: _at,
      categoryId: 1,
      paymentMethod: method,
      paymentProvider: provider,
      createdAt: _at,
      updatedAt: _at,
    );

void main() {
  test('jumlah semua kelompok sama dengan total, terbesar dulu', () {
    final input = [
      _t(10000, PaymentMethod.cash),
      _t(50000, PaymentMethod.eWallet, 'gopay'),
      _t(30000, PaymentMethod.eWallet, 'dana'),
      _t(5000, PaymentMethod.eWallet),
      _t(7000, PaymentMethod.qris),
      _t(2000, null),
    ];
    final groups = PaymentBreakdownService.build(input);
    expect(
      groups.fold<int>(0, (s, g) => s + g.total),
      input.fold<int>(0, (s, t) => s + t.amount),
    );
    expect(groups.fold<int>(0, (s, g) => s + g.count), input.length);
    expect(groups.map((g) => g.method).toList(), [
      PaymentMethod.eWallet,
      PaymentMethod.cash,
      PaymentMethod.qris,
      null,
    ]);
    final wallet = groups.first;
    expect(wallet.total, 85000);
    expect(wallet.providers.map((p) => p.provider).toList(), [
      'gopay',
      'dana',
      null,
    ]);
    expect(wallet.providers.fold<int>(0, (s, p) => s + p.total), wallet.total);
  });

  test(
    'transaksi tanpa metode masuk kelompok null; kosong menghasilkan kosong',
    () {
      final groups = PaymentBreakdownService.build([_t(1000, null)]);
      expect(groups.single.method, isNull);
      expect(groups.single.total, 1000);
      expect(PaymentBreakdownService.build(const []), isEmpty);
    },
  );
}
