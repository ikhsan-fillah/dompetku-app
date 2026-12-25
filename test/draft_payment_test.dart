import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/features/drafts/controllers/draft_controller.dart';
import 'package:dompetku_app/features/drafts/models/draft_model.dart';
import 'package:dompetku_app/features/drafts/repositories/draft_repository.dart';
import 'package:dompetku_app/features/transaction/models/transaction_model.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

class _Drafts implements DraftRepository {
  final statuses = <int, DraftStatus>{};

  @override
  Future<List<DraftModel>> getPending() async => const [];

  @override
  Future<void> setStatus(int id, DraftStatus status) async =>
      statuses[id] = status;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Tx implements TransactionRepository {
  final saved = <TransactionModel>[];

  @override
  Future<int> insert(TransactionModel transaction) async {
    saved.add(transaction);
    return saved.length;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

DraftModel _draft(String source, {String? note}) => DraftModel(
  id: 1,
  source: source,
  kind: TransactionType.expense,
  amount: 15000,
  merchant: 'Warung',
  categoryId: 1,
  note: note,
  detectedAt: DateTime.utc(2026, 12, 1, 10),
  dedupeKey: 'k-$source',
);

void main() {
  tearDown(Get.reset);

  test('draf GoPay yang dikonfirmasi menjadi eWallet dan gopay', () async {
    final tx = _Tx();
    final controller = DraftController(_Drafts(), tx);
    expect(await controller.confirm(_draft('GoPay')), isTrue);
    expect(tx.saved.single.paymentMethod, PaymentMethod.eWallet);
    expect(tx.saved.single.paymentProvider, 'gopay');
  });

  test('draf BRImo menjadi transfer bank dan bri', () async {
    final tx = _Tx();
    await DraftController(_Drafts(), tx).confirm(_draft('BRImo'));
    expect(tx.saved.single.paymentMethod, PaymentMethod.bankTransfer);
    expect(tx.saved.single.paymentProvider, 'bri');
  });

  test('draf manual membawa metode, penyedia, dan catatannya', () async {
    final tx = _Tx();
    final draft = DraftModel(
      id: 2,
      source: 'Manual',
      kind: TransactionType.expense,
      amount: 9000,
      categoryId: 1,
      paymentMethod: PaymentMethod.qris,
      note: 'bareng teman',
      detectedAt: DateTime.utc(2026, 12, 1),
      dedupeKey: 'manual:1',
    );
    await DraftController(_Drafts(), tx).confirm(draft);
    expect(tx.saved.single.paymentMethod, PaymentMethod.qris);
    expect(tx.saved.single.paymentProvider, isNull);
    expect(tx.saved.single.note, 'bareng teman');
  });

  test('sumber yang tidak dikenal tidak mengisi metode', () async {
    final tx = _Tx();
    await DraftController(_Drafts(), tx).confirm(_draft('Recurring'));
    expect(tx.saved.single.paymentMethod, isNull);
    expect(tx.saved.single.paymentProvider, isNull);
  });
}
