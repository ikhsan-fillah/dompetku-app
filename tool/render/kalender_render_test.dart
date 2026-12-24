import 'package:dompetku_app/core/services/appearance_service.dart';
import 'package:dompetku_app/core/state/resource_state.dart';
import 'package:dompetku_app/features/calendar/controllers/calendar_controller.dart';
import 'package:dompetku_app/features/calendar/pages/calendar_page.dart';
import 'package:dompetku_app/features/calendar/services/spending_calendar_service.dart';
import 'package:dompetku_app/features/calendar/data/no_spend_repository.dart';
import 'package:dompetku_app/features/transaction/repositories/transaction_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'transaksi_harness.dart';

class _Tx implements TransactionRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _NoSpend implements NoSpendRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class FakeCalendarController extends CalendarController {
  FakeCalendarController()
    : super(_Tx(), _NoSpend(), clock: () => DateTime(2026, 12, 19, 10));

  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> load() async {}
}

void main() {
  for (final appearance in [Appearance.duneNight, Appearance.duneDay]) {
    testWidgets('render Kalender ${appearance.name}', (tester) async {
      final kit = RenderKit(tester);
      await kit.loadFonts();
      await kit.setUp(appearance);
      final c = FakeCalendarController();
      Get.put<CalendarController>(c);
      // Desember 2026 seperti kanvas, hari ini tanggal 19.
      c.month.value = DateTime(2026, 12);
      const fills = {
        1: .45, 2: .3, 4: .85, 6: .5, 7: .35, 8: .4, 11: .75, 13: .8,
        14: .6, 15: .35, 16: .3, 17: .6, 18: .5, 19: .3, //
      };
      final days = <CalendarDay>[
        for (var d = 1; d <= 31; d++)
          CalendarDay(
            date: DateTime(2026, 12, d),
            spent: fills.containsKey(d) ? 40000 : ({5, 10, 12}.contains(d) ? 260000 : 0),
            count: fills.containsKey(d) || {5, 10, 12}.contains(d) ? 2 : (d == 3 ? 0 : 0),
            fill: fills[d] ?? ({5, 10, 12}.contains(d) ? 1 : 0),
            splurge: {5, 10, 12}.contains(d),
            noSpend: d == 3,
            canPatch: d == 9,
            biggest: d == 12 ? tx(9, 'Belanja bulanan', 184000, 3, DateTime(2026, 12, 12)) : null,
          ),
      ];
      c.state.value = ResourceState.success(days);
      c.selected.value = DateTime(2026, 12, 12);
      c.streak.value = 0;
      await kit.show(const CalendarPage());
      await kit.shot('L14-${RenderKit.suffix(appearance)}');
    });
  }
}
