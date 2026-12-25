import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/features/category/models/category_model.dart';
import 'package:dompetku_app/features/category/repositories/category_repository.dart';
import 'package:dompetku_app/features/receipt/services/receipt_ocr_service.dart';
import 'package:dompetku_app/features/receipt/services/receipt_parser.dart';
import 'package:dompetku_app/features/receipt/views/receipt_review_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'transaksi_harness.dart';

class _Cats implements CategoryRepository {
  @override
  Future<List<CategoryModel>> getAll({bool includeArchived = false}) async =>
      sampleCategories();

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    final s = RenderKit.suffix(appearance);
    testWidgets('render Periksa struk $s', (tester) async {
      final kit = RenderKit(tester);
      await kit.loadFonts();
      await kit.setUp(appearance);
      Get.put<CategoryRepository>(_Cats());
      final parsed = ParsedReceipt(
        merchant: 'Indomaret Point Kukusan',
        date: DateTime(2026, 12, 18, 19, 42),
        total: 64200,
        items: const [
          ReceiptItem(name: 'Indomie goreng x4', amount: 12400),
          ReceiptItem(name: 'Susu UHT 1L', amount: 19900),
          ReceiptItem(name: 'Roti tawar', amount: 15500),
          ReceiptItem(name: 'Sabun cuci piring', amount: 16400),
        ],
      );
      await kit.show(
        ReceiptReviewPage(
          scanResult: ReceiptScanResult.success('x', parsed),
          initialMerchant: parsed.merchant,
          initialDate: parsed.date,
          initialTotal: parsed.total,
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await kit.shot('L11-$s');
    });
  }
}
