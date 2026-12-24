import 'dart:async';

import 'package:dompetku_app/core/theme/dune/dune_theme.dart';
import 'package:dompetku_app/core/widgets/dune/dune_fold.dart';
import 'package:dompetku_app/core/widgets/dune/dune_note_flight.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

const _note = DuneNote(id: 7, title: 'Kopi', amount: 25000, isIncome: false);

Future<BuildContext> _pump(
  WidgetTester tester, {
  bool withTab = false,
  bool withRow = true,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  late BuildContext captured;
  await tester.pumpWidget(
    GetMaterialApp(
      theme: DuneTheme.night,
      home: Scaffold(
        body: Builder(
          builder: (context) {
            captured = context;
            return Column(
              children: [
                if (withRow)
                  const DuneFlightRow(
                    id: 7,
                    child: SizedBox(
                      key: ValueKey('row-7'),
                      height: 70,
                      child: Text('Kopi'),
                    ),
                  ),
                const Spacer(),
                if (withTab)
                  const DuneTabCatch(child: Icon(Icons.receipt, size: 22)),
              ],
            );
          },
        ),
      ),
    ),
  );
  return captured;
}

double _opacityOfRow(WidgetTester tester) => tester
    .widget<Opacity>(
      find
          .ancestor(
            of: find.byKey(const ValueKey('row-7')),
            matching: find.byType(Opacity),
          )
          .first,
    )
    .opacity;

void main() {
  tearDown(() {
    DuneFlight.hidden.value = const {};
    Get.reset();
  });

  testWidgets('catatan terbang ke barisnya: baris tersembunyi lalu muncul', (
    tester,
  ) async {
    final context = await _pump(tester);
    unawaited(
      DuneFlight.land(context, _note, theme: DuneTheme.night, onList: true),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(DuneFlight.hidden.value, contains(7));
    expect(_opacityOfRow(tester), 0);
    await tester.pumpAndSettle();
    expect(DuneFlight.hidden.value, isEmpty);
    expect(_opacityOfRow(tester), 1);
  });

  testWidgets(
    'disimpan dari halaman lain: tab Transaksi menangkap dan memantul',
    (tester) async {
      final context = await _pump(tester, withTab: true, withRow: false);
      final before = DuneFlight.tabBounce.value;
      unawaited(
        DuneFlight.land(context, _note, theme: DuneTheme.night, onList: false),
      );
      await tester.pumpAndSettle();
      expect(DuneFlight.tabBounce.value, before + 1);
      expect(DuneFlight.hidden.value, isEmpty);
    },
  );

  testWidgets('Urungkan memutar balik terbang lalu menghapus', (tester) async {
    await _pump(tester);
    var removed = false;
    unawaited(
      DuneFlight.takeBack(
        _note,
        theme: DuneTheme.night,
        remove: () async => removed = true,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(DuneFlight.hidden.value, contains(7));
    expect(removed, isFalse);
    await tester.pumpAndSettle();
    expect(removed, isTrue);
  });

  testWidgets('Urungkan tanpa baris terlihat langsung menghapus', (
    tester,
  ) async {
    await _pump(tester, withRow: false);
    var removed = false;
    await DuneFlight.takeBack(
      _note,
      theme: DuneTheme.night,
      remove: () async => removed = true,
    );
    expect(removed, isTrue);
  });

  testWidgets('baris yang dikembalikan membuka lagi dari tinggi nol', (
    tester,
  ) async {
    DuneFlight.expectRestore(7);
    await _pump(tester);
    await tester.pump(const Duration(milliseconds: 30));
    final mid = tester.getSize(find.byKey(const ValueKey('row-7'))).height;
    expect(mid, 70);
    final slot = tester.getSize(find.byType(DuneFlightRow)).height;
    expect(slot, lessThan(70));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(DuneFlightRow)).height, closeTo(70, 0.5));
  });

  testWidgets('rincian lipat membuka bertahap dan menutup lagi', (
    tester,
  ) async {
    final open = ValueNotifier(false);
    await tester.pumpWidget(
      MaterialApp(
        home: ValueListenableBuilder<bool>(
          valueListenable: open,
          builder: (context, value, _) => Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: DuneFold(
                open: value,
                children: const [
                  SizedBox(height: 40, child: Text('satu')),
                  SizedBox(height: 40, child: Text('dua')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('satu'), findsNothing);
    open.value = true;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final mid = tester.getSize(find.byType(DuneFold)).height;
    expect(mid, greaterThan(0));
    expect(mid, lessThan(80));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(DuneFold)).height, closeTo(80, 0.5));
    open.value = false;
    await tester.pumpAndSettle();
    expect(find.text('satu'), findsNothing);
  });
}
