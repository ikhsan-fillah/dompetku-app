import 'package:dompetku_app/core/constant/domain_enums.dart';
import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/state/resource_state.dart';
import 'package:dompetku_app/features/drafts/controllers/draft_controller.dart';
import 'package:dompetku_app/features/drafts/models/draft_model.dart';
import 'package:dompetku_app/features/drafts/pages/drafts_page.dart';
import 'package:dompetku_app/features/drafts/repositories/draft_repository.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'transaksi_harness.dart';

class _Drafts implements DraftRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Tx implements TransactionRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class FakeDraftController extends DraftController {
  FakeDraftController() : super(_Drafts(), _Tx());

  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> load() async {}
}

DraftModel _draft(int id, String source, String merchant, int amount, int? cat) =>
    DraftModel(
      id: id,
      source: source,
      kind: TransactionType.expense,
      amount: amount,
      merchant: merchant,
      categoryId: cat,
      detectedAt: DateTime.now(),
      dedupeKey: 'k$id',
    );

void main() {
  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    final s = RenderKit.suffix(appearance);
    testWidgets('render Draf $s', (tester) async {
      final kit = RenderKit(tester);
      await kit.loadFonts();
      await kit.setUp(appearance);
      final c = FakeDraftController();
      Get.put<DraftController>(c);
      for (final k in sampleCategories()) {
        c.categoryById[k.id!] = k;
      }
      c.state.value = ResourceState.success([
        _draft(1, 'GoPay', 'Kopi Janji Jiwa', 25000, 1),
        _draft(2, 'BCA', 'Gaji', 48000, 5),
        _draft(3, 'OVO', 'Toko Sinar', 64000, 3),
      ]);
      await kit.show(const DraftsPage());
      await kit.shot('L19-$s');
    });
    testWidgets('render Kosong draf $s', (tester) async {
      final kit = RenderKit(tester);
      await kit.loadFonts();
      await kit.setUp(appearance);
      final c = FakeDraftController();
      Get.put<DraftController>(c);
      c.state.value = const ResourceState.empty();
      await kit.show(const DraftsPage());
      await kit.shot('L64-$s');
    });
  }
}
