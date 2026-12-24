import 'package:dompetku_app/core/theme/dune/dune_theme.dart';
import 'package:dompetku_app/core/widgets/dune/dune_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<List<int>> show(
    WidgetTester tester, {
    int value = 600000,
    int? marker,
    ValueChanged<int>? log,
  }) async {
    final changes = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: DuneTheme.night,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 200,
              child: DuneSlider(
                value: value,
                min: 200000,
                max: 1000000,
                step: 50000,
                marker: marker,
                semanticLabel: 'Geser batas anggaran',
                onChanged: (v) {
                  changes.add(v);
                  log?.call(v);
                },
              ),
            ),
          ),
        ),
      ),
    );
    return changes;
  }

  testWidgets('menggeser ke ujung kiri dan kanan memberi min dan max', (
    tester,
  ) async {
    final changes = await show(tester);
    final box = tester.getRect(find.byType(DuneSlider));
    final gesture = await tester.startGesture(box.center);
    for (var i = 0; i < 30; i++) {
      await gesture.moveBy(const Offset(-8, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(changes.last, 200000);
    for (var i = 0; i < 60; i++) {
      await gesture.moveBy(const Offset(8, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(changes.last, 1000000);
    await gesture.up();
  });

  testWidgets('nilai selalu kelipatan langkah', (tester) async {
    final changes = await show(tester);
    final box = tester.getRect(find.byType(DuneSlider));
    final gesture = await tester.startGesture(box.center);
    for (var i = 0; i < 20; i++) {
      await gesture.moveBy(const Offset(3, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    expect(changes, isNotEmpty);
    expect(changes.every((v) => v % 50000 == 0), isTrue);
  });

  testWidgets('kenop menempel di titik bulan lalu bila dekat', (tester) async {
    final changes = await show(tester, marker: 475000);
    final box = tester.getRect(find.byType(DuneSlider));
    // 475.000 berada pada 34,4% jalur; sentuh sedikit di sebelahnya.
    final dx = 14 + (box.width - 28) * ((475000 - 200000) / 800000);
    await tester.tapAt(Offset(box.left + dx + 1.5, box.center.dy));
    await tester.pump();
    expect(changes.last, 475000);
  });

  testWidgets('nilai di luar rentang tidak membuat galat', (tester) async {
    await show(tester, value: 5000000);
    expect(tester.takeException(), isNull);
    await show(tester, value: 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pembaca layar bisa menaikkan dan menurunkan', (tester) async {
    final semantics = tester.ensureSemantics();
    final changes = await show(tester);
    final node = tester.getSemantics(
      find.bySemanticsLabel('Geser batas anggaran'),
    );
    tester.binding.pipelineOwner.semanticsOwner!.performAction(
      node.id,
      SemanticsAction.increase,
    );
    await tester.pump();
    expect(changes.last, 650000);
    tester.binding.pipelineOwner.semanticsOwner!.performAction(
      node.id,
      SemanticsAction.decrease,
    );
    await tester.pump();
    expect(changes.last, 550000);
    semantics.dispose();
  });
}
